# cert58-66: the gemma postures — three green, five red in two classes

The eighth certificate leg (p10leg8): the eight runnable posture
rows of the gemma-4-31b block (cert_58-66; cert_57 and cert_64
are the enumeration's own `not_applicable` seats — no gemma FP8
checkpoint upstream), each through its declared faces (battery,
census) on the candidate image
`vllm-xpu:v0.36.0-106a6bd8` (vllm v0.36.1.dev84+g106a6bd85) at
port 8001, every boot on the enumeration's gemma argv family —
the predecessor-certified posture verbatim: online
`fp8_per_tensor` / `mxfp8` / `mxfp4` on the bf16 base,
`--enforce-eager`, `--attention-backend flash_attn`,
`--gpu-memory-utilization 0.9`, the tool chat template, NO MTP,
NO parsers, NO rust-frontend env. The leg closed
`RUNNER_SUMMARY ok=29 fail=5` — the three online rows green
with their full battery and census families, the fp8-KV row red
on the auto-fit wall with its own numbers, and the four MX-KV
rows red on the fork's MX-KV sliding-window guard.

## Verdict

THREE GREEN, FIVE RED IN TWO CLASSES — both red classes
classified from this bank's own bytes, both pre-declared as
possible outcomes by the leg plan, and the MX-KV class is a new
named class of the campaign (gemma is the first sliding-window
model to attempt MX KV). The green rows prove the online-quant
seats the certification actually claims for this model:
fp8-online (cert_58), mxfp8-online (cert_59), mxfp4-online
(cert_60) — the predecessor's m8g/m4g precedent held: gemma's
vision tower passes the MX block-size rule where the qwen dims
fail (the class-1 raise never fired in any gemma log). The red
rows join the disposition set with their bytes:
`CERT_CUT_ALLOWED` stays closed until every enumeration row is
green or dispositioned.

## The leg

| Leg | Window (UTC) | Commit | Runner sha256 | Result |
| --- | --- | --- | --- | --- |
| p10leg8, pid 3302414 | 19:36:55Z first boot → 20:39:45Z close done (63 min) | this bank | `bb5cecb6` (unchanged, no ship owed) | `RUNNER_SUMMARY ok=29 fail=5` |

No twin was owed: the runner bytes are the prior banks' pinned
sha, unchanged. The launch was one detached ssh call under the
nohup-stdin law (the launch channel held again — the known
sed-buffer shape; the runner verified alive by the direct
poll), and the leg ran to its own close with the devices free
throughout (`KERNEL_EVENTS_OK window=0 before=32 after=32
reboot=0`, `KERNEL_RINGS kept reason=fail`,
`QUIESCE_CLOSE_OK`, `CHAIN_STOPPED_OK device=free`). The
fetched tree is 312 files (310 under `p10leg8/`, the rig-side
md5 manifest, the driver log), every manifest digest verified at
the fetch from inside the leg subdir (310/310 OK); the four
inherited address classes (the gateway ×81, the bridge-ip ×8,
the rig's LAN form ×21 — the battery rows' access_log clients,
the pool's probing client ×18) were masked per [the leg's
redaction note](../REDACTION-2027-01-02-cert58-66-gemma-postures.md).

## The rows

| Row | Lane | The markers | Verdict |
| --- | --- | --- | --- |
| cert_58 | posture_fp8_online | `BOOT_OK` + `BATTERY_REPEAT greedy_same=8/8` + `OUTPUT_BATTERY_OK n_ok=16` + `POSTURE_FLAGS_OK` + `ENGINE_CONFIG ... enforce_eager=True cudagraph_mode=NONE kv_cache_dtype=auto speculative=none` + `STRUCTURED_OUTPUTS backend=auto disable_any_whitespace=False` | GREEN |
| cert_59 | posture_mxfp8_online | the same family, `n_ok=16`, `greedy_same=8/8` | GREEN |
| cert_60 | posture_mxfp4_online | the same family, `n_ok=16`, `greedy_same=8/8` | GREEN |
| cert_61 | posture_fp8_kv | `BOOT: FAIL container_exited` + `Available KV cache memory: -2.97 GiB` + `ValueError: Cannot auto-fit max_model_len: not enough GPU memory available to serve even a single token.` | RED — class 3, the auto-fit wall |
| cert_62 | posture_mxfp8_kv | `BOOT: FAIL container_exited` + `ValueError: MxfpAttentionImpl with sliding_window=1024: the MX decode lanes carry no window surface and would attend the full context at ctx > W — refusing rather than serving window-blind` (both workers) | RED — the MX-KV sliding-window guard |
| cert_63 | posture_mxfp4_kv | the same guard raise, both workers | RED — the MX-KV sliding-window guard |
| cert_65 | posture_mxfp8_online_mxfp8_kv | the same guard raise, both workers | RED — the MX-KV sliding-window guard |
| cert_66 | posture_mxfp4_online_mxfp4_kv | the same guard raise, both workers | RED — the MX-KV sliding-window guard |

The gemma battery face carries its own declared cell count —
`n_ok=16` with `greedy_same=8/8` — smaller than the qwen face's
17/9; both are the runner's declared forms for their models, not
a short battery.

## The cert_61 red: the class-3 wall, at gemma's own numbers

The bf16 base at gmu 0.9 with fp8 KV, eager, no MTP: after the
weight load the KV-cache profiler reports `Available KV cache
memory: -2.97 GiB` and the auto-fit raises `Cannot auto-fit
max_model_len: not enough GPU memory available to serve even a
single token.` — the same class-3 raise as the qwen3.8
bf16+KV rows (cert_05/06/07), with gemma's own number. The
leg plan named this seat uncertain ("the wall's own
`Available KV cache memory:` line decides") and the wall's
answer is negative: fp8 KV does not shrink the budget enough
to fit the 31B bf16 weights plus a KV wall on 32-GB cards at
gmu 0.9. The row joins the class-3 disposition set.

## The cert_62/63/65/66 reds: the MX-KV sliding-window guard

All four MX-KV rows die at attention-impl init with the same
deliberate, boot-loud refusal — `MxfpAttentionImpl with
sliding_window=1024: the MX decode lanes carry no window surface
and would attend the full context at ctx > W — refusing rather
than serving window-blind` — raised by both workers before any
request, before memory profiling (which is why the combined
rows 65/66 red despite their small online-MX weights: the
guard is correctness-driven, not memory-driven). The guard is
fork-owned code, read from the fork's own tree:
`vllm/v1/attention/backends/mxfp_attn.py:230-239`, whose
comment states the design — "Refuse at init (boot-loud), never
at the first decode": the MX decode lanes implement no
sliding-window surface, so a windowed model served over MX KV
would silently attend the full context at ctx > W, i.e. wrong
answers; the fork refuses instead. gemma4-31b is a
sliding-window model (window=1024), the first in the campaign's
enumeration to attempt MX KV — no prior era's bytes could have
predicted this seat, and the leg plan's "the online half
decides at model load" prediction is refuted for 65/66 by
exactly this guard (the online half loaded fine). The class is
absent upstream: neither the guard nor any MX attention backend
exists in global vLLM at the v0.36.0 tag or main (2026-12-26
state) — the whole MX-KV lane is this fork's contribution, and
the disposition is an honest architecture limit of the lane, a
correct refusal, not a defect: the named improvement direction
for the plan is a window-surface implementation on the MX
decode lanes, which would open these four seats the way the
memory wall cannot.

## Standing

The gemma block's posture rows are seated: three green online
seats (the certification's claim for this model), one class-3
wall disposition with its own numbers, four MX-KV guard
dispositions (a new named class, fork-owned, boot-loud by
design). The gemma block's remaining seats: the seven base
lanes (cert_77-83, LEG D — cert_82's guided seat is NOT a
declared re-proof: the gemma argv carries no parsers, so the
compact-whitespace mechanism's parser precondition is absent),
the ten LMC rows (cert_67-76 — the eight runnable ones ride
class 4, model-independent, never launched; cert_67 and
cert_74 ride the not_applicable declaration with cert_57 and
cert_64). The disposition set for the owner review at the cut
now carries: the class-4 LMC rows, the classes-1-3 matrix rows
across both qwen models, gemma's class-3 wall row, the four
MX-KV guard rows, the compact-whitespace stock gap at both
qwen guided seats, and the eleven prior disposition rows.
`CERT_CUT_ALLOWED` stays closed.
