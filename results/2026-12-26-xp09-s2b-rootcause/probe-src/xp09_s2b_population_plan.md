# The S2B population-confirmation run (2026-12-26, the fix rung's first act)

NOT a rig leg: no engine boot, no battery, no port-8000 contact — the
retryable in-image compare pass over the persisted caps (the retry-3
class, the in-boot repeats law). The reference compare is fork-owned
TEST code — the XP-09 probe's own class, never an engine fix; a
reference-population correction is harness authoring, not an engine
fix — the plan's "no fix shipped in the probe rung" law is untouched
(the ENGINE ships no change).

## Question

Is the S2B carried red (engine continuation out vs the reference:
0.6939 m8 / 2.2978 m4, 14x/46x the flash-class budget) the REFERENCE's
population defect — the raw bf16 fresh chunk — rather than an engine
divergence?

## Root cause (derived from code bytes before any re-run, law 13)

The engine's split verify path attends the POOL's MX-roundtripped form
of the current chunk: `do_kv_cache_update` stores the chunk BEFORE
`_prefill_attention` runs, and `mx_decode`/`mx_decode_rows_dot` read
the pool (`_split_verify_decode`, mxfp_attn.py:526-651). The old
reference concatenated the captured RAW bf16 `c["key"]`/`c["value"]`
for the fresh-chunk leg (compare lines 206-207 as-run) — the wrong
population: the only format-dependent term in the comparison. The MX
roundtrip error is e4m3 ~6% vs e2m1 ~25-50% — the measured 3.3x m4/m8
magnitude ratio.

Supporting derivation, the dispatch bytes (mxfp_attn.py:601-608,
`_V5_G_MIN = 8` at :82): a boot-warmup verify call (1-2 requests in the
split) rides the PER-ROW v2 kernel on the m4 lane — the kernel proven
exact vs the f64 reference at 5.019e-06 (S3-v2, 24 captures) — so m4's
2.2978 red cannot be a kernel defect; a proven-exact kernel cannot
diverge, a wrong reference population can. The slot-inversion limits
are ALSO derived equivalent on this shape: `sl_rows = blk_idx * stride
+ sm_pos + 1` inverts to the token's true position +1 (the block at
bt position k holds tokens [k*block_size, (k+1)*block_size), the S4-
proven slot law), equal to the reference's `lim = cached_len + r + 1`.

## Measurement

Re-run the fixed compare (the fresh-chunk leg roundtripped through the
same reference quant, `pop=rt` on the report line; md5 b091d095) over
both lanes' persisted caps, both in parallel (D-37): ship (scp, separate
ssh + md5 readback) -> rebuild the one-layer image (docker build -q,
same tag v0.36.0-106a6bd8-xp09probe) -> two `docker run --entrypoint
python3` + device flags, caps mounted read-only.

## Pre-declared criteria

- CONFIRMED (the population root cause proven) if BOTH lanes' S2B
  collapse under the 0.05 atol:
  - m4 -> the <=1e-2 band (the v2 exact-kernel class ~5e-06 + the
    limits-equivalence residual). If m4 instead lands ~2.5e-3, the
    captured calls rode v5 (split count >= 8) — a decoder-assignment
    AMENDMENT read from the band, not a refutation; either band
    retires the red.
  - m8 -> the ~2-4e-3 band (the v5 fp16-lane class, matching S3-v5's
    measured 2.343e-03).
- REFUTED (the engine-side suspect reopens) if either lane stays at the
  old magnitude order (>=0.1): the divergence is real engine-side; the
  fix rung's first census becomes the live-call params with the new
  bytes as evidence.

On CONFIRMED: the S2B red retires as reference-population (the
ref-harness audit class — law-13 record #4); the class-map verdict
STANDS UNCHANGED (S-V5 named from S3-v5, which this run does not
touch); the fix rung narrows to the S-V5 fp16 lanes alone; the frozen
probe bank takes its erratum in the NEXT bank (frozen banks are never
edited).
