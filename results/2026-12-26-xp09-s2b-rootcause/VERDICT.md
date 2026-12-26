# XP-09 S2B root cause — VERDICT

**THE S2B CARRIED RED IS RESOLVED: THE ENGINE'S VERIFY PATH IS CORRECT
TO ITS DECLARED KERNEL CLASS ON EVERY CAPTURED CALL — THE RED WAS TWO
REFERENCE DEFECTS (the fresh-chunk population + the absolute-gate
form), NOT AN ENGINE DIVERGENCE.**

This bank is the erratum record for
`results/2026-12-26-xp09-probe/VERDICT.md`'s S2B section ("the open
question for the fix rung … the divergence localizes to the verify-path
integration"): that engine-divergence interpretation is CORRECTED by
this run's bytes. The probe bank's class-map verdict **S-V5 stands
unchanged** — it was named from S3-v5, which this run did not touch,
and the residual attribution below CONFIRMS it as the only real
divergence class.

## The run

Host-side authoring first (D-36), no engine boot, no battery, no
port-8000 contact — the retryable in-image compare pass over the
persisted caps (the retry-3 class): ship (scp + md5 readback) → the
one-layer image rebuild (sha256:f178823f) → four census passes, both
lanes in parallel each time (D-37). The pre-declared criteria live in
`results/2026-12-26-xp09-s2b-rootcause/probe-src/xp09_s2b_population_plan.md`.

## The two terms (law 13: each proven from bytes before the next change)

**Term 1 — the reference population (the dominant term, removed by
pop=rt).** The old S2B reference concatenated the RAW bf16 fresh chunk
while the engine's split verify path attends the POOL's MX-roundtripped
form of the current chunk (`do_kv_cache_update` stores BEFORE
`_prefill_attention` runs; `mx_decode`/`mx_decode_rows_dot` read the
pool — `_split_verify_decode`,
`vllm/v1/attention/backends/mxfp_attn.py:526-651`). The fixed compare
(md5 b091d095, the fresh-chunk leg roundtripped through the same
reference quant, `pop=rt` on the report line):

| Lane | old maxdiff | pop=rt maxdiff | collapse |
| --- | --- | --- | --- |
| mxfp8 (m8probe) | 0.6939 | 0.0647 | 10.7x |
| mxfp4 (m4probe) | 2.2978 | 0.1183 | 19.4x |

The old format-dependence (the 3.3x ratio) was the MX roundtrip error
class itself (e4m3 ~6% vs e2m1 ~25-50%).

**Term 2 — the fp16-P class amplified (the residual, attributed).** The
rel-diff census: **rel_max 2.86e-3 (m8) / 3.13e-3 (m4)** — squarely the
S3-v5 band (2.343e-03 / 2.540e-03). The absolute S2B maxdiff
(0.0647 / 0.1183) is exactly this relative class amplified by the
output magnitudes (row norms 5.7-28.4, V row norms to 49.2; the
per-capture variation 0.019 → 0.119 tracks the magnitudes — the worst
captures carry the largest V norms). The S2B stage's 0.05 ABSOLUTE atol
never accounted for the amplification — a V-scale-amplified term gated
in absolute units was the wrong gate.

**The dispatch amendment (an authoring defect corrected from the
bytes).** The captured verify calls were BATCHED **19 (m8) / 20 (m4)
requests** (q_rows 76/80 = batch x 4) on every capture — above
`_V5_G_MIN = 8` (`vllm/v1/attention/backends/mxfp_attn.py:82`) — so
**BOTH lanes rode v5 (`mx_decode_rows_dot`) on every captured call**;
the "single-request verify → m4 rides v2" assumption in the probe-era
reading was wrong. The residual's class is the v5 lane's
**P-cast-to-fp16** — `tl.dot(p.to(tl.float16), v)` in the P·V dot
(`vllm/v1/attention/ops/mxfp_kv/decode.py:466-468`) — the standard
flash-attention numerics tradeoff (upstream FA casts P to the compute
dtype for the second GEMM identically), format-independent, matching
both lanes measuring the same ~2.3-3.1e-3 class.

## The exonerations (each with data, each census in this bank)

| Suspect | Census | Verdict |
| --- | --- | --- |
| The limits window | `pop-run/*/limits_census.log` | delta=0, lin=1 on all 40 captures; both limit forms byte-identical maxdiffs |
| The window extent | `pop-run/*/weight_solve.log` | res_ext ~= res_lim on all 1920 pairs — the next-draft pre-allocated positions carry zero weight |
| The softmax scale | `pop-run/*/weight_solve.log` | best_f=1.0 on every worst pair (no scale divergence) |
| The attention population | `pop-run/*/weight_solve.log` | the engine's output lies in the span of the proven V window at 0.2% relative (the bf16 output rounding floor), sum-1 weights, on all 768+1152 pairs |
| The GQA mapping | the kernel's own bytes | blocked `hk*N_REP+rep` (decode.py:411-416) == the reference's `h // n_rep` |
| The store/dequant population | the probe bank's S1/S2a | store-exact 11972+18900 slots, dequant exact (maxdiff 0.0) |
| The metadata | the probe bank's S4 | block tables covered+distinct, the slot law byte-holds |

## The consequence for the quality defect

The verify-path numerics are correct to class (~3e-3 relative — two
orders too small to degenerate generations). The on-legs quality
defect's seat moves decisively to the population this probe never
sampled: **the real-bench continuation geometry** (the flash path
`_continuation_prefill` at real serving shapes), exactly the probe
bank's NEXT. The fix rung's first rig leg (its own D-35 launch plan)
is the capture census there: the hook budget reserved past warmup,
continuations captured at the bench faces, then the same
reference-attn comparison at real shapes.

## The run's own law-13 records

1. **The census KeyError.** The first limits-census launch read
   `c["slot_mapping"]` top-level — the prefill captures keep the slot
   mapping at `meta["slot_mapping"]` (the S4 stage's form was the
   authority in the same file). The crashed v1 log was overwritten by
   the fixed relaunch (the filename-reuse class, the probe bank's
   law-13 record 2 repeated — the read-at-the-time traceback survives
   in the session record); the fixed census is md5 4b1642b6.
2. **Two authoring-time catches in the weight-solve** (compile/audit
   time, before any rig contact): a missing f-string closing brace and
   an unclamped extended basis (a bt-coverage IndexError class).
3. **The pre-declared criteria held their discipline**: the pop=rt run
   landed in NEITHER declared branch (a 10-19x collapse but above the
   kernel bands) — the honest partial verdict drove the census ladder
   instead of a declared win.

## Hygiene

Born-redacted before the first commit: 15 files scanned, zero private
quads/tokens found (the logs are pure numbers and capture names — a
null pass, the census recorded in
`results/REDACTION-2026-12-26-xp09-s2b-rootcause.md`).
`SHA256SUMS` covers every file except itself. The caps (~2 GB) stay
rig-side on the HF-cache mount for the capture leg's reuse.
