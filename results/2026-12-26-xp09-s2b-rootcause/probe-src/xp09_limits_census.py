# The S2B residual limits census (law 13: the residual's cause derived
# from the caps' own bytes BEFORE any further reference change,
# 2026-12-26). The pop=rt run left m8 0.0647 / m4 0.1183 over the 0.05
# atol -- 26-47x the v5 kernel class, 13-23 THOUSAND x the exact v2
# class. The m4 lane rides v2 (proven exact 5.019e-06 vs this same
# reference), so the residual is NOT the kernel: the engine's inputs
# must differ from the reconstruction's. The impl's own comment
# (mxfp_attn.py:578-600) says the scheduler's seq_lens counts the
# allocator extent INCLUDING the next-draft row -- so the S2B
# reference's window (cached_len = seq_len - q_len) may be shifted by
# delta vs the engine's slot-inverted true limits. This census derives
# the truth per capture and tests BOTH limit forms directly:
#   MINE   -- lim = cached_len + r + 1 (the as-run S2B form)
#   ENGINE -- lim = true_pos(r) + 1 (the slot-inversion law)
# The band each form lands in NAMES the cause (pre-declared):
#   ENGINE collapses into the kernel classes (m4 ~5e-6, m8 ~2.3e-3)
#     -> the seq_lens window shift is the residual's cause; the engine's
#     inversion limits are CORRECT and the S2B reference adopts them.
#   BOTH stay ~0.1 -> the limits are exonerated; the suspect moves to
#     the pool content / the output capture (the next census).
import sys

sys.path.insert(0, "/opt/xp09probe")

import torch  # noqa: E402

import xp09_probe_compare as cmp  # noqa: E402
from vllm.v1.attention.ops.mxfp_kv import quant as mxq  # noqa: E402


def _true_positions(sm: list, bt_t: torch.Tensor, bs: int) -> tuple[list, str]:
    """Invert each query row's slot to its TRUE token position (the
    engine's own law: the block at bt walk position k holds tokens
    [k*bs, (k+1)*bs)). Returns (positions, err) -- err names the first
    defect class found (a bt miss or a negative slot)."""
    out = []
    for r, s in enumerate(sm):
        slot = int(s)
        if slot < 0:
            return [], f"row{r}_slot_negative"
        blk, pos = slot // bs, slot % bs
        hit = bt_t == blk
        if not bool(hit.any()):
            return [], f"row{r}_blk{blk}_not_in_bt"
        out.append(int(hit.to(torch.int32).argmax()) * bs + pos)
    return out, ""


def _ref_attn(k_full, v_full, out, q, hq, n_rep, scale, lim) -> float:
    """One row-head's reference attn vs the engine's captured output."""
    maxd = 0.0
    for r in range(len(lim)):
        for h in range(hq):
            kvh = h // n_rep
            lim_r = int(lim[r])
            if lim_r <= 0 or lim_r > k_full.shape[0]:
                continue
            scores = (k_full[:lim_r, kvh] @ q[r, h]) * scale
            attn = torch.softmax(scores, dim=0)
            ref = attn @ v_full[:lim_r, kvh]
            maxd = max(maxd, float((out[r, h].double() - ref).abs().max()))
    return maxd


def main() -> int:
    cap_dir = sys.argv[1] if len(sys.argv) > 1 else "/caps"
    _, prefills = cmp._load_caps(cap_dir)
    print(f"LIMITS_CENSUS captures={len(prefills)}")
    g_mine = 0.0
    g_eng = 0.0
    delta_nz = 0
    lin_bad = 0
    err_n = 0
    for path, c in prefills:
        name = path.rsplit("/", 1)[-1]
        meta = c["meta"]
        bs = int(c["cache_shape"][1])
        seq_len = int(cmp._pair(meta["seq_lens"])[0])
        qsl = cmp._pair(meta["query_start_loc"])
        q_len = int(qsl[1]) - int(qsl[0])
        cached_len = seq_len - q_len
        if cached_len <= 0:
            print(f"LIMITS_CAP {name} SKIP q_len={q_len} seq_len={seq_len}")
            continue
        sm = cmp._pair(meta["slot_mapping"])[:q_len]
        bt_t = torch.tensor(cmp._pair(meta["block_table"][0]), dtype=torch.int64)
        tp, err = _true_positions(sm, bt_t, bs)
        if err:
            err_n += 1
            print(f"LIMITS_CAP {name} ERR {err}")
            continue
        # delta = the seq_lens over-count vs the true extent (the
        # engine comment's class); lin = the rows' true positions
        # advance by exactly one per row.
        delta = seq_len - (tp[-1] + 1)
        lin = all(tp[r] - tp[0] == r for r in range(q_len))
        if delta != 0:
            delta_nz += 1
        if not lin:
            lin_bad += 1
        # the reference under BOTH limit forms (the pop=rt population)
        q = c["query"].double()
        hq = int(q.shape[1])
        d = int(q.shape[-1])
        fmt = c["fmt"]
        hk = int(c["cache_shape"][2])
        n_rep = hq // hk
        enc = mxq.encode_mxfp8 if fmt == "mxfp8" else mxq.encode_mxfp4
        kpay, kcode = enc(c["key"][:q_len])
        vpay, vcode = enc(c["value"][:q_len])
        k_fresh, v_fresh = mxq.decode_kv(
            torch.cat([kpay, kcode], dim=-1),
            torch.cat([vpay, vcode], dim=-1), fmt, d)
        scale = float(c["scale"])
        out = c["output"]
        # MINE: the as-run window (prefix 0..cached_len-1 + fresh at
        # cached_len). ENGINE: the true base + fresh at the true rows.
        maxd_m = 0.0
        maxd_e = 0.0
        try:
            if lin:
                refk_m, refv_m = cmp._ref_rows(
                    c["pool"], fmt, d, hk, cached_len, bs,
                    meta["block_table"][0])
                km = torch.cat([refk_m, k_fresh.double()], dim=0)
                vm = torch.cat([refv_m, v_fresh.double()], dim=0)
                rows = min(cmp.S2B_ROWS, q_len)
                maxd_m = _ref_attn(km, vm, out, q, hq, n_rep, scale,
                                   [cached_len + r + 1 for r in range(rows)])
                base = tp[0]
                refk_e, refv_e = cmp._ref_rows(
                    c["pool"], fmt, d, hk, base, bs,
                    meta["block_table"][0])
                ke = torch.cat([refk_e, k_fresh.double()], dim=0)
                ve = torch.cat([refv_e, v_fresh.double()], dim=0)
                maxd_e = _ref_attn(ke, ve, out, q, hq, n_rep, scale,
                                   [tp[r] + 1 for r in range(rows)])
        except Exception as exc:  # a capture-level defect names its class
            err_n += 1
            print(f"LIMITS_CAP {name} EXC {type(exc).__name__}: {exc}")
            g_mine = max(g_mine, maxd_m)
            g_eng = max(g_eng, maxd_e)
            continue
        g_mine = max(g_mine, maxd_m)
        g_eng = max(g_eng, maxd_e)
        print(f"LIMITS_CAP {name} seq_len={seq_len} q_len={q_len} "
              f"base_true={tp[0]} delta={delta} lin={int(lin)} "
              f"maxd_mine={maxd_m:.6g} maxd_eng={maxd_e:.6g}")
    print(f"LIMITS_SUMMARY captures={len(prefills)} delta_nonzero={delta_nz} "
          f"lin_bad={lin_bad} err={err_n} mine_max={g_mine:.6g} "
          f"eng_max={g_eng:.6g}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
