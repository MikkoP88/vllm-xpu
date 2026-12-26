# XP-09 flash-path capture — VERDICT

**THE FLASH PATH (`_continuation_prefill`) IS CORRECT TO ITS DECLARED
KERNEL CLASS AT REAL BENCH SHAPES ON BOTH MX-KV POSTURES — THE S2B
ROOT-CAUSE'S PREDICTED SEAT (THE POPULATION THE BOOT BUDGET NEVER
SAMPLED) IS MEASURED AND EXONERATED, AND THE QUALITY DEFECT'S HUNT
MOVES OUTSIDE ATTENTION.**

This bank is the capture leg of the XP-09 fix rung (the D-35 plan
`results/2026-12-26-xp09-flash-capture/probe-src/xp09_flash_capture_plan.md`): the S2B bank
(`results/2026-12-26-xp09-s2b-rootcause/`, commit 7c02cc6ebd) proved
the verify path correct to its declared kernel class and moved the
quality defect's seat to the real-bench continuation geometry — the
flash path at `vllm/v1/attention/backends/mxfp_attn.py:653-726`,
reachable ONLY at real prefill sizes, never at boot warmup. This leg
captured that population at the bench faces and compared it against a
correctly-modeled f64 reference. **Both lanes sit squarely in the
pre-declared CONFIRMED band — with the S2B lesson applied, no
reference defect rode this compare (the plan's population law was
derived from the path's own bytes before authoring).**

## The verdicts

| Lane | posture | verdict | usable | rel_max | gate | abs_max | fp16 delta | shapes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| m8flash | qwen3.8-27b-fp8_tp2_target_mxfp8kv | **CONFIRMED** | 32/32 | 3.087e-03 | 1e-2 | 1.301e-01 | 0.000e+00 | q_len=1600 cached=1600 |
| m4flash | qwen3.8-27b-fp8_tp2_target_mxfp4kv | **CONFIRMED** | 32/32 | 3.454e-03 | 1e-2 | 1.301e-01 | 0.000e+00 | q_len=960 cached=2048 |

`rows=1536` per lane (32 captures x 48 evenly-spaced rows). The
residual class is the flash varlen kernel's own bf16 class — the same
band the S2B rung attributed (the S3-v5 relative class 2.86e-3/3.13e-3,
amplified by the output magnitudes to the shown abs_max). No
shape-scaling within the sampled band: the two lanes sampled DIFFERENT
chunk geometries (1600/1600 vs 960/2048) and both sit at the same
relative band. The fp16-intermediate census is 0.000e+00 on both lanes
— the dequant-then-double-cast produces byte-identical K/V to the
direct dequant at these shapes (the fp16 workspace rounding cancels;
consistent with the banked S2a finding, the dequant kernel exact vs
the f32 reference).

**The S-V5 acceptance question this leg carried is answered: the
attention path is exonerated at production geometry on both postures
(verify split v5 at the S2B rung, flash continuation at this rung) —
the quality defect's engine-side seat is OUTSIDE attention.**

## The population law (authored from the path's own bytes, law 13)

The flash path is the verify path's OPPOSITE
(`vllm/v1/attention/backends/mxfp_attn.py:653-726`, read before the
compare was authored): the
cached prefix rides the POOL's MX payloads dequanted into FLOAT16
workspace buffers then `.to(bf16)` (`mx_dequant_cache` writing fp16,
:676-684, both roundings canceled in the model), while the FRESH chunk
rides the call's OWN raw bf16 K/V (`k_full[cached_len:] = key_chunk`,
:690-692 — never pool-roundtripped on this path). A reference that
pool-roundtrips the fresh chunk here would be the S2B pop=rt defect
class applied to the wrong path; the banked compare
(`results/2026-12-26-xp09-flash-capture/probe-src/xp09_flash_compare.py`, md5 b1928acd) models each side
exactly as the engine computes it. The reference math is f64 per row
(`lim = cached_len + r + 1`, the varlen causal alignment).

## The reservation proven live

The single shape gate `XP09_PROBE_MIN_Q=128` (the hook's
`_begin`, `results/2026-12-26-xp09-flash-capture/probe-src/xp09_probe_hook.py`:129) held the 16-capture
prefill budget for the flash population alone: the verify split rows
(q <= 8), the per-row synth band (q <= 128), and every first-chunk call
(the `_row0_cont` gate) are structurally excluded, and an excluded
call never spends budget. The live census: the m8 lane's battery face
produced ZERO captures (its whole 32 landed in the bench face at
14:54Z); the m4 lane's battery face produced ONE (a mid-size battery
continuation, q_len > 128 — exactly the plan's span), the remaining 31
in its bench face at 15:11Z. 16 captures per TP worker per lane (idx
1-16; m8 pids 1016/1017, m4 pids 1015/1016 — the hook.log lines). The
probe-era failure mode (the budget filling on the battery face's
verify calls before the bench ever ran) did not occur — the
reservation is the complete mechanism, no runner edit was needed.

## The honest ledger (two launches, one ladder, 14:41:16Z -> 15:16:22Z)

- **m8flash rc=1** — the battery face red on the repeat-divergence
  (`BATTERY_REPEAT ... greedy_same=8/9 differs=prompt03_thinking`,
  `OUTPUT_BATTERY: FAIL n_ok=17 repeat=8 of 9`, `RUNNER_SUMMARY
  ok=16 fail=1`); every other face green (prefill8k 2160.63,
  prefill32k 2524.62 tok/s). The runner's exit law (FAIL>0 -> rc=1,
  `tools/vllm-xpu/run_battery.sh:1556-1560`) fired, and the RIG'S ladder copy (the
  pre-fix md5 a38e8f68) took its `rc != 0 -> NO-COMPARE` branch — the
  routing defect below.
- **m4flash rc=0** — all faces green (`greedy_same=9/9 differs=-`,
  `RUNNER_SUMMARY ok=17 fail=0`, prefill8k 1956.22, prefill32k
  2482.96 tok/s), the in-ladder compare fired on the rc-0 branch and
  returned CONFIRMED in 13 s (`compare_rc=0`).
- **The m8 recovery compare** — the manual in-image pass over the
  persisted caps (the ladder's own compare() form verbatim, no engine
  contact, the GPUs already free): `XP09_FLASH_VERDICT: CONFIRMED`
  (rel_max=3.087e-03). The retryable-compare design paid for exactly
  the class the routing defect created.

## Law-13 record 1: the battery repeat-divergence (intermittent, banked as evidence, no fix guessed)

The m8 lane's greedy repeat battery diverged on ONE prompt
(`prompt03_thinking`: 8 of 9 repeats byte-identical) while the probe-era
leg on the SAME posture was 9/9 `_OK`, and the m4 lane the SAME DAY
was 9/9 green. This is the quality-defect class signature in its
intermittent form: a nondeterminism that fires on one posture, one
prompt, some runs — never on a clean deterministic re-run of the
compare population. The cause is NOT proven from bytes (law 13): the
candidate classes (the batching/prefix-cache race at chunked prefill,
batch-order-dependent kernels, the sampler path at greedy) are
hypotheses only. The finding is banked as evidence — the diverged
repeats' response bytes are in the lane's battery tree
(`results/2026-12-26-xp09-flash-capture/m8flash/qwen3.8-27b-fp8_tp2_target_mxfp8kv/a/battery/`) — and the
NEXT rung's first question is a dedicated repro (the same battery,
repeated legs, the divergence rate per posture). No fix ships from a
hypothesis.

## Law-13 record 2: the ladder routing defect (root-caused live, fixed at the host source)

The rig's ladder copy (md5 a38e8f68, the launched form) gated the
compare on `rc != 0 -> NO-COMPARE` — authored from the probe-era
rc=0 precedent without reading the runner's FAIL accounting. The
runner's exit law (`tools/vllm-xpu/run_battery.sh:361` reds the FAIL count;
`:1556-1560` FAIL>0 -> rc=1) means a red BATTERY FACE — the quality
class this very lane hunts — reds the runner's exit while the caps
still bank: the old gate would skip the compare over good caps
exactly when the interesting data exists. Root-caused from the live
bytes (the m8 leg's `ok=16 fail=1` + rc=1 + 32 good caps), proven
behaviorally in the twin's `facered` arm (`rcred=2 confirmed2=2
crc0=2` — a runner rc=1 still reaches the compare), fixed at the host
source (the refusal-only gate: rc=3 -> NO-COMPARE, everything else
compares; `results/2026-12-26-xp09-flash-capture/probe-src/xp09_flash_ladder.sh`, md5 a4149f8a), the twin
re-derived and GREEN TWICE EQUIVALENT (9 arms both modes,
`results/2026-12-26-xp09-flash-capture/probe-src/xp09_flash_twin.sh`). The rig's RUNNING copy was never
edited (the mid-flight law); the m8 verdict was recovered by the
manual compare pass instead. A future re-leg ships the fixed form.

## The caps census (rig-side, never fetched)

32 captures per lane (16 per TP worker, `cap_prefill_{001..016}_p<pid>.pt`
+ hook.log), 909M (m8) / 573M (m4) on the HF-cache mount
`/root/.cache/huggingface/xp09flash-{m8,m4}flash/` — the payload
(row-0 blocks only: query/key/value/output/fmt/scale/cache_shape/meta/
block_table-row0/pool-snapshot per capture). The bank holds the
reports, the logs, and the source set; the caps stay rig-side for any
re-compare (the retryable form: `docker run --rm --entrypoint python3
--device /dev/dri ... vllm-xpu:v0.36.0-106a6bd8-xp09flash
/opt/xp09probe/xp09_flash_compare.py /caps /work/flash_report.md`).

## Publishing hygiene (law 8, born redacted before the first commit)

The redaction census found exactly three address classes, all in the
lane `-b` serve logs (the RustFrontend access-log `client=` forms):
the rig form on the health/model probes (7 lines per lane, 14 total),
the client pool form on the bench requests (6 lines per lane, 12
total), and the docker-bridge forms on the runner client's requests
(72 per lane: 71 gateway + 1 container, 144 total — the leak sweep's
rfc1918 class). The byte-exact perl pass (binary read-modify-write;
MSYS sed injects CRLF) masked the rig form length-neutrally (10 bytes
-> 10 bytes), the pool form at +7 per hit, and the bridge form at +3
per hit: final sizes 96222->96480 (m8) / 96993->97251 (m4), the native
CR census preserved (358/358, 362/362), the whole-bank re-census
clean, and the leak sweep green over the staged bytes. The record
lives at `results/REDACTION-2026-12-26-xp09-flash-capture.md`. (Two
census defects were caught by the gates and the re-census before any
commit, each root-caused from the census command's own logic and
fixed at the perl source; law 13: the pool census's exclusion logic
skipped rig-form carriers; the bridge class fell outside the 10.x
census the first two passes ran.)
