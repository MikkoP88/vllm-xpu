# The XP-09 repeat-divergence repro rung — the D-35 launch plan

Post-attention hunt, question 1. Authored host-side from banked bytes
only (D-36) BEFORE any rig time. Banked with the leg at completion.

## The banked evidence base (no rig contact)

The divergence's scope, measured over the two banked legs' own content
hashes and reasoning texts:

- `results/2026-12-26-xp09-flash-capture/m8flash/.../a/` vs
  `results/2026-12-26-xp09-onlegs/launch3-fix2/mx8kv-fix2/.../a/` — the
  mxfp8-KV lane's `prompt03_thinking` cell: **every sampled pass is
  pairwise distinct** (probe warm 692 / probe cold 872 / flash warm 576 /
  flash cold 1050 chars; first-diff offsets 21, 204 and 384). The cell
  diverged in EVERY m8 leg banked — probe
  `results/2026-12-26-xp09-onlegs/launch3-fix2/mx8kv-fix2.log:10`
  (`greedy_same=8/9 differs=prompt03_thinking`), flash
  `results/2026-12-26-xp09-flash-capture/launch/m8flash.log:10` (the
  same form).
- The mxfp4-KV lane: **byte-stable everywhere** — 17/17 faces
  cross-leg, 9/9 in-leg, the reasoning text 1041 chars identical across
  both legs and both cache states.
- Every other face, both lanes: byte-stable across legs and cache
  states — including `prompt03` GREEDY (the 128-token non-thinking
  answer, stable on both lanes per
  `results/2026-12-26-xp09-onlegs/VERDICT.md`: "prompt03 greedy alone
  stays byte-identical on both"). Only the 512-token thinking decode
  wobbles, only on m8.
- The degeneration itself (the quote-echo to the reasoning cap) is on
  BOTH lanes — precision-independent, the shared MX mechanism
  (`results/2026-12-26-xp09-onlegs/VERDICT.md`'s census: the two lanes
  byte-identical to each other on 6/9 cells including every degenerate
  cell). The INSTABILITY is m8-only: a second observable with a
  different seat.

**The erratum this rung's bank owes**: the flash bank's law-13 record 1
(`results/2026-12-26-xp09-flash-capture/VERDICT.md`) claims "the
probe-era leg on the SAME posture 9/9" and calls the divergence
"intermittent" — both contradicted by the probe bank's own log line and
texts above. The probe bank itself was honest (its VERDICT records the
offset-204 drift); the flash bank mis-recalled it. Frozen banks are
never edited — the correction lands here.

## The question

Is the m8 thinking-cell instability:

- **(a) near-tie amplification** — the measured MX class error
  (rel ~3e-3, `results/2026-12-26-xp09-flash-capture/flash_report.md`)
  flipping genuinely-tight top-2 margins at some steps of this one
  stream (a property, not a separate defect — m4's stream simply sits
  at wider margins); or
- **(b) a wider perturbation** — margins at the split are far beyond
  the class band, meaning a bigger engine-side wobble the hunt must
  then localize; or
- **(c) state-structured** — some in-boot passes match each other,
  naming the state axis (cache namespace, pass order) the divergence
  actually rides.

## The measurement (one boot per posture, faces-only, in-boot repeats — D-35)

The repro ladder, driven by a leg driver derived from the flash
ladder's bytes (the routing-fixed host form, banked
`results/2026-12-26-xp09-flash-capture/probe-src/`):

1. **The stock battery, unchanged** — the control (its 9 faces, its one
   salted repeat; the driver asserts the greedy-face content hashes
   against the flash bank's m8 forms where the lane is byte-stable).
2. **The ladder: 6 passes of the full 9-face battery in the same
   boot** — A unsalted (boot-fresh, cold), B/C/D under three distinct
   cold salts, E unsalted again (warm — rides A's blocks), F under
   salt-1 again (warm — rides B's namespace). Content-hash every pass
   against A; the unique-text count over the 6 and the 15-pair match
   matrix name the structure. All in-boot (D-35: in-boot repeats are
   the currency; no second legs).
3. **The margin instrument** — the ladder's thinking-face requests
   carry `logprobs: true, top_logprobs: 2`. At every pairwise split the
   driver prints both passes' top-2 (token, logprob) at the split step,
   token-aligned from the logprobs' own token strings. The stock
   battery's requests stay unchanged.
4. **The m4 control ladder** — the same ladder on the mxfp4-KV lane,
   expected fully stable; its thinking margins print too (the m8-vs-m4
   margin contrast is itself the (a)-test's baseline).

## The criteria (pre-declared)

- **(a) NEAR-TIE CONFIRMED**: at a split step the two passes show a
  top-2 rank flip whose top-1 gap is < 0.05 logit units AND the two
  passes' top-1 logits differ by < 0.05 — the class band can flip it.
  Verdict: the instability is the measured class error amplified at
  near-ties; the defect question becomes WHY this stream's margins sit
  that tight (the fp8-KV calibration lane's same-step margins are the
  parity comparison), and the degeneration hunt continues at its own
  seat. No fix from this leg.
- **(b) WIDE-MARGIN REFUTATION**: a split whose top-1 gap is >= 0.05
  with the passes' top-1 logits far apart — a perturbation beyond the
  class band exists; the post-attention seat census escalates with the
  margin as the size bound. No fix from this leg.
- **(c) STATE-STRUCTURE**: the 6-pass matrix's match pattern names the
  axis (if any passes match, WHICH). If all 6 are unique, the
  instability is per-pass — every decode rolls fresh.
- **The lane control**: any m4 divergence kills the m8-only class and
  widens the hunt (banked either way).
- **The face control**: any greedy-face divergence across the ladder's
  6 passes kills the thinking-only class (banked either way).

No fix ships from this leg (law 13: no cause is proven; the leg
measures). The caps already rig-side stay untouched (no capture hook
rides this leg — the ladder is pure serving faces; the hook's absence
removes one variable the probe/flash legs carried).

## The execution chain (after this plan)

Driver authoring (derived from the flash ladder's committed bytes,
count-asserted edits, never a retype) -> the whole-runner twin green
TWICE (the pre-rig validation directive; serial and parallel modes
EQUIVALENT per D-37) -> the standing gates on staged bytes ->
ship (ARC_RIG from env, separate ssh + md5) -> launch in a SEPARATE
ssh call -> the HOT-CHAIN close -> the bank (the erratum above + the
ladder matrix + the margin table; born-redacted; SHA256SUMS last, no
self-line) -> push BOTH remotes with readback.
