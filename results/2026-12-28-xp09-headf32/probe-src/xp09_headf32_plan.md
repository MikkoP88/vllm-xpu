# The XP-09 head-f32 ladder — the seat census's first leg (the D-35 launch plan)

Post-attention hunt, rung 2. Authored host-side from banked bytes and the
base tag's own code only (D-36) BEFORE any rig time, and BEFORE any tooling
edit. Banked with the leg at completion. The prior rung's plan
(`results/2026-12-27-xp09-repro/probe-src/xp09_repro_plan.md`) is the form's
pattern; this plan supersedes nothing in it — the ladder it declared ran and
banked, and its frozen bytes are this rung's baseline arm.

## The banked evidence base (no rig contact)

The repro rung's margin instrument
(`results/2026-12-27-xp09-repro/{m8repro,m4repro}/.../repro_<pass>/prompt03_thinking_response.json`)
was re-mined host-side at full precision (`.scratch/xp09_seat_margin_raw.py`,
2026-12-27) for the tok[4] top-2 of every ladder pass:

- m8: gaps `0.12500005960464478` / `0.2500000596046448` / `0.125` / `0.125`
  (passes c/d/e/f) — every one an exact multiple of 0.125, the residue being
  one f32 ulp (2^-24) of subtraction rounding.
- m4: gaps `0.0` (passes c/d/f — the two tokens' logprobs BIT-IDENTICAL, e.g.
  `'.'=-0.9894231557846069 == ' arithmetic'=-0.9894231557846069`) and
  `0.24999994039535522` (pass e, one ulp below the step).

This is a quantization-grid signature, and the grid is identified
structurally: **bf16 has a 7-bit mantissa, so its representable step at logit
magnitude [16,32) is `16 x 2^-7 = 0.125` and at [32,64) is 0.25** — exactly
the observed gaps, and the m4 zero-gaps are two tokens collapsing into one
bf16 cell (a tie the argmax resolves deterministically, hence byte-stable
text). The margins the rung banked are POST-CAST margins.

## The seat, proven from the base tag's bytes (the code census)

The chain that produced those logprobs, read end to end:

- `_get_head_dtype` (`vllm/config/model.py:2831-2850`): `head_dtype` absent
  from the checkpoint config → generation models return the MODEL dtype =
  bf16.
- `LogitsProcessor.__init__`
  (`vllm/model_executor/layers/logits_processor.py:95-96`) reads the global
  `model_config.head_dtype` — so the qwen3.5 target head
  (`vllm/model_executor/models/qwen3_5.py:361`) and the MTP drafter heads
  (`qwen3_5_mtp.py:223`) all share the one knob.
- `_apply_head` (logits_processor.py:140-174): `head_dtype == hidden dtype`
  → the first branch → the lm_head's own quant method. The rig's layer
  census (banked `results/2026-12-19-p0-build-spike/leg4/leg/qwen3.8-27b-fp8_tp2_eager/serve.log`,
  utils.py:486) lists `language_model.lm_head` among the 208
  `unquantized [w=bfloat16]` linears — so the head is an UNQUANTIZED bf16
  `F.linear`: **the GEMM's output IS bf16, and that cast is the only seat
  where the 0.125 grid enters.**
- No soft_cap, scale=1.0 (the qwen3.5 head passes neither); the TP gather
  (`_gather_logits`) is dtype-preserving; the sampler's logprob kernel
  (`vllm/v1/worker/gpu/sample/logprob.py`) casts to f32 — exact, no further
  quantization. The grid survives to the API bit-exactly (the ±2^-24 noise
  is the f32 LSE subtraction alone).

## The upstream lookup (law 14, the first-lookup rule — the answer exists)

PR `107a03ba63` "[Core] Support fp32 lm_head for generation models via
head_dtype (RFC #48305 §3.6)" (#48390), in the fork's base tag:

- The config knob: `--hf-overrides '{"head_dtype": "float32"}'`
  (model.py:2416-2419) — upstream's own docstring: "required for RL
  training-inference consistency (the trainer computes logits in fp32)".
  Upstream KNOWS the bf16 head's logits deviate from fp32 and ships the
  redress as a PURE CONFIG FLAG.
- The f32 path's condition (`logits_processor.py:174`) explicitly includes
  `current_platform.is_xpu()` — `torch.mm(..., out_dtype=f32)` on XPU is
  upstream-sanctioned, and `vllm/platforms/interface.py:196` (xpu.py does not
  override) keeps `torch.float32` in `supported_dtypes`, so the fallback at
  model.py:2425-2432 cannot fire.
- The guard: a non-model-dtype head requires an unquantized lm_head
  (logits_processor.py:140-146) — PASSES for this checkpoint (the lm_head
  IS unquantized).
- Upstream's own test (`tests/v1/sample/test_head_dtype.py`) pins
  `_get_logits` returning f32 under the override.

**Consequence: this leg needs NO fork code, NO image layer, NO engine
patch — the A/B arm is one stock CLI flag on a new posture row.** The
fork-owned delta is runner/tooling only (two new posture rows + the ladder
driver + the analyzer extension).

## The refinement this rung's bank owes the prior one (frozen banks are never edited)

The repro rung's pre-declared (a) branch demanded within-pass top-2 gaps
< 0.05. On a bf16-logits chain at these magnitudes the gaps QUANTIZE to
{0.0, 0.125, 0.25, ...}: the branch was unreachable by construction except
via an exact tie. The (b) call's observable claims stand as banked (the flip
is real, the measured gaps are as printed, near_tie=0 as measured) — but the
inference "flipping needs a ~0.1-logit perturbation, ~30x the class band"
read the GRID STEP as the margin. The continuous (pre-cast) margins at the
flip step are UNMEASURED and bounded only by the grid: a 1-step pair
straddling a cell boundary can sit arbitrarily close to it, and the
measured MX class band (~3e-3 relative — roughly 0.06 ABSOLUTE at logits
~20) is HALF a step. The branch-(a) question ("does the class error flip a
genuinely tight margin?") is therefore REOPENED, not settled — this leg
measures the continuous margins directly. The refinement rides THIS rung's
bank as an erratum-class entry; the frozen repro bank stands.

## The question

Where does the m8 thinking-cell divergence's engine-side seat sit, measured
by removing the one quantization the census proved is in the logits path?

- **(A) grid-amplified** — under the f32 head the m8 six-pass ladder is
  byte-stable (the 1050-family never appears). The bf16 cast was the
  amplifier: sub-grid cross-pass noise crossed a rounding boundary. The
  continuous margins at the flip region then split the story:
  - **(A1)** continuous top-2 gaps ~0.01-0.06 (class scale) — the class
    error is margin-relevant; the hunt seats at the cross-pass noise source
    (pre-head), with a MEASURED continuous size bound replacing the grid
    artifact;
  - **(A2)** continuous gaps wide (>= ~0.25) — the cast manufactured a
    near-tie that does not exist continuously; the head's output dtype is
    the whole story, and upstream's f32-head knob is the config-only
    mitigation.
- **(B) real pre-head differences** — under f32 the ladder STILL diverges
  at the same family/step, with continuous margins >= ~0.25: the hidden
  states carry real cross-pass differences at that scale; the (b) call's
  substance survives the grid refinement, and the census walks the pre-head
  population (the MoE/GDN expert path, the MTP drafter, the shared MX ops
  outside attention).
- **(C) new-form instability** — under f32 the ladder diverges at DIFFERENT
  steps/texts than the stock family: the instability is salt/batch-level
  and the grid only chooses where it surfaces; the seat is the cross-pass
  noise itself, not any one cast.
- **(D) instrument-fail** — the f32 arm's gaps still sit ~100% on the 0.125
  grid: the override did NOT land (silent fallback or plumbing miss) —
  RED, a law-13 root-cause record before any re-run, never evidence.

The m4-f32 control carries its own pre-declared expectations: the stock
exact ties should OPEN into small continuous gaps (confirming same-cell
collapse), the lane should stay byte-stable (its stock form was), and any
m4-f32 divergence is itself a new-class finding to bank.

## The measurement (the ladder form reused verbatim)

Two legs, one fresh boot each, GPU-serial via the ladder driver — the same
form the repro rung ran, on the STOCK image `vllm-xpu:v0.36.0-106a6bd8`, no
hook, no caps, faces `battery,repro`:

- `m8hf32` on the new posture `qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32`
- `m4hf32` on the new posture `qwen3.8-27b-fp8_tp2_target_mxfp4kv_headf32`

Each new posture row is a BYTE-COPY of its stock row plus
`--hf-overrides '{"head_dtype": "float32"}'` appended to P_ARGS; no
existing row is touched (the certified lanes' bytes stay identical).

The six-pass ladder (A battery unsalted cold / B battery_repeat stock-salt
cold / c+d fresh cold salts / e unsalted warm / f stock-salt warm), the
thinking face carrying `logprobs: true, top_logprobs: 2` exactly as before.
The battery face stays the in-boot control (its own repeat + the 9-face
determinism under f32 are observables, not gates).

The analyzer (derived from the banked `xp09_repro_analyze.py`) adds, per
pass, over every entry with >= 2 tops:

1. **The grid census** (the override-proved gate): the fraction of top-2
   gaps that are exact multiples of 0.125 within 1e-6. Stock expectation
   ~100% (the banked passes re-prove this on the baseline side); the f32
   arms' PASS criterion is on-grid fraction ~0% — anything else is (D).
2. **The continuous margins**: the f32 arms' raw top-2 gaps at every split
   and at the tok[4] region — the true size bound the (A1)/(A2) split
   reads.
3. The 15-pair text matrix, unique counts, split offsets, and the
   pre-declared call, printed as `XP09_HF32_*` rows.

The override-landed proof is therefore DATA-level (the grid census), not
log-level (the `head dtype` line is debug-only): a silent fallback or a
plumbing miss cannot pass as a green arm — it reads as (D) by construction.
The absence of the fallback warning line ("does not support", "fallback to
model dtype") is a secondary negative gate on the boot log.

## Tooling change set + the validation chain (before any rig time)

1. `tools/vllm-xpu/run_battery.sh`: two new posture rows (byte-derived from
   the stock rows, the flag appended) — the whole-runner twin green TWICE
   per the standing directive, plus the hooks-before-twins gate set on the
   staged bytes.
2. The ladder driver `xp09_headf32_ladder.sh`, derived from the banked
   `xp09_repro_ladder.sh` (the two leg lines + the new SRC names), and the
   analyzer `xp09_headf32_analyze.py`, derived from the banked
   `xp09_repro_analyze.py` (the grid census + continuous-margin read-out +
   the `XP09_HF32_*` tags) — count-asserted edits from the banked bytes,
   never a retype; smoke over crafted fixtures before the long twin.
3. Ship in a separate ssh call (md5 between ship and launch), launch in its
   own call; the bank carries both f32 legs + the baseline comparison
   against the banked stock ladder, the erratum entry above, and the
   branch call.

## No fix ships (law 13)

The f32 head is the MEASUREMENT arm, not an adopted posture: this leg
changes nothing in the engine, and any posture/certification consequence of
the f32 knob (perf, quality, the config-only mitigation claim) is a later
gated rung with its own D-35 plan. Whatever branch the ladder lands, the
next census step follows the decision table above — the leg measures.
