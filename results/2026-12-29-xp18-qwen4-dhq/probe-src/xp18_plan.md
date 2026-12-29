# The XP-18 launch plan (2026-12-28, D-35: the question, the measurement, the criteria — BEFORE any rig time)

P7 step (2) per `docs/xpu/plan/phases.md` (the P7 section): "`draft_lm_head_quantization`
(`vllm/config/speculative.py:535-541`, built by `quantized_lm_head_copy`) wired into
the XPU MTP module, with a weight-only method the platform supports, behind the
stock MTP measurement of P4 (XP-05)." The stock MTP measurement is XP-15's own off
leg (`.scratch/xp15_offleg_plan.md`); this rung is eligible only after that leg's
bank. The ledger row (`docs/xpu/registry/alignment-ledger.md:49`) fixes the
adopted form: upstream's own knob, never the predecessor's MXFP4 RTN pack (its
kernel prerequisite XK-04 retired with XP-10/XP-11; NVFP4 closed by the owner's
directive L14).

## The candidate precisely (the tag's bytes, read 2026-12-28)

- The knob: `draft_lm_head_quantization: Literal["fp8", "nvfp4"] | None = None`
  (`vllm/config/speculative.py:535`). The docstring: "Quantize the drafter's copy
  of a target lm_head it shares (EAGLE, MTP and DeepSeek-V4/V4.1 DSpark)…
  'fp8' uses per-row weight and per-token activation scales on the platform's
  FP8 linear kernel… The target verifies with its own head, so only the
  acceptance length can change."
- The builder: `quantized_lm_head_copy(lm_head, "fp8")`
  (`vllm/model_executor/layers/quantization/online/lm_head.py:320-342`) — a
  ParallelLMHead sharing the source weight's storage, quantized in place,
  "no bf16 copy of its weight is made"; it logs
  `"Quantized a %s copy of the lm_head (%d x %d per rank)."`
  (`:336-341`) — the boot-log census line for the head-load read.
- The install: `share_target_lm_head`
  (`vllm/v1/worker/gpu/spec_decode/eagle/utils.py:44-76`) — installs the target
  head or its quantized copy on a sharing drafter; refuses
  ("draft_lm_head_quantization needs a drafter that shares the target lm_head.")
  when the drafter keeps its own. The MTP per-layer fixup at `:147-157` replaces
  every `layer.shared_head.head` with the installed head.
- The load path: `load_eagle_model` (`eagle/utils.py:117-170`) passes
  `speculative_config.draft_lm_head_quantization` at `:142-146`; the MTP
  speculator loads the draft through it
  (`vllm/v1/worker/gpu/spec_decode/mtp/speculator.py:20`).
- The acceptance: `MTPSpeculatorConfig(EagleSpeculatorConfig)`
  (`vllm/v1/worker/gpu/spec_decode/mtp/config.py:19-24`) inherits eagle's
  `supported_options` (the knob accepted for method=mtp) and
  `apply_options` → the guard
  (`check_draft_lm_head_quantization`,
  `vllm/v1/worker/gpu/spec_decode/eagle/config.py:21-31`:
  "draft_lm_head_quantization needs the lm_head to run in the model dtype,
  got head_dtype=…").
- The XPU inheritance: `XPUWorker(Worker)`
  (`vllm/v1/worker/xpu_worker.py:26`) and `XPUModelRunner(GPUModelRunner)`
  (`vllm/v1/worker/xpu_model_runner.py:12`) — the whole load path above IS the
  XPU path; the qwen4 XPU MTP module installs head and embedding as None and
  asserts them shared
  (`vllm/models/qwen4_exp/xpu/mtp.py:203`, `:465`, `:497-499`).

**The census-row finding (the plan's own first result, host-side):** the
2026-12-19 census row said the XPU MTP module "does not read yet" the knob.
At this tag the wiring is END-TO-END on the load path: the option is accepted
for method=mtp, the guard runs, the loader passes the knob, the quantized copy
is installed with the per-layer fixup. Nothing in `vllm/models/qwen4_exp/xpu/`
needs to read it — the install is upstream's. The rung is therefore a
MEASUREMENT question, not a wiring question, unless the leg proves otherwise
from its own bytes (a refusal or a silent no-op names its cause; law 13).

## THE QUESTION

Does `draft_lm_head_quantization: "fp8"`, appended to the qwen4 target
posture's speculative config — the ONE variable against the banked off leg —
boot green and serve on the GA-era stock image (`vllm-xpu:v0.36.0-106a6bd8`)
on 2×B70, with the greedy outputs byte-identical to the off leg's banked
responses, and what does it do to the draft acceptance and the four rate
cells (solo / agg / prefill8k / prefill32k)?

## THE MEASUREMENT

- Precondition: XP-15's bank — the off leg's measured cells (the comparison
  floor, same image, one variable) and its serve log's draft lines (the
  draft-weight read the revalidation moved onto the off leg,
  `docs/xpu/plan/revalidation.md` rows 5 and 11). **AMENDED 2026-12-29
  (from the banked bytes): the off leg's own plan declared the bench face
  alone (its measurement section: "the cell battery exactly as the P0.3
  legs ran it"), so its bank carries NO battery/greedy responses — the
  greedy byte-compare bar this plan first assumed does not exist there.**
  The qwen4 battery banks that do exist are rc1-image
  (`results/2026-12-20-p0-stock-baseline/leg3` + `leg4`,
  `qwen4-35b-a3b-fp8_tp2_target/a/battery/`) — cross-image against the
  GA-era image and confounded by the P4 image-b ladder's quality classes,
  never a bar. The same-image greedy bar therefore needs its own leg.
- One new runner posture row — `qwen4-35b-a3b-fp8_tp2_target_dhq` — the
  committed row (`tools/vllm-xpu/run_battery.sh:531-533`) byte-carried with
  exactly one delta: `"draft_lm_head_quantization":"fp8"` added to the
  speculative config. Everything else identical (the one-variable law).
- **AMENDED 2026-12-29, TWO legs on the same image (the greedy bar needs a
  same-image bank):**
  - **Leg A (the bar leg)** — the stock posture `qwen4-35b-a3b-fp8_tp2_target`
    byte-for-byte, `FACES=battery` alone: banks the greedy (+ sampled)
    response set on the GA-era image, its in-boot greedy repeat (n=2) the
    determinism check of the bar itself.
  - **Leg B (the measurement leg)** — the new dhq posture,
    `FACES=battery,bench`: its greedy responses byte-compared against leg
    A's (normalized exactly `id` and `created` — the XP-20 compare
    precedent), its four rate cells against the XP-15 bank's cells.
  Each leg one fresh boot (a measurement leg never reuses the live engine).
  The greedy compare instrument is the runner's own SHA256CONTENT (the
  answer-content hashes: the text, the finish reason, the completion
  tokens — `id`/`created`/fingerprint never enter it, so no normalization
  pass is owed at all); leg B's mechanism-took-effect read is its boot
  log's quantized-head census line (`Quantized a fp8 copy of the lm_head
  (%d x %d per rank).`, `lm_head.py:337`'s own form); the acceptance read
  is both legs' serve logs' `SpecDecoding metrics:` family (the
  RustFrontend `log_stats.rs` lines the banked GA serve log itself
  carries: mean acceptance length, avg draft acceptance rate — data,
  never a gate).

## THE CRITERIA (pre-declared verdicts)

- **XP18_REFUSED** — the boot refuses (the head_dtype guard, the online-fp8
  load path, the head-shard kernel class): a law-13 record from the refusal
  bytes. The known arithmetic: the lm_head shard under TP2 is
  8608/2 = 4304 per rank — the fp8 online method carries no 32-block
  requirement (per-row scales), but the MX-online refusals
  (`results/2026-12-26-p4-image-b-ladder`, both TP workers at weight
  creation) are the fresh precedent for the class. A refusal retires the
  rung RETIRED-REFUSED unless a PROVEN named gap opens a patch rung.
- **XP18_GREEN_AT_PAR** — green boot, the census line PRESENT, the greedy
  content hashes identical (SHA256CONTENT, stem-matched), every rate cell
  within ±1% of the off leg's MEASURED cells (solo 138.723 / agg 327.188 /
  prefill8k 4905.760 / prefill32k 5323.560 — the same-image floor, one leg
  prior): the knob is upstream-complete at the tag; XP-18 retires in the
  ledger measured-at-par, no patch owed.
- **XP18_NO-OP** — green boot, the cells hold, but the census line ABSENT:
  the knob never took effect at the load path (the rates measured the
  stock posture under the dhq row's name). A law-13 record: the wiring
  read (the loader's option acceptance for method=mtp at this tag,
  proven end-to-end host-side above) joins the next-rung decision —
  never a blind re-run, never a patch without a proven named gap.
- **XP18_GREEN_DRIFT** — green, byte-identical, a cell beyond ±1% (faster is
  a finding too): a banked finding; retired with its measurement.
- **XP18_GREEN_GAP** — a cell beyond -5%: root-cause FIRST from bytes; only a
  proven cause (the Xe2 emulated-fp8 head bandwidth against the shared bf16
  head) opens anything further.
- **XP18_GREEDY-DIVERGED** — green boot but the greedy outputs differ: the
  candidate retires RED (the P7 gate is absolute: "greedy output
  byte-identical"). The emission stream is target-verified; divergence names
  an acceptance-boundary or seed class defect, recorded, never patched blind.

## COST + GATES

One fresh boot + the faces; zero engine change in this leg regardless of
outcome (a measurement, law 13). The one-row runner edit is fork-owned runner
code: derived by count-asserted needle edits over the committed bytes (never
a retype), the whole-runner local twin GREEN TWICE before any rig contact (the
pre-rig validation directive; no rig contact while the twin runs — its
notification governs). The standing gates on the staged bytes; ship in a
separate ssh + md5; launch in a SEPARATE ssh call (`nohup … < /dev/null >
log 2>&1 &`, the detach law); no sleep-polls; the hot-chain close; the bank
under `results/<launch-date>-xp18-qwen4-dhq/` (the redaction census first,
SUMS last, this plan banked in its probe-src); the ledger splice — XP-18
retires with its measurement or opens its patch rung per the criteria.

## NO-FIX declaration (law 13)

Nothing in this leg fixes anything. A refusal, a gap, or a divergence is
root-caused from its own bytes before any patch is authored; a patch rung
opens only under a proven named upstream gap (law 14), stays the MINIMAL
delta, and is written contribution-ready. A verdict without a proven cause
never ships.
