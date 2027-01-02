# cert01-10: the qwen3.8 posture rows — three green, seven red, every red classified from its own bytes

The sixth certificate leg (p10leg6): the ten quantization/KV
posture rows of the 83-row enumeration for the fork's founding
model qwen3.8-27b-fp8, each through its declared battery+census
faces on the candidate image `vllm-xpu:v0.36.0-106a6bd8`
(vllm v0.36.1.dev84+g106a6bd85) at port 8001, TP2, the rust
frontend, MTP k3, LMCache OFF. The leg closed
`RUNNER_SUMMARY ok=32 fail=7` — the three fp8 lanes green
(cert_01 the fp8 checkpoint, cert_02 online fp8, cert_08 the
founding posture fp8-checkpoint + KV fp8), the four MX-online
rows red on the prior-refused class-1 rule exactly as predicted,
and the three KV-dtype-on-bf16 rows red on the class-3 auto-fit
memory wall, which the launch plan had predicted green — the
prediction is refuted by the rows' own bytes below, and the
honest record of that refutation is this bank's new finding.

## Verdict

THREE GREEN, SEVEN RED — every red classified from its own
serve-log bytes, no unexplained failure. The three green rows
each passed their full marker family: the boot, the fixed output
battery with hashes (17/17, greedy-repeat 9/9), the posture flags,
the engine config census naming the candidate version
(`version=v0.36.1.dev84+g106a6bd85`, cudagraph
`FULL_AND_PIECEWISE`, `speculative=mtp:3`; `kv_cache_dtype=auto`
on cert_01/02, `kv_cache_dtype=fp8` on cert_08), and the
structured-outputs census (`backend=auto
disable_any_whitespace=False`). The seven red rows are two named
families: the class-1 vision-divisibility family (four rows, the
enumeration's own prior-refused set, re-proven) and the class-3
auto-fit memory-wall family (three rows, the predicted-green
seats, re-proven at a new seat). The rows join the disposition
set for the owner review at the cut; `CERT_CUT_ALLOWED` stays
closed until every enumeration row is green or dispositioned.

## The leg

| Leg | Close (UTC) | Commit | Runner sha256 | Result |
| --- | --- | --- | --- | --- |
| p10leg6, pid 3192318 | ≈2027-01-02T17:57Z (first boot 17:01:32Z, last serve event 17:56:07Z) | this bank | `bb5cecb6` (unchanged, no ship owed) | `RUNNER_SUMMARY ok=32 fail=7` |

No twin was owed: the runner bytes are the prior bank's pinned
sha, unchanged; the launch was one detached ssh call under the
nohup-stdin law and the leg ran to its own close with the devices
free throughout (`KERNEL_EVENTS_OK window=0 before=32 after=32
reboot=0`, `KERNEL_RINGS kept reason=fail`, `QUIESCE_CLOSE_OK`,
`CHAIN_STOPPED_OK device=free`). The fetched tree is 341 files
(339 under `p10leg6/`, the rig-side md5 manifest, the driver
log), every manifest digest verified at the fetch from inside
the leg subdir; the two inherited docker address classes were
masked per [the leg's redaction
note](../REDACTION-2027-01-02-cert01-10-qwen38-postures.md).

## The rows

| Row | Posture | The markers | Verdict |
| --- | --- | --- | --- |
| cert_01 | fp8_checkpoint | `BOOT_OK` + `BATTERY_REPEAT greedy_same=9/9` + `OUTPUT_BATTERY_OK n_ok=17` + `POSTURE_FLAGS_OK` + `ENGINE_CONFIG ... kv_cache_dtype=auto speculative=mtp:3` | GREEN |
| cert_02 | fp8_online | `BOOT_OK` + `BATTERY_REPEAT greedy_same=9/9` + `OUTPUT_BATTERY_OK n_ok=17` + `POSTURE_FLAGS_OK` + `ENGINE_CONFIG ... kv_cache_dtype=auto speculative=mtp:3` | GREEN |
| cert_03 | mxfp8_online | `BOOT: FAIL container_exited` | RED — class 1, the prior-refused rule |
| cert_04 | mxfp4_online | `BOOT: FAIL container_exited` | RED — class 1, the prior-refused rule |
| cert_05 | fp8_kv | `BOOT: FAIL container_exited` | RED — class 3, the auto-fit wall |
| cert_06 | mxfp8_kv | `BOOT: FAIL container_exited` | RED — class 3, the auto-fit wall |
| cert_07 | mxfp4_kv | `BOOT: FAIL container_exited` | RED — class 3, the auto-fit wall |
| cert_08 | fp8_checkpoint_fp8_kv | `BOOT_OK` + `BATTERY_REPEAT greedy_same=9/9` + `OUTPUT_BATTERY_OK n_ok=17` + `POSTURE_FLAGS_OK` + `ENGINE_CONFIG ... kv_cache_dtype=fp8 speculative=mtp:3` | GREEN — the founding posture |
| cert_09 | mxfp8_online_mxfp8_kv | `BOOT: FAIL container_exited` | RED — class 1, the prior-refused rule |
| cert_10 | mxfp4_online_mxfp4_kv | `BOOT: FAIL container_exited` | RED — class 1, the prior-refused rule |

## The class-1 family: the prior-refused rule, re-proven

The four MX-online rows (cert_03/04/09/10) red on the
enumeration's own prior refusal (`results/2026-12-26-p4-image-b-ladder/VERDICT.md`),
and each red's own bytes carry the recorded raise exactly:
`ValueError: MXFP8 requires input_size_per_partition (4304) to
be divisible by 32.` on cert_03/09 and the MXFP4 form of the same
raise on cert_04/10, from both workers at the multiproc executor.
The 4304 is qwen3.8's own vision-tower hidden size at TP2 — the
model ships a vision tower (`model.visual.*`), the online MX
quantization path takes the vision projection at its
partition-divisible check, and 4304 is not divisible by 32. The
rule is model-structural, the candidate image re-proves it at
the identical frame, and no fork byte sits on the path — the
disposition is the one the enumeration already carried.

## The class-3 family: the predicted-green seats, refuted by their own bytes

The three KV-dtype-on-bf16 rows (cert_05 fp8_kv, cert_06
mxfp8_kv, cert_07 mxfp4_kv) were predicted green by the launch
plan's budget argument — the 27B bf16 weights are ~half the
46.1-GiB/card budget, "the wall cannot bite". The prediction is
REFUTED: all three rows red at the identical raise, and the
wall's own numbers are in each row's bytes —

- `(Worker_TP0) Available KV cache memory: -2.22 GiB`
  (gpu_worker.py:905), then
- `(EngineCore) ValueError: Cannot auto-fit max_model_len: not
  enough GPU memory available to serve even a single token.`

The mechanism is the recorded class-3 auto-fit wall, the same
stock upstream memory-budgeting path that killed qwen4's bf16
rows (cert_33's `-1.54 GiB` there, `-2.22 GiB` here): the
posture runs `max_model_len=-1` (the auto-fit seat), the bf16
checkpoint is 51.75 GiB (the row's own weight_utils line) ≈ 26
GiB/card at TP2, and after the vision tower, the MTP draft, the
GDN state and the profiled activation reserves the auto-fit
profiler finds a negative KV budget and raises. The class-3
record at the qwen4 matrix already read the mechanism at global
upstream — the auto-fit raise names upstream's own flag and no
fork byte sits on the path — so this is the same stock class
re-proven at a new seat, not a candidate regression and not a
fork defect.

The plan's green expectation also conflated two seats: the
predecessor's green kv-fp8 lanes on this model were the
FP8-CHECKPOINT seats (cert_08's posture, which is green here
with `kv_cache_dtype=fp8` and the full battery), not the
bf16-base-plus-KV-override seats these three rows name — a seat
no prior bank ever ran green. The three rows join the
disposition set as class-3 rows with the wall's own numbers
recorded; the disposition set for the owner review at the cut
now carries the class-3 cause for both bf16-capable models.

## The LMCache disposition (cert_11-20)

The ten qwen3.8 LMC rows are NOT launched on the candidate
image: the class-4 pairing gap (lmcache 0.5.8's group_specs shim
reads `group.distinct_specs` against v0.36.0's dict-declared
KVCacheGroup) is MODEL-INDEPENDENT by its own bytes — the crash
is in the connector's group-shape validation at
`validate_kv_cache_groups`, reached before any model-specific
code, and the ten-row cert_39-48 bank is the proof. The rows
join the class-4 disposition set for the owner review at the
cut; four of them (the MX-online seats) additionally carry the
prior-refused record. The class-4 fix plan joins the same
review.

## Standing

The qwen3.8 posture block of the enumeration is now seated: 3
green, 4 class-1 dispositioned, 3 class-3 dispositioned, 10 LMC
rows class-4 dispositioned. The qwen3.8 base lanes and MTP
(cert_21-28) remain; the gemma lanes (cert_57-83) remain; the
disposition set for the owner review at the cut now carries
three named causes — the class-4 LMC rows, the classes-1-3
matrix rows across both models, and cert_54's
compact-whitespace stock gap — alongside the eleven prior
disposition rows. `CERT_CUT_ALLOWED` stays closed.
