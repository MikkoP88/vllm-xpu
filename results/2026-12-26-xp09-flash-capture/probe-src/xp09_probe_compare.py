# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""XP-09 probe compare: the S1-S4 stages over the captured bytes.

Usage: xp09_probe_compare.py <capture_dir> <report.md>

Runs IN-IMAGE (the Triton kernels need the XPU device; the reference
encode/decode stages are pure torch). Verdict lines, one per stage
(the driver greps them):

  XP09_PROBE_S1_STORE_OK / : FAIL        (pool bytes vs quant.encode)
  XP09_PROBE_S2_DEQUANT_OK / : FAIL      (mx_dequant_cache vs quant.decode_kv)
  XP09_PROBE_S2B_CONT_OK / : FAIL        (engine continuation out vs reference attn)
  XP09_PROBE_S3_V2_OK / : FAIL           (mx_decode vs float64 softmax)
  XP09_PROBE_S3_V5_OK / : FAIL           (mx_decode_rows_dot vs v2, the 2e-3 gate)
  XP09_PROBE_S4_META_OK / : FAIL / : NOT_CENSUSED
  XP09_PROBE_VERDICT: <class per the plan's table>

Class map (the launch plan's pre-declared criteria):
  S1 red -> S-SCALE; S2a/S3-v2 red -> S-READ; S3-v5 red -> S-V5;
  S2B/S4 red with the rest green -> S-META; all green -> S-INHERENT.
"""

from __future__ import annotations

import glob
import os
import sys

import torch

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from vllm.v1.attention.ops.mxfp_kv import quant as mxq  # noqa: E402
from vllm.v1.attention.ops.mxfp_kv.layout import offsets, slot_bytes  # noqa: E402

# The pre-declared gates (the launch plan's criteria table).
S2B_ATOL = 5e-2  # engine flash-vs-SDPA-reference class (bf16 output)
V2_RTOL, V2_ATOL = 1e-3, 1e-4  # the unit pin's own gate
V5_GATE = 2e-3  # the kernel's declared gate vs v2 (decode.py:384)
S2B_ROWS = 64  # the reference-attn row subsample per captured chunk


def _device():
    if hasattr(torch, "xpu") and torch.xpu.is_available():
        return torch.device("xpu")
    return torch.device("cpu")


def _pair(x) -> list:
    """Captured metadata may hold the cpu twins as tensors or lists."""
    if torch.is_tensor(x):
        return x.tolist()
    return list(x)


def _load_caps(cap_dir: str) -> tuple[list[tuple[str, dict]], ...]:
    def load(kind: str) -> list[tuple[str, dict]]:
        out = []
        for p in sorted(glob.glob(os.path.join(cap_dir, f"cap_{kind}_*.pt"))):
            out.append((p, torch.load(p, map_location="cpu", weights_only=False)))
        return out

    return load("store"), load("prefill")


# ------------------------------------------------------------------ #
# The reference dequant of the paged pool: gather slots -> one call    #
# ------------------------------------------------------------------ #
def _ref_rows(pool: dict, fmt: str, d: int, hk: int, n_tok: int,
              block_size: int, bt_row) -> tuple[torch.Tensor, torch.Tensor]:
    """Reference-decode the paged pool to dense (K, V) f32 [n_tok, hk, d].

    Gathers each token's K/V byte slices per head into
    [n_tok, hk, elem+ng] tensors and runs ONE quant.decode_kv call —
    the per-slot loop would be ~24k decode calls at the probe's
    geometry."""
    ng = d // mxq.GROUP
    elem = d // (2 if fmt == "mxfp4" else 1)
    off = offsets(d, fmt)
    kb = torch.empty(n_tok, hk, elem + ng, dtype=torch.uint8)
    vb = torch.empty(n_tok, hk, elem + ng, dtype=torch.uint8)
    for t in range(n_tok):
        blk = int(bt_row[t // block_size])
        pos = t % block_size
        slots = pool[blk][pos]  # [hk, slot_bytes]
        kb[t] = slots[:, off["k"] : off["k"] + elem + ng]
        vb[t] = slots[:, off["v"] : off["v"] + elem + ng]
    return mxq.decode_kv(kb, vb, fmt, d)


def _assemble(pool: dict, block_size: int, hk: int, sb: int, dev) -> torch.Tensor:
    cache = torch.zeros(max(pool) + 1, block_size, hk, sb, dtype=torch.uint8,
                         device=dev)
    for b, blk in pool.items():
        cache[b] = blk.to(dev)
    return cache


# ------------------------------------------------------------------ #
# S1: the written pool bytes vs the quant reference encode            #
# ------------------------------------------------------------------ #
def _s1_store(stores) -> tuple[bool, str]:
    total = bad = 0
    first = ""
    for path, c in stores:
        k, v = c["key"], c["value"]
        n, hk, d = k.shape
        fmt = c["fmt"]
        sm = c["slot_mapping"]
        post = c["pool_post"]
        block_size = c["block_size"]
        kpay, kcode = mxq.encode_mxfp8(k) if fmt == "mxfp8" else mxq.encode_mxfp4(k)
        vpay, vcode = mxq.encode_mxfp8(v) if fmt == "mxfp8" else mxq.encode_mxfp4(v)
        off = offsets(d, fmt)
        ng = d // mxq.GROUP
        elem = d // (2 if fmt == "mxfp4" else 1)
        for t in range(n):
            slot = int(sm[t])
            if slot < 0:
                continue
            blk, pos = slot // block_size, slot % block_size
            if blk not in post:
                return False, f"{os.path.basename(path)}: slot {slot} block {blk} missing"
            for h in range(hk):
                row = post[blk][pos, h]
                total += 1
                parts = (
                    (row[off["k"] : off["k"] + elem], kpay[t, h]),
                    (row[off["ks"] : off["ks"] + ng], kcode[t, h]),
                    (row[off["v"] : off["v"] + elem], vpay[t, h]),
                    (row[off["vs"] : off["vs"] + ng], vcode[t, h]),
                )
                for i, (got, want) in enumerate(parts):
                    if not torch.equal(got, want):
                        bad += 1
                        if not first:
                            first = (
                                f"{os.path.basename(path)} tok={t} h={h} part={i} "
                                f"got={got[:6].tolist()} want={want[:6].tolist()}"
                            )
                        break
    ok = bad == 0 and total > 0
    return ok, f"slots={total} mismatched={bad} first={first}"


# ------------------------------------------------------------------ #
# S2a: the dequant kernel vs the reference decode of the same bytes   #
# ------------------------------------------------------------------ #
def _s2_dequant(prefills, dev) -> tuple[bool, str]:
    from vllm.v1.attention.ops.mxfp_kv.dequant import mx_dequant_cache

    total = bad = 0
    maxd = 0.0
    for path, c in prefills:
        meta = c["meta"]
        d = c["query"].shape[-1]
        hk, block_size = c["cache_shape"][2], c["cache_shape"][1]
        fmt = c["fmt"]
        seq_len = int(meta["seq_lens"][0])
        alloc = -(-seq_len // block_size) * block_size
        cache = _assemble(c["pool"], block_size, hk, slot_bytes(d, fmt), dev)
        k_out = torch.zeros(1, hk, alloc, d, dtype=torch.float16, device=dev)
        v_out = torch.zeros(1, hk, alloc, d, dtype=torch.float16, device=dev)
        bt_dev = meta["block_table"][:1].to(dev).to(torch.int32)
        got_fmt = mx_dequant_cache(cache, bt_dev, k_out, v_out, seq_len)
        if got_fmt != fmt:
            return False, f"{os.path.basename(path)}: fmt discovery {got_fmt}"
        ref_k, ref_v = _ref_rows(c["pool"], fmt, d, hk, seq_len, block_size,
                                 meta["block_table"][0])
        # k_out[0] is [hk, alloc, d]; want [alloc, hk, d] to pair with ref.
        got_k = k_out[0].permute(1, 0, 2)[:seq_len].float().cpu()
        got_v = v_out[0].permute(1, 0, 2)[:seq_len].float().cpu()
        dk = (got_k - ref_k).abs()
        dv = (got_v - ref_v).abs()
        total += 2 * seq_len * hk * d
        bad += int((dk > 0).sum()) + int((dv > 0).sum())
        maxd = max(maxd, float(dk.max()), float(dv.max()))
    ok = total > 0 and bad == 0
    return ok, f"elems={total} nonzero={bad} maxdiff={maxd}"


# ------------------------------------------------------------------ #
# S2B: the engine's own continuation output vs the reference attn     #
# ------------------------------------------------------------------ #
def _s2b_continuation(prefills) -> tuple[bool, str]:
    maxd = 0.0
    rows = 0
    for path, c in prefills:
        meta = c["meta"]
        q = c["query"].double()
        hq = q.shape[1]
        d = q.shape[-1]
        fmt = c["fmt"]
        hk = c["cache_shape"][2]
        block_size = c["cache_shape"][1]
        n_rep = hq // hk
        seq_len = int(_pair(meta["seq_lens"])[0])
        qsl = _pair(meta["query_start_loc"])
        q_len = int(qsl[1]) - int(qsl[0])
        cached_len = seq_len - q_len
        if cached_len <= 0:
            continue
        ref_k, ref_v = _ref_rows(c["pool"], fmt, d, hk, cached_len, block_size,
                                 meta["block_table"][0])
        # THE POPULATION LAW (the S2B reference defect, derived from the
        # impl's call path before any re-run, 2026-12-26): the engine's
        # split verify path attends the POOL's MX-roundtripped form of
        # the current chunk -- do_kv_cache_update stores the chunk BEFORE
        # _prefill_attention runs, and mx_decode/rows_dot read the pool
        # -- so this reference must roundtrip the captured bf16 K/V
        # through the same reference quant, never concatenate the raw
        # values (the raw-value population is the sole format-dependent
        # term: e4m3 ~6% vs e2m1 ~25-50% roundtrip error, the measured
        # 3.3x m4/m8 magnitude ratio).
        enc = mxq.encode_mxfp8 if fmt == "mxfp8" else mxq.encode_mxfp4
        kpay, kcode = enc(c["key"][:q_len])
        vpay, vcode = enc(c["value"][:q_len])
        k_fresh, v_fresh = mxq.decode_kv(
            torch.cat([kpay, kcode], dim=-1),
            torch.cat([vpay, vcode], dim=-1), fmt, d)
        k_full = torch.cat([ref_k, k_fresh.double()], dim=0)
        v_full = torch.cat([ref_v, v_fresh.double()], dim=0)
        scale = float(c["scale"])
        out = c["output"]
        for r in range(min(S2B_ROWS, q_len)):
            for h in range(hq):
                kvh = h // n_rep
                lim = cached_len + r + 1  # causal at the cached offset
                scores = (k_full[:lim, kvh] @ q[r, h]) * scale
                attn = torch.softmax(scores, dim=0)
                ref = attn @ v_full[:lim, kvh]
                maxd = max(maxd, float((out[r, h].double() - ref).abs().max()))
            rows += 1
    ok = rows > 0 and maxd <= S2B_ATOL
    return ok, f"rows={rows} maxdiff={maxd} atol={S2B_ATOL} pop=rt"


# ------------------------------------------------------------------ #
# S3: the decode lanes at the real geometry                           #
# ------------------------------------------------------------------ #
def _s3_lanes(prefills, dev) -> tuple[bool, bool, str]:
    from vllm.v1.attention.ops.mxfp_kv.decode import mx_decode, mx_decode_rows_dot

    if not prefills:
        return False, False, "no prefill captures"
    v2_ok = True
    maxd_v2 = 0.0
    maxd_v5 = 0.0
    seen = 0
    for _, c in prefills:
        meta = c["meta"]
        d = c["query"].shape[-1]
        hq = c["query"].shape[1]
        fmt = c["fmt"]
        hk, block_size = c["cache_shape"][2], c["cache_shape"][1]
        n_rep = hq // hk
        seq_len = int(_pair(meta["seq_lens"])[0])
        qsl = _pair(meta["query_start_loc"])
        q0 = int(qsl[1]) - int(qsl[0])
        if q0 < 4:
            continue  # the MTP k3 verify shape needs 4 row-0 rows
        scale = float(c["scale"])
        cache = _assemble(c["pool"], block_size, hk, slot_bytes(d, fmt), dev)
        bt = meta["block_table"][:1].to(dev).to(torch.int32)
        ref_k, ref_v = _ref_rows(c["pool"], fmt, d, hk, seq_len, block_size,
                                 meta["block_table"][0])
        ref_k, ref_v = ref_k.double(), ref_v.double()

        # --- v2: row 0's LAST row, full context, the unit pin's gate ---
        q_last = c["query"][q0 - 1 : q0].to(torch.float32).to(dev)
        out_v2 = mx_decode(
            q_last, cache, bt,
            torch.tensor([seq_len], dtype=torch.int32, device=dev), scale,
        ).cpu()
        for h in range(hq):
            kvh = h // n_rep
            # ref_k is [seq_len, hk, d]: the kvh slice FIRST (the 3D @ 1D
            # broadcast silently produced [seq_len, hk] scores -- the
            # authoring defect the first rig run caught at line 264).
            scores = (ref_k[:, kvh] @ q_last[0, h].double().cpu()) * scale
            attn = torch.softmax(scores, dim=0)
            ref = attn @ ref_v[:seq_len, kvh]
            diff = (out_v2[0, h].double() - ref).abs().max()
            maxd_v2 = max(maxd_v2, float(diff))
            if not torch.allclose(out_v2[0, h].double(), ref,
                                  rtol=V2_RTOL, atol=V2_ATOL):
                v2_ok = False
        seen += 1

        # --- v5: row 0's last 4 rows (the MTP k3 shape), per-row
        # limits by the impl's own law (row for token t attends
        # [0, t+1)); the delta vs per-row v2 is MEASURED, never
        # assumed (the lane carries no unit pin). ---
        r = 4
        q_rows = c["query"][q0 - r : q0].to(torch.float32).to(dev)
        limits = torch.tensor([seq_len - r + i + 1 for i in range(r)],
                              dtype=torch.int32, device=dev)
        out_v5 = mx_decode_rows_dot(q_rows, cache, bt, limits, scale,
                                    r_tile=r).cpu()
        for i in range(r):
            row_v2 = mx_decode(
                q_rows[i : i + 1], cache, bt,
                torch.tensor([int(limits[i])], dtype=torch.int32, device=dev),
                scale,
            ).cpu()
            maxd_v5 = max(maxd_v5, float((out_v5[i].double() - row_v2[0].double())
                                         .abs().max()))
    if seen == 0:
        return False, False, "no row-0 continuation captures (q_len < 4)"
    ok_v5 = maxd_v5 <= V5_GATE
    msg = (f"captures={seen} v2_maxdiff={maxd_v2:.3e} "
           f"(allclose {V2_RTOL}/{V2_ATOL}) "
           f"v5_vs_v2={maxd_v5:.3e} (gate {V5_GATE})")
    return v2_ok, ok_v5, msg


# ------------------------------------------------------------------ #
# S4: the metadata cross-checks from the engine's own bytes            #
# ------------------------------------------------------------------ #
def _s4_meta(prefills) -> tuple[bool, str]:
    if not prefills:
        return False, "NOT_CENSUSED (no prefill captures)"
    ok_all = True
    worst = ""
    for _, c in prefills:
        meta = c["meta"]
        seq_len = int(_pair(meta["seq_lens"])[0])
        qsl = _pair(meta["query_start_loc"])
        q_len = int(qsl[1]) - int(qsl[0])
        cached_len = seq_len - q_len
        block_size = c["cache_shape"][1]
        bt_row = meta["block_table"][0]
        sm = meta["slot_mapping"]
        sm0 = sm[0:q_len] if torch.is_tensor(sm) else torch.tensor(sm[0:q_len])
        n_blocks_need = -(-seq_len // block_size)
        got = [int(bt_row[j]) for j in range(n_blocks_need)]
        notes = []
        ok = True
        # (1) every needed block present in the captured row-0 pool
        covered = all(g in c["pool"] for g in got)
        ok = ok and covered
        notes.append(f"bt_covered={covered}")
        # (2) no repeated block ids across the covered pages (two
        # token ranges sharing a page = corrupt metadata)
        distinct = len(set(got)) == n_blocks_need
        ok = ok and distinct
        notes.append(f"blocks_distinct={distinct}")
        # (3) a true row-0 continuation capture
        cont = 0 < q_len < seq_len
        ok = ok and cont
        notes.append(f"q_len={q_len} seq_len={seq_len} cached={cached_len}")
        # (4) THE SLOT LAW: chunk slot j (absolute token cached_len+j)
        # sits at page_id * block_size + pos exactly -- vLLM's paged
        # slot law recomputed from the engine's own block table vs the
        # engine's own slot mapping.
        slot_ok = True
        first_slot = ""
        for j in range(q_len):
            tok = cached_len + j
            want = int(bt_row[tok // block_size]) * block_size + tok % block_size
            got_slot = int(sm0[j])
            if got_slot != want:
                slot_ok = False
                if not first_slot:
                    first_slot = f"tok={tok} want={want} got={got_slot}"
        ok = ok and slot_ok
        notes.append(
            f"slot_law={slot_ok}" + (f" first={first_slot}" if first_slot else "")
        )
        if not ok:
            ok_all = False
            if not worst:
                worst = "; ".join(notes)
    if ok_all:
        return True, f"OK (captures={len(prefills)})"
    return False, f"FAIL ({worst})"


def main() -> int:
    cap_dir, report = sys.argv[1], sys.argv[2]
    lines = [f"# XP-09 KV round-trip probe report ({os.path.basename(cap_dir)})"]

    def emit(s: str) -> None:
        print(s)
        lines.append(s)

    stores, prefills = _load_caps(cap_dir)
    emit(f"XP09_PROBE_LOAD captures store={len(stores)} prefill={len(prefills)}")
    if not stores:
        emit("XP09_PROBE_VERDICT: NO-DATA (no store captures)")
        _write(report, lines)
        return 1
    if not prefills:
        # a missing surface is not a red stage: the read-path stages
        # stay uncensused, never misattributed to a class.
        emit("XP09_PROBE_VERDICT: NO-DATA (no prefill captures — the read path uncensused)")
        _write(report, lines)
        return 1

    ok1, s1 = _s1_store(stores)
    emit(f"XP09_PROBE_S1_STORE_{'OK' if ok1 else ': FAIL'} {s1}")

    ok2, s2 = _s2_dequant(prefills, _device())
    emit(f"XP09_PROBE_S2_DEQUANT_{'OK' if ok2 else ': FAIL'} {s2}")
    ok2b, s2b = _s2b_continuation(prefills)
    emit(f"XP09_PROBE_S2B_CONT_{'OK' if ok2b else ': FAIL'} {s2b}")
    okv2, okv5, s3 = _s3_lanes(prefills, _device())
    emit(f"XP09_PROBE_S3_V2_{'OK' if okv2 else ': FAIL'} {s3}")
    emit(f"XP09_PROBE_S3_V5_{'OK' if okv5 else ': FAIL'} {s3}")
    ok4, s4 = _s4_meta(prefills)
    emit(f"XP09_PROBE_S4_META_{'OK' if ok4 else ': FAIL'} {s4}")

    if not ok1:
        cls = "S-SCALE (the store/E8M0 path at real distributions)"
    elif not ok2 or not okv2:
        cls = "S-READ (the unpack/dequant walk at real geometry)"
    elif not okv5:
        cls = "S-V5 (the verify lane's fp16 packed lanes)"
    elif not ok2b or not ok4:
        cls = "S-META (the TQ metadata/reorder/limits integration)"
    else:
        cls = "S-INHERENT (all stages green at real geometry)"
    rc = 0 if cls.startswith("S-INHERENT") else 1
    emit(f"XP09_PROBE_VERDICT: {cls}")
    _write(report, lines)
    return rc


def _write(path: str, lines: list[str]) -> None:
    with open(path, "w", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    sys.exit(main())
