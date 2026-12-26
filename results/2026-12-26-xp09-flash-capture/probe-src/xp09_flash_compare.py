# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""XP-09 flash-path compare: the capture leg's in-image pass over the
flash-continuation caps (the plan .scratch/xp09_flash_capture_plan.md).

Usage: xp09_flash_compare.py <capture_dir> <report.md>

Runs IN-IMAGE beside the probe compare (imports its proven helpers;
the base module's main is guarded). The population is the flash path's
own law (_continuation_prefill, mxfp_attn.py:653-726 -- the verify
path's OPPOSITE): the cached prefix rides the POOL's MX payloads
dequanted through FLOAT16 workspace buffers then .to(bf16) (modeled
exactly), the fresh chunk rides the call's OWN raw bf16 K/V (never
pool-roundtripped on this path), the kernel is the flash varlen call
whose causal alignment gives lim = cached_len + r + 1 per row. The
residual vs the f64 reference is therefore the flash kernel's own
bf16 class alone.

Verdict lines (the driver greps them):
  XP09_FLASH_META_OK / : FAIL        (the S4-class capture checks)
  XP09_FLASH_OK / : FAIL             (rel_max over every capture, the
                                      plan's 1e-2 band)
  XP09_FLASH_FP16 delta_max=<x>      (the fp16-intermediate census,
                                      informational, never a gate)
  XP09_FLASH_VERDICT: CONFIRMED | NEW-CLASS | INSTRUMENT-FAIL | NO-DATA
"""

from __future__ import annotations

import os
import sys

import torch

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import xp09_probe_compare as base  # noqa: E402  (DRY: its helpers are
# the banked S1-S4 forms; its main is guarded, importing it runs defs)

# The plan's pre-declared gate: the flash bf16 class with headroom
# (the measured fp16/bf16 P-V classes land ~3e-3 rel; anything past
# 1e-2 is a NEW class, never this class's tail).
FLASH_REL_GATE = 1e-2
# The row subsample per capture, evenly across the chunk so the
# shape-span check (rel flat vs q_len/cached_len) reads from the
# samples themselves.
FLASH_ROWS = 48
# The plan's instrument floor: fewer usable captures than this on a
# lane reds the INSTRUMENT, never the engine.
FLASH_MIN_CAPS = 4


def _flash_rows(q_len: int) -> list[int]:
    """Evenly spaced row indices spanning the chunk, 0..q_len-1."""
    if q_len <= FLASH_ROWS:
        return list(range(q_len))
    step = (q_len - 1) / (FLASH_ROWS - 1)
    return sorted({round(i * step) for i in range(FLASH_ROWS)})


def _flash_stage(prefills) -> tuple[bool, bool, str]:
    """Returns (meta_ok, rel_ok, msg) over every flash capture."""
    meta_ok = True
    rel_max = 0.0
    abs_max = 0.0
    fp16_max = 0.0
    rows = 0
    usable = 0
    shape_notes: list[str] = []
    for path, c in prefills:
        try:
            meta = c["meta"]
            q = c["query"].double()
            hq = q.shape[1]
            d = q.shape[-1]
            fmt = c["fmt"]
            hk = c["cache_shape"][2]
            block_size = c["cache_shape"][1]
            n_rep = hq // hk
            seq_len = int(base._pair(meta["seq_lens"])[0])
            qsl = base._pair(meta["query_start_loc"])
            q_len = int(qsl[1]) - int(qsl[0])
            cached_len = seq_len - q_len
            bt_row = meta["block_table"][0]

            # The S4-class capture checks (the plan's instrument
            # honesty). A capture that fails any of these is recorded
            # and skipped -- one bad capture must never crash the
            # census (the S2B limits-census law-13 record).
            n_blocks = -(-seq_len // block_size)
            got = [int(bt_row[j]) for j in range(n_blocks)]
            covered = all(g in c["pool"] for g in got)
            distinct = len(set(got)) == n_blocks
            cont = 0 < q_len < seq_len
            big = q_len > 128  # the flash population; a smaller
            # capture means the reservation gate failed -- recorded,
            # never hidden.
            if not (covered and distinct and cont and big):
                meta_ok = False
                shape_notes.append(
                    f"{os.path.basename(path)}: covered={covered} "
                    f"distinct={distinct} cont={cont} q_len={q_len}"
                )
                continue
            usable += 1

            # THE POPULATION (the flash path's own law, the plan's
            # basis): the cached prefix = the pool's MX payloads
            # reference-decoded, then modeled through the engine's
            # exact double cast (fp16 workspace store, then .to(bf16)
            # -- both roundings canceled); the fresh chunk = the
            # call's OWN raw bf16 K/V.
            ref_k, ref_v = base._ref_rows(
                c["pool"], fmt, d, hk, cached_len, block_size, bt_row
            )
            ref_k = ref_k.to(torch.float16).to(torch.bfloat16).double()
            ref_v = ref_v.to(torch.float16).to(torch.bfloat16).double()
            raw_k = c["key"][:q_len].double()
            raw_v = c["value"][:q_len].double()
            k_full = torch.cat([ref_k, raw_k], dim=0)
            v_full = torch.cat([ref_v, raw_v], dim=0)
            scale = float(c["scale"])
            out = c["output"]

            # The secondary census (informational, never a gate): the
            # same reference with the double cast REMOVED, built ONCE
            # per capture -- the delta names the fp16 intermediate's
            # own contribution at the real shapes (the banked S2a
            # measured the dequant kernel exact vs the f32 reference
            # at the probe geometry; this re-proves the fact at the
            # bench shapes).
            ref_k0, ref_v0 = base._ref_rows(
                c["pool"], fmt, d, hk, cached_len, block_size, bt_row
            )
            k0 = torch.cat([ref_k0.double(), raw_k], dim=0)
            v0 = torch.cat([ref_v0.double(), raw_v], dim=0)

            # The per-row reference, rows evenly spanning the chunk:
            # the flash varlen causal alignment gives
            # lim = cached_len + r + 1 (cu_k - cu_q + r + 1; the SDPA
            # fallback's mask is the same). The fp16-delta census
            # samples the first and last rows only.
            cap_rows = _flash_rows(q_len)
            delta_rows = {cap_rows[0], cap_rows[-1]}
            for r in cap_rows:
                for h in range(hq):
                    kvh = h // n_rep
                    lim = cached_len + r + 1
                    scores = (k_full[:lim, kvh] @ q[r, h]) * scale
                    ref = torch.softmax(scores, dim=0) @ v_full[:lim, kvh]
                    got_rh = out[r, h].double()
                    dd = float((got_rh - ref).abs().max())
                    on = float(got_rh.norm())
                    rel = dd / on if on > 0 else dd
                    abs_max = max(abs_max, dd)
                    rel_max = max(rel_max, rel)
                    if r in delta_rows:
                        s0 = (k0[:lim, kvh] @ q[r, h]) * scale
                        ref0 = torch.softmax(s0, dim=0) @ v0[:lim, kvh]
                        fp16_max = max(
                            fp16_max, float((ref - ref0).abs().max())
                        )
            rows += len(cap_rows)
            shape_notes.append(
                f"{os.path.basename(path)}: q_len={q_len} "
                f"cached={cached_len}"
            )
        except Exception:
            meta_ok = False
            shape_notes.append(
                f"{os.path.basename(path)}: EXC "
                f"{sys.exc_info()[1]!s:.120}"
            )
    rel_ok = usable >= FLASH_MIN_CAPS and rel_max <= FLASH_REL_GATE
    msg = (
        f"usable={usable}/{len(prefills)} rows={rows} "
        f"rel_max={rel_max:.3e} gate={FLASH_REL_GATE} "
        f"abs_max={abs_max:.3e} fp16_delta_max={fp16_max:.3e} "
        f"shapes=[{'; '.join(shape_notes[:8])}]"
    )
    return meta_ok, rel_ok, msg


def main() -> int:
    cap_dir, report = sys.argv[1], sys.argv[2]
    _, prefills = base._load_caps(cap_dir)
    lines: list[str] = []
    if not prefills:
        lines.append("XP09_FLASH_META: NOT_CENSUSED (no prefill captures)")
        lines.append("XP09_FLASH_OK: NO-DATA")
        lines.append("XP09_FLASH_VERDICT: NO-DATA")
    else:
        meta_ok, rel_ok, msg = _flash_stage(prefills)
        lines.append(f"XP09_FLASH_META_OK: usable_census {msg}"
                     if meta_ok else f"XP09_FLASH_META: FAIL {msg}")
        lines.append("XP09_FLASH_OK" if rel_ok else "XP09_FLASH_OK: FAIL")
        if not meta_ok:
            verdict = "INSTRUMENT-FAIL"
        elif rel_ok:
            verdict = "CONFIRMED"
        else:
            verdict = "NEW-CLASS"
        lines.append(f"XP09_FLASH_VERDICT: {verdict}")
    with open(report, "w", newline="\n") as f:
        f.write("# XP-09 flash-path compare (the capture leg)\n\n")
        f.write("\n".join(lines) + "\n")
    print("\n".join(lines))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
