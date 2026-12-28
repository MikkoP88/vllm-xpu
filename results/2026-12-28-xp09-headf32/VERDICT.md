# XP-09 head-f32 ladder — VERDICT

**The run**: one ladder, `LADDER start 2026-12-28T04:10:19Z` -> `LADDER end
2026-12-28T04:28:33Z` (18 min), driver `xp09_headf32_ladder.sh` md5
`7b1b0bad3ba460aa4b612ae01a49bb31`, analyzer `xp09_headf32_analyze.py`
md5 `7ad66b442bafb8b336dee4fd4c46d02f`, image `vllm-xpu:v0.36.0-106a6bd8`
— THE STOCK IMAGE: no layer, no hook, no caps (the redress rides the
serve args alone; the knob upstream already ships needs no fork code —
law 14, PR `107a03ba63`, RFC #48305 §3.6). Two fresh-boot legs,
GPU-serial, on the two new measurement postures
`qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32` /
`qwen3.8-27b-fp8_tp2_target_mxfp4kv_headf32` — each the stock MX-KV row
byte-for-byte plus the one `--hf-overrides '{"head_dtype": "float32"}'`
arg; the certified rows' bytes untouched (the twin's absent-list drift
catch). Faces `battery,repro`, six passes in the one boot per posture:
**A** battery (unsalted, boot-fresh cold), **B** battery_repeat (the
stock salt, cold), **C/D** the fresh cold salts, **E** unsalted warm
(rides A's blocks), **F** the stock salt warm (rides B's namespace);
every thinking request of the ladder passes carries `logprobs: true,
top_logprobs: 2`. Both legs closed `rc=0`, `RUNNER_SUMMARY ok=14
fail=0`, `BATTERY_REPEAT greedy_same=9/9 differs=-` (the battery face's
own repeat GREEN under the f32 head — the flash/onlegs-era m8 repeat red
did NOT recur), `analyze_rc=0` both, kernel windows clean
(`KERNEL_EVENTS_OK window=0 reboot=0`, rings dropped `reason=clean`),
`CHAIN_STOPPED_OK device=free` both.

## THE DELIVERABLE — the pre-declared call: **(A-MID) GRID-AMPLIFIED, BETWEEN BANDS on BOTH lanes — no divergence under f32**

The D-35 plan (banked byte-true at
`results/2026-12-28-xp09-headf32/probe-src/xp09_headf32_plan.md`)
declared the branch table — (A1) class-scale, (A2) wide, (A-MID) the
honest between-band read, (B) real pre-head, (C) persistent continuous,
(D) instrument-fail — and both lanes landed (A-MID):

> `XP09_HF32_VERDICT m8hf32 call=(A-MID) GRID-AMPLIFIED, BETWEEN BANDS -- no divergence under f32, the tok4 continuous margin 0.0653 (0.06-0.25): the bank reads the exact head gaps beside this call`
>
> `XP09_HF32_VERDICT m4hf32 call=(A-MID) GRID-AMPLIFIED, BETWEEN BANDS -- no divergence under f32, the tok4 continuous margin 0.1398 (0.06-0.25): the bank reads the exact head gaps beside this call`

**The override PROVED live, data-level** (the (D) gate): the GRID
census — the four logprob-carrying passes per lane x 512 two-top gaps
each, eight rows — reads `on_grid=0 exact_ties=0 frac=0.000` on every
row, both lanes. The banked bf16 signature (every gap an exact 0.125
multiple, m4's same-cell exact ties included) is inverted exactly as
the D-36 census predicted: the f32 head frees every gap off the grid. A
silent fallback or a plumbing miss could not pass as a green arm — it
would have read (D) by construction.

**The divergence is GONE under f32, on both lanes.** The m8 lane's
`prompt03_thinking`: `unique_texts=1 of 6` — the 1050-family variant
NEVER appeared in any of the six passes (a through f byte-identical);
the m4 control likewise `1 of 6`;
`face_control_thinking_only_diverges=0` both lanes. Every deterministic
face `unique_texts=1 of 6` on both lanes; the sampled faces `2 of 6`
only via the B-pass `missing` cell (the coverage design below), their
five real texts byte-identical. The matrix: `same=17/17` on every non-B
pair on BOTH lanes — the m8 c-involving thinking pairs that fired in
the repro ladder are absent here. **The family identity, measured**
(the post-bank comparison, never assumed): the f32 ladder's m8 thinking
text is BYTE-IDENTICAL to the banked 1041-family
(`results/2026-12-27-xp09-repro/m8repro`'s five-pass stable text), and
splits from the 1050-family at exactly the banked character offset 21
(`'simple.'` vs `'simple arithmetic'`); the m4 f32 text byte-identical
to its banked family. The knob changes NOTHING in the model's stable
output — it removes the grid-induced variant alone.

**The continuous margins at the old flip region (tok4)** — the true
pre-cast separations the banked instrument could not see:

- m8: c `0.12377166748046875` / d `0.06527328491210938` /
  e `0.10341453552246094` / f `0.23582643270492554` — the tightest
  **0.0653** (pass d);
- m4: c `0.2602158188819885` / d `0.19347381591796875` /
  e `0.15528488159179688` / f `0.13983154296875` — the tightest
  **0.1398** (pass f).

The honest between-band read, exactly as the plan declared it: the m8
tightest continuous margin (0.0653) sits AT the class-band boundary
(~0.06 absolute — the measured ~3e-3 relative MX class error at logits
~20) and misses the (A1) class-scale branch by 0.005 logit; no m8
margin reaches the wide band (0.25). The bf16 head's output cast is
therefore proven THE AMPLIFIER — the seat of the divergence's FORM: the
cast snapped these 0.065-0.236 continuous gaps onto the 0.125/0.25 grid
steps (and m4's pairs into single cells), and the cross-pass
sub-margin perturbations crossed a rounding boundary there — under f32
the same perturbations flip nothing. The bound this ladder adds: the
in-boot cross-pass perturbations themselves stayed BELOW the smallest
continuous margin in both boots — **< 0.0653 logit at the m8 thinking
decode's flip region**. One honest asymmetry: the m4 control's pass-c
margin (0.2602) alone reaches the wide band — a single-pass read would
call (A2) there; the lane call rides the tightest, as pre-declared.

**The m4 control's pre-declared expectations, both CONFIRMED**: the
stock exact ties (same-cell collapse) OPENED into small continuous gaps
(`exact_ties=0`, the four gaps 0.1398-0.2602 — the collapse the repro
bank inferred, now measured); the lane stayed byte-stable (no
divergence anywhere, its stock form).

## THE REFINEMENT to the frozen repro bank (the erratum rides THIS bank; frozen banks are never edited)

The repro rung's (b) call stands as banked in its observable claims —
the flip real, the measured post-cast gaps 0.125/0.25 exactly as
printed, `near_tie=0` as measured. Its INFERENCE — "flipping needs a
~0.1-logit perturbation, roughly 30x the class band" — read the GRID
STEP as the margin: those gaps were POST-CAST values, quantized by the
very bf16 head under test. The continuous margins at the same flip
region are 0.0653-0.2358 (m8) — the tightest one class-band width, not
30x. The (a) near-tie branch the repro bank closed as unreachable was
unreachable ONLY on a bf16-logits chain; under f32 it is measurable,
and the measurement lands at the boundary: the amplification is PROVEN
(the divergence never occurs under f32 in either boot), and the deeper
noise source is BOUNDED (< 0.0653) but not seated. The frozen repro
bank stands as written; this correction rides here.

## The B-pass coverage design (unchanged from the repro bank)

Every pair involving **B** shows the 8 sampled stems as `:missing`
(`ab same=9/17`, etc.) — the stock `battery_repeat` re-asks ONLY the
battery's deterministic faces (the 8 greedy stems + the thinking stem,
`greedy_same=9/9`; `tools/vllm-xpu/run_battery.sh:740`); the B rows'
sampled cells are vacuous by construction, honest-by-design, never an
instrument defect. Every other cell is complete and green on both
lanes.

## The instrument record

- The twin: GREEN TWICE (`TWIN: 153 ok, 0 failed` x2; all 154 verdict
  lines AND all 111 arm headers byte-identical across the two runs —
  the stability law); the five standing gates green on the STAGED
  bytes BEFORE the twin ran (hooks-before-twins;
  `.scratch/gates_headf32_staged/` gates=5 red=0); the analyzer smoke
  asserted every branch of the pre-declared table (A1/A2/A-MID/B/C/D in
  both forms/NO-MARGINS/NO-DATA + the control — `SMOKE_OK`) over the
  exact emitted analyzer bytes; the runner + twin are commit
  `5867549811` (main = origin = github, readback both:
  `5867549811bf6f1d13f0a8656c64a5e7cef4bd40`).
- The ship: runner `afe86c9458b4247f0c605970a5b6347d` -> rig
  `/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh` (rig md5
  equal); driver `7b1b0bad...` + analyzer `7ad66b44...` ->
  `/root/xp09probe/` (md5 equal); ship and launch in SEPARATE ssh
  calls; the free-port precondition verified before the ship (the
  port-8000 seat refused connections — the no-reference posture's
  precondition held, no incumbent).
- The transfer verification: all 648 leg-tree files md5-equal both ends
  (the leg-tree tar md5 `51501bcbdb5b65b4830d15952a981b10`); the two
  compare-tool defects the compare surfaced — the rig-vs-local sort
  collation (fixed by re-sorting BOTH lists under `LC_ALL=C`) and the
  MSYS md5sum binary marker (` *` vs the rig's two-space form, fixed
  by the normalized-list compare) — were COMPARE artifacts, never
  evidence defects, root-caused from bytes (law 13) before the lists
  were trusted; the two leg logs and the driver log fetched with their
  own md5 checks.
- The ladder's routing law carried live: `LADDER leg m8hf32 rc=0`,
  `LADDER leg m4hf32 rc=0`, `analyze_rc=0` both — the rc=3-only
  NO-COMPARE routing never fired (no refusal this ladder).
- NO FIX SHIPS from this leg (law 13, the plan's own declaration): the
  f32 head is a MEASUREMENT arm, never an adopted posture — the
  certified lanes keep the stock head; no engine byte changed (the
  knob is a serve arg on two new optional postures).

## Provenance

- The bank tree (656 files at census time): `m8hf32/` + `m4hf32/` leg
  trees (preflight/ + close/ + the posture dirs'
  a/{battery,battery_repeat,repro_c,repro_d,repro_e,repro_f} + the
  boot/memory/identity records) + `m8hf32.log` + `m4hf32.log` +
  `xp09headf32-ladder.driver.log`; the 648 leg-tree files md5-equal both
  ends.
- `probe-src/` (the AS-RUN instrument bytes, md5-equal to the shipped
  forms): `xp09_headf32_plan.md` `961061e4b2b72b3156ffd2b02d90ebf9`,
  `xp09_headf32_derive.py` `54c533aaf032ecf2bda5ce1e9b2300c3`,
  `xp09_headf32_smoke.py` `ca3b64e40d409f5893cb558646ac2a7b`,
  `xp09_headf32_ladder.sh` `7b1b0bad3ba460aa4b612ae01a49bb31`,
  `xp09_headf32_analyze.py` `7ad66b442bafb8b336dee4fd4c46d02f`.
- The runner + twin: tracked at `tools/vllm-xpu/run_battery.sh`
  (`afe86c94...`) + `run_battery_twin.sh`, commit `5867549811`
  (readback both remotes).
- Redaction: the wholesale RFC1918 census over every bank file (the
  656-file population, 10/8 + 172.16/12 + 192.168/16) returned ZERO
  carriers — a null pass proven non-vacuous (a planted carrier fired
  every class, count=1 each); the note
  `results/REDACTION-2026-12-28-xp09-headf32.md` documents it. No caps
  this lane (the stock image; nothing persisted rig-side beyond the
  banked trees).

## NEXT

The (A-MID) call directs the seat census onward with a MEASURED
continuous size bound replacing the grid artifact: the pre-head
cross-pass perturbations at the thinking decode are bounded **< 0.0653
logit** (the smallest margin the f32 ladder did not flip, m8 pass d) —
class-band-adjacent. The census population is unchanged — the
sampler/batch path, the MoE/GDN expert path, the MTP drafter, the
shared MX mechanism outside the attention kernels; the next rung's own
D-35 plan names the order (host-side authoring per D-36). The lane
stays a working candidate, UNGATED. GA-tag watch HELD (`770a0d5eab`
consumed — only NEW tags open rungs). The HF token stays private
(mode-600).
