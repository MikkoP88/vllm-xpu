# XP-09 repro ladder — VERDICT

**The run**: one ladder, `LADDER start 2026-12-27T11:32:33Z` -> `LADDER end
2026-12-27T11:50:32Z` (18 min), driver `xp09_repro_ladder.sh` md5
`8d0505b3d02200508887d67652543af6`, image `vllm-xpu:v0.36.0-106a6bd8` —
THE STOCK IMAGE: no layer, no hook, no caps (the plan's own point — the
hook's absence removes the probe/flash legs' one variable; the divergence
is chased on the pure serving faces). Two fresh-boot legs, GPU-serial,
faces `battery,repro`, six passes of the 17-stem battery in the one boot
per posture: **A** battery (unsalted, boot-fresh cold), **B**
battery_repeat (the stock `vllm-test-xpu-repeat-2` salt, cold), **C/D**
the fresh cold salts `vllm-xpu-repro-c`/`-d`, **E** unsalted warm (rides
A's blocks), **F** the stock salt warm (rides B's namespace); every
thinking request of the ladder passes carries `logprobs: true,
top_logprobs: 2` (the margin instrument). Both legs closed `rc=0`,
`RUNNER_SUMMARY ok=14 fail=0`, `BATTERY_REPEAT greedy_same=9/9 differs=-`
(the battery face's own repeat stayed GREEN in both legs — the flash-era
battery-face red did NOT recur this ladder), `REPRO_LADDER n_ok=68` both,
kernel windows clean (`reboot=0`, rings dropped `reason=clean`),
`CHAIN_STOPPED_OK device=free` both.

## THE DELIVERABLE — the pre-declared call: **(b) WIDE-MARGIN REFUTATION**

The D-35 plan (banked byte-true at
`results/2026-12-27-xp09-repro/probe-src/xp09_repro_plan.md`)
declared three branches; the m8 lane landed in **(b)**:

> `XP09_REPRO_VERDICT m8repro call=(b) WIDE-MARGIN REFUTATION -- a
> perturbation beyond the class band at every split`

**The reproduction (in-boot, one engine, six passes)**: the m8 lane's
`prompt03_thinking` diverged in exactly ONE pass of six — pass **c** (a
fresh cold salt) produced the 1050-char variant; the other five passes
(a, b, d, e, f) are byte-identical at 1041 chars
(`unique_texts=2 of 6 lens=1041,1041,1050,1041,1041,1041`). The split
`XP09_REPRO_SPLIT ... first_diff=21` — the SAME character offset 21 as
the flash leg's cold pass (the banked 576/1050 pair splitting at 21,
head `'simple arithmetic'` vs `'simple.'`): the SAME degenerate family,
not a new random divergence. The intermittent form is confirmed live
in-boot: the flash leg saw it in the battery's own repeat, this ladder
in the c pass alone — the instability fires at roughly one pass per
boot, never deterministically.

**The margin instrument's answer** (the thinking requests' top-2
logprobs at the split token, `split_tok=4`):

- the 1050-family pass (c): `' arithmetic'` at -0.9669, `'.'` at
  -1.0920 — **a_gap=0.1250**;
- the 1041-family passes: `'.'` at -0.9035/-0.8961/-0.9449, with
  `' arithmetic'` second — **b_gap=0.1250-0.2500**;
- `rank_flip=1`, with `top1_gap` 0.0634 (cd), 0.0709 (ce), 0.0220 (cf),
  **`near_tie=0` at every split**.

The pre-declared (a) branch — a near-tie rank flip inside the ~0.05-logit
band, the measured ~3e-3 attention-class error amplified at a tight
margin — is **REFUTED**: the top-2 gap inside every pass is 0.125-0.25
logit, and flipping that ranking requires a perturbation on the order
of ~0.1 logit at the split token — roughly 30x the class band the
prior rungs measured (verify split v5 ~3e-3, flash continuation ~3e-3).
**The thinking-cell divergence is NOT the MX-attention numerics class,
nor a tight-margin amplification of it.**

**The m4 control**: `XP09_REPRO_VERDICT m4repro call=NO-SPLIT -- the
ladder's passes matched on every face (the banked class did not fire)` —
all 15 pairs `same=17/17` (the b-rows' sampled cells excepted by design,
below), `prompt03_thinking unique_texts=1 of 6`, the 1041-family text
byte-stable across all six passes including both fresh cold salts. The
class is **m8-only**, confirmed in the same ladder form, in-boot, on the
same image.

**The two observables, now both directed** (the D-36 pair analysis's
split, carried): the DEGENERATION (the quote-echo loop both variants
fall into) is precision-independent — the shared MX mechanism, outside
attention (whose kernels are proven correct to class at production
geometry on both postures); the INSTABILITY (which variant a pass
produces) is m8-only and — per this ladder — rides a perturbation an
order of magnitude beyond the attention rounding class. **The seat
census escalates with the margin as the size bound: whatever perturbs
the thinking decode's logits does so at the ~0.1-logit scale** — the
sampler/batch path, the MoE/GDN expert path, the MTP drafter, the
shared MX mechanism OUTSIDE the attention kernels are the census
population; the next rung's D-35 plan names the order.

## The matrix and the B-pass coverage design

The 15-pair matrix (`repro_report.md`, both lanes) carries one
systematic shape: every pair involving **B** shows the 8 sampled stems
as `:missing` (`ab same=9/17`, etc.). Root cause (the runner's own
bytes, `tools/vllm-xpu/run_battery.sh:706-711`): the stock
`battery_repeat` re-asks ONLY the battery's deterministic faces (the 8
greedy stems + the thinking stem, `greedy_same=9/9`); the sampled
stems are never asked in B, so the analyzer records them `missing` —
honest-by-design, never an instrument defect, and the B rows' sampled
cells are vacuous by construction. Every other cell is complete: the
m8 divergence is confined to `prompt03_thinking` pairs involving c
(ac/bc/cd/ce/cf); the m4 matrix is fully green.

## The leg census corrected at bank time (law 13; the citation gate's catch)

This section was drafted as an erratum against the flash VERDICT's
"probe-era 9/9" — and the citation gate caught the draft itself
mis-recalling: the cited log does not exist in the probe bank. The
banks' own stamps, re-read line by line (all four m8 legs, and the m4
control's):

- `results/2026-12-26-xp09-onlegs/launch3-fix2/mx8kv-fix2.log:10-11` —
  the onlegs m8 leg: repeat `greedy_same=8/9 differs=prompt03_thinking`,
  battery `FAIL n_ok=17`;
- `results/2026-12-26-xp09-probe/m8probe.log:10-11` — the probe m8 leg:
  repeat `greedy_same=9/9 differs=-`, battery `_OK n_ok=17` (the probe
  VERDICT's own "known in-boot drift form" record);
- `results/2026-12-26-xp09-flash-capture/launch/m8flash.log:10-11` —
  the flash m8 leg: repeat `greedy_same=8/9 differs=prompt03_thinking`,
  battery `FAIL n_ok=17`;
- `results/2026-12-27-xp09-repro/m8repro.log:10-11` — this ladder:
  repeat `greedy_same=9/9 differs=-`, battery `_OK n_ok=17`, the split
  firing in pass c alone (the 1050-family; the other five passes the
  1041-family).

The correction, three parts. (1) The flash VERDICT's numbers were
byte-true — its "probe-era 9/9" stands — but its clean-counterexample
reading does not: `n_ok=17` at the battery face is in EVERY leg's log
on BOTH lanes (the m4 control included,
`results/2026-12-26-xp09-probe/m4probe.log:11`,
`results/2026-12-26-xp09-onlegs/launch3-fix2/mx4kv-fix2.log:11`,
`results/2026-12-26-xp09-flash-capture/launch/m4flash.log:11`,
`results/2026-12-27-xp09-repro/m4repro.log:11`) — the calibration-era
drift is lane-shared, the degeneration half of the D-36 pair, never an
m8-only mark. (2) What is m8-only is the INSTABILITY, and its per-leg
form varies: repeat-face red at onlegs and flash (8/9 each),
cross-pass divergence over a green repeat at the probe leg (its warm
and cold sampled captures pairwise distinct, 692 vs 872 chars) and at
this ladder (pass c alone). (3) The D-36 pair analysis's compressed
"probe 8/9" had conflated the two banks — the 8/9 is the onlegs leg's
repeat record, never the probe bank's. The frozen banks stay as
written; this correction rides here.

## The instrument record

- The runner's `repro` face + the twin's five repro arms: twin GREEN
  TWICE (`TWIN: 151 ok, 0 failed` x2, whole outputs cmp-proven
  byte-identical) + the D-37 parallel EQUIVALENT proof (11 groups, all
  rc=0, `TOTAL ok=151 failed=0 bad_groups=[]`, aggregator FULL-mode
  `EQUIVALENT=yes serial_lines=261 compared=261 agg_lines=261`,
  `PTWIN_GREEN`) — the pre-rig-runner-validation directive satisfied;
  the record is commit `9341be5b6a` (main = origin = github, readback
  both).
- The five landing gates 5/0 over the complete staged bytes at commit
  time (the .scratch/gates_repro_commit record). The first bank-staged
  gates run then caught two reds over the byte-frozen plan (probe-src/
  is the as-shipped md5, never edited): the legacy sweep redded on
  the plan's execution-chain prose quoting the predecessor era's
  rig-address variable name (line 119 — the fork's own chain reads
  VLLM_TEST_XPU_HOST, the registry's family), allowed with its
  reason; the citation gate redded on the plan's three abbreviated
  bank-path forms, allowed with their reasons (the full paths resolve
  in the fork). The citation gate also caught this VERDICT's own
  wrong-bank citation — the erratum draft's probe/onlegs conflation —
  corrected in the leg-census section above. No evidence byte was
  altered; the catches and their fixes are this bank's own law-13
  record.
- The ship: runner `dfa4582cb544402504c9a181ebc2ada3` -> rig
  `/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh`; analyzer
  `06c4503dacd20ef943bbd3802e1a427a` + driver `8d0505b3...` ->
  `/root/xp09probe/`; all three rig md5s == manifest. Ship and launch
  in SEPARATE ssh calls; the pre-ship leg census clean.
- The ladder's routing law carried live: `LADDER leg m8repro rc=0`,
  `analyze_rc=0` both legs — the rc=3-only NO-COMPARE routing never
  fired (no refusal this ladder).
- NO FIX SHIPS from this leg (law 13, the plan's own declaration — the
  leg measures; a NEW-CLASS red was the deliverable and the (b) call
  is it).

## Provenance

- The bank tree (651 files from the tar md5
  `71162b47c6b5cded5eeed1efe2644f2e`, fetched md5-equal both ends):
  `m8repro/` + `m4repro/` leg trees (preflight/ + close/ + the posture
  dirs' a/{battery,battery_repeat,repro_c,repro_d,repro_e,repro_f} +
  boot/memory/identity records), `m8repro.log`, `m4repro.log`,
  `xp09repro-ladder.driver.log`, each leg's `repro_report.md` +
  `repro_analyze.log`.
- `probe-src/` (the AS-RUN instrument bytes, md5-equal to the shipped
  forms): `xp09_repro_plan.md` `32354114fdb7e4fee7b3b093bb3ee181`,
  `xp09_repro_ladder.sh` `8d0505b3d02200508887d67652543af6`,
  `xp09_repro_analyze.py` `06c4503dacd20ef943bbd3802e1a427a`,
  `xp09_repro_derive.py` `bc501a5331502a9f0ce1f03bbe3cce4b`,
  `xp09_repro_smoke.py` `4e6c8076f711eac7f03974970858b6bd`.
- The runner + twin: tracked at `tools/vllm-xpu/run_battery.sh`
  (`dfa4582c...`) + `run_battery_twin.sh` (`34ca57a5...`), commit
  `9341be5b6a`.
- Redaction: the wholesale RFC1918 census over every bank file (10/8 +
  172.16/12 + 192.168/16) returned ZERO carriers — a null pass proven
  non-vacuous (a planted carrier fires every class); the note
  `results/REDACTION-2026-12-27-xp09-repro.md` documents it. No caps
  this lane (the stock image; nothing persisted rig-side beyond the
  banked trees).

## NEXT

The seat census outside attention, directed by the (b) call's size
bound (~0.1-logit-scale logit perturbations at the thinking decode):
its own D-35 launch plan first (host-side authoring per D-36; the
sampler/batch path, the MoE/GDN expert path, the MTP drafter, the
shared MX mechanism outside the attention kernels), then the gated
rung. The lane stays a working candidate, UNGATED. GA-tag watch HELD
(`770a0d5eab` consumed — only NEW tags open rungs). The HF token stays
private (mode-600).
