# XP-10 seat-census ladder — VERDICT

**The run**: TWO launches, one ladder each, image `vllm-xpu:v0.36.0-106a6bd8`
— THE STOCK IMAGE (no layer, no hook; the f32 head rides the posture args
alone), posture `qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32` (the BANKED
measurement row, the head-f32 rung's own posture — a measurement arm,
never an adopted posture), TP2, MTP k3, graph on. Launch 1
`07:21:12Z -> 07:28:35Z` (the refused record: seat5 GREEN, seat1 REFUSED
at the driver's own parse gate, the honest ledger below); launch 2
`07:40:35Z -> 07:54:55Z` — both legs `rc=0`, `RUNNER_SUMMARY ok=13
fail=0` EACH, kernel windows clean (`KERNEL_EVENTS_OK window=0
before=32 after=32 reboot=0` both legs), `QUIESCE_CLOSE_OK`,
`CHAIN_STOPPED_OK device=free` both. The runner
`tools/vllm-xpu/run_battery.sh` md5 `e46caabbf159b93dd0b50545134fdcad`
(commit `74349addf6`, = origin = github readback both) — UNCHANGED
through the whole ledger below: every launch-1 defect was the DRIVER's
or the ANALYZER's own, never the runner's.

## THE DELIVERABLE — the pre-declared call: **V2 RUN-TO-RUN — THE GEMM STACK IS NOT BIT-REPRODUCIBLE RUN-TO-RUN; THE CENSUS CLOSES, NO ENGINE CHANGE**

The D-35 plan (banked byte-true at
`results/2026-12-28-xp10-seat-census/probe-src/xp09_seat_plan.md`) declared the question — which class
carries the banked cross-pass logit perturbation (~0.01-0.14 top-1
delta, global from position 0, a 69-token single-chunk cold prefill,
identical request bytes): (1) stale-byte coupling, (2) run-to-run GEMM
nondeterminism, (0) salt-reopen — and the branch table. The
measurement: boot 1 (seat5) = A1 (fresh salt a1) -> A2 (fresh salt a2)
-> CHURN (the battery's own ~512-token generation, a different shape
class, no logprobs) -> A3 (fresh salt a3) -> W1 (the a1 salt AGAIN,
warm on A1's blocks); boot 2 (seat1, a FRESH boot) = A1' (the same a1
salt re-created in a fresh namespace) — THE CROSS-BOOT PAIR, the
verdict axis. Every probe the banked ladder request byte-for-byte
(temperature=0, logprobs=2, max_tokens=512) with only the `cache_salt`
differing; the comparator exact float equality over all 512 positions'
top-2 pairs.

> `XP10_SEAT_VERDICT call=V2 RUN-TO-RUN -- the cross-boot pair differs
> (dmax 0.1127) at the in-boot colds' own class (in-boot dmax 0.1840):
> the GEMM stack is not bit-reproducible run-to-run, the perturbation an
> irreducible kernel-noise class the bf16 head cast amplifies at
> sub-margin seats; the census closes with the amplifier account
> complete, no engine change (law 13)`

**The measured table** (all five pairs n=512, every position's top-2
read; `first_val_diff=0` — the perturbation is global from position 0,
the banked class's own signature):

| pair | axis | val_neq | tok_neq | dmin | dmax |
|---|---|---|---|---|---|
| A1A2 | in-boot back-to-back | 512 | 0 | 4.766e-07 | 0.183955 |
| A1A3 | in-boot around-churn | 512 | 0 | 3.575e-07 | 0.14943 |
| A2A3 | churn-interleaved | 512 | 0 | 2.377e-07 | 0.0841095 |
| A1W1 | warm-on-a1-blocks | 512 | 0 | 8.340e-07 | 0.12557 |
| XBOOT | cross-boot | 512 | 0 | 2.381e-07 | 0.112656 |

**The cross-boot dmax 0.112656 sits INSIDE the in-boot colds' own
envelope [0.0841, 0.1840]** — the pre-declared V2 criterion verbatim
("A1 vs A1' differ at the same ~0.01-0.14 scale as the in-boot cold
pairs"). No stale-byte asymmetry exists to hunt: a fresh boot reproduces
the in-boot colds' own noise scale, nothing more.

**The records**:

- **Zero token divergence everywhere** (`tok_neq=0,
  first_tok_diff=-1` all five pairs) — the plan's guard holds: no text
  flip under the f32 head; the head-f32 rung's continuous margins
  (0.0653-0.2602, bank `2026-12-28-xp09-headf32`) carry the noise
  without a flip.
- **The warm record** (`XP10_SEAT_WARM w1_vs_a1 val_neq=512
  dmin=8.33999e-07 dmax=0.12557`): the warm-vs-cold roundtrip differs
  at the SAME irreducible class — maximal cache reuse does not pin
  bits either. The plan expected the flash-capture ~3e-3 class; the
  stock-image + f32-head measurement reads the noise class instead —
  a finding banked, the strongest V2 corroboration the leg could give
  (warm reuse reproduces compute to the noise floor, no better).
- **The churn record** (`XP10_SEAT_CHURN churn_len=1054
  interleaved_dmax=0.0841095 backtoback_dmax=0.183955 axis=equal-class`):
  the churn-interleaved pair is NOT larger than back-to-back (the plan:
  "equal scales stay silent on the axis") — no stale-byte
  corroboration; the churn ran (its 512-token generation measured,
  all 512 tokens inside the reasoning window, content 0 chars +
  reasoning 1054 chars — the two-field read below).
- **The engine posture proven live in both legs**: QUIESCE + boot +
  battery all green twice, GPU-serial, no engine byte touched — the
  measurement-leg declaration (law 13) kept: whatever verdict landed,
  the follow-up is a census result, never a patch. V2 landed: the
  certified lanes stand, the perturbation line CLOSES — irreducible
  kernel noise, amplified at sub-margin seats by the banked bf16
  lm_head output-grid cast, bounded < 0.0653 logit by the head-f32
  rung.

## THE HONEST LEDGER — launch 1's two defects, root-caught from bytes (law 13), both fixed at their sources, both proof-classes born

**Launch 1** (`07:21:12Z -> 07:28:35Z`, driver log `results/2026-12-28-xp10-seat-census/launch1/`): seat5
ran the WHOLE five-arm battery GREEN (`RUNNER_SUMMARY ok=13 fail=0`,
kernel window clean, chain stopped, device free — the engine booted,
served, closed healthy); seat1 NEVER STARTED:

> `/root/xp10probe/xp10_seat_ladder.sh: line 87:
> VLLM_TEST_XPU_SEAT_ARMS=a1: command not found` (`results/2026-12-28-xp10-seat-census/launch1/seat1.log`,
> 92 bytes — the class's live proof)

**Defect 1 — THE EXPANDED-PREFIX COMMAND-WORD TRAP**: the driver's
`leg()` passed the arms knob as a command-prefix word from an expansion
(`${arms:+VLLM_TEST_XPU_SEAT_ARMS=$arms} bash "$RUNNER"`). Bash
classifies assignment words at PARSE time; a word whose leading token
comes from an expansion is never re-classified as an assignment — after
expansion it became the COMMAND word (`rc=127`) and the runner call
became its argument, never running. With `arms` empty (seat5's default
leg) the word vanished and the call ran green — the defect invisible
on the default path, and `bash -n` blind to it (valid bash). The twin
had validated the RUNNER's handling of the knob; NOTHING had validated
the DRIVER's own passing mechanism — the validation gap this leg
names and closes. THE FIX (at the derivation source
`results/2026-12-28-xp10-seat-census/probe-src/xp10_seat_driver_derive.py`, count-asserted): the
standalone form — `if [ -n "$arms" ]; then export
VLLM_TEST_XPU_SEAT_ARMS=$arms; else unset
VLLM_TEST_XPU_SEAT_ARMS; fi` — plus the forever count-assert
(`${arms:+` == 0). Driver md5 `705f35b2` (launch 1, the defective
form) -> `20f0a39e` (the fixed form, shipped, launch 2). THE PROOFS
BORN: `results/2026-12-28-xp10-seat-census/probe-src/xp10_prefix_expansion_probe.sh` (the isolated
parse-law probe, identical on MSYS 5.2.37 + WSL2 5.1.16 + proven live
on the rig's 5.2.21) and `results/2026-12-28-xp10-seat-census/probe-src/xp10_driver_smoke.sh` — a NEW
validation class: the real `leg()` bytes extracted from the ladder's
own file (extracted to a file then sourced, never eval'd) and run
against a stub runner that records its env; the smoke asserts the
knob reaches the runner for seat1, stays unset for the default leg,
and the unset branch holds after an armed call. GREEN TWICE on the
host before any re-launch.

**Defect 2 — THE ANALYZER'S MISSING-LEG CRASH**: with seat1's leg dir
absent, the analyzer crashed where it owed the census a named record
(`results/2026-12-28-xp10-seat-census/launch1/seat_analyze.log`, the banked traceback: `FileNotFoundError:
[Errno 2] No such file or directory: '/work/seat1'`, line 119 of the
launch-1 analyzer md5 `9872f9ee`) -> the driver's own NO-REPORT gate
caught it honestly (`SEAT analyze XP10_SEAT_VERDICT: NO-REPORT (analyze
rc=1)`, `report_failures=2`). THE FIX: the leg-dir guard — a missing
leg dir prints `XP10_SEAT_LEG <leg> NO-DATA leg_dir_missing` (rc=2,
stdout so the line lands in the report), and the smoke's NO-DATA case
suite gained the missing-leg case (proving the exact live shape:
FileNotFoundError never returns). Analyzer md5 `9872f9ee` ->
`c2ecd90f` (launch 2's as-run form — banked at
`results/2026-12-28-xp10-seat-census/probe-src/xp10_seat_analyze.launch2.py` + the rig's own preserved
copy `results/2026-12-28-xp10-seat-census/launch2/xp10seat-launch2-analyzer-asrun.py`).

**Defect 3 + 4 — THE CHURN-READ CONTRACT, root-caught POST-verdict from
the launch-2 bytes (the census completed, the records perfected)**: the
as-run report read `churn_text=missing` + `churn_len=-1` over a
PRESENT file. Root cause ONE (the face-name contract gap): the runner's
churn arm runs the battery's LAST prompt (`run_battery.sh:864`, `i=$(
${#BATTERY_PROMPTS[@]} - 1 ))`) — the file on the rig is
`results/2026-12-28-xp10-seat-census/launch2/seat5/qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32/a/seat_churn/prompt07_thinking_response.json` (1762 bytes, 07:46 — the
churn DID run, the A1A3 axis label honest) while the analyzer read the
probe arms' face name (`prompt03_thinking_response.json`) — a name
authored from the shared mental model, never derived from the runner's
emitted bytes; the smoke's fixtures replicated the same wrong name, so
the smoke was GREEN while the live read failed (the cross-instrument
field-order class: a pattern authored from memory, never derived from
the emitted bytes' order). Root cause TWO (the message-shape gap): the churn response
carries `content` = 0 chars, `reasoning` = 1054 chars,
`completion_tokens: 512 / reasoning_tokens: 512` — a thinking model
under the length cut writes its whole generation into the reasoning
window; the analyzer read only `content`. THE FIXES (at the source, md5
`c2ecd90f` -> `b95c31d0` the glob form -> `9f420c9f` the final
two-field read): the churn response is found by the DIR's SHAPE
(`churn_response()`: glob `*_response.json`, exactly one, never a face
name from memory) and the record reads both fields (`content +
reasoning`). The churn's logprob INSTRUMENT-FAIL check went live with
the same glob (it had been vacuous under the missing name). The smoke
grew the runner's real contract (the churn fixture rides
`prompt07_thinking`, content empty, the text in reasoning — the LIVE
shape) + the churn-missing record case (no churn arm: the census
proceeds, the record names the absence); re-derived, GREEN TWICE
(`results/2026-12-28-xp10-seat-census/probe-src/xp10_seat_smoke.py` md5 `7c51c885`).

**The re-analyze over the banked trees** (pure post-process, no boot —
the ladder's own analyze form, md5-gated ship in a separate ssh): the
final analyzer read the EXISTING leg trees and the oracle diff against
the as-run report is EXACTLY the two churn fields —
`churn_text=missing -> 1054`, `churn_len=-1 -> 1054` — every other
line byte-identical (`results/2026-12-28-xp10-seat-census/launch2/seat_report.md` the as-run record,
`results/2026-12-28-xp10-seat-census/launch2/seat_report_reanalyze.md` the completed record): the probes'
census NEVER moved across three reads of the same bytes, and the fix
is proven behavior-preserving on everything but the churn record.
**The verdict was NEVER in play**: all five pair censuses read the
probe arms under the correct face (n=512 everywhere); V2 stands on the
launch-2 as-run bytes alone.

**The run-1 twin red** (banked at `results/2026-12-28-xp10-seat-census/probe-src/xp10_seat_twin_run1.log`,
the honest record beside runs 2+3 GREEN TWICE 162/0 x2
whole-outputs-byte-identical): the prefix-array scalar trap — a
`run leg` call bound a temp scalar with literal parens
(`EXTRA_ENV=(...)` on a command prefix) — the same parse-time family
as defect 1, a distinct mechanism; banked to agent memory at the time
and asserted against at every later derive.

## THE BANK

- `results/2026-12-28-xp10-seat-census/launch1/` — the refused record complete: the seat5 tree (five arms
  GREEN), `seat5.log`, `seat1.log` (the rc=127 class proof),
  `seat_analyze.log` (the banked traceback), the empty
  `seat_report.md`, the launch-1 driver log, the launch log.
- `results/2026-12-28-xp10-seat-census/launch2/` — the census record: the seat5 + seat1 leg trees (154
  files together with launch1), both leg logs, the as-run report + the
  re-analyzed report + both analyze logs, the driver log, the launch
  log, the rig's preserved as-run analyzer copy.
- `results/2026-12-28-xp10-seat-census/probe-src/` — the D-35 plan, the fixed driver + its derive, the
  final analyzer + the as-run analyzer form, the smoke + its derive,
  the runner/twin/kindguard derives (the seat face's provenance,
  commit `74349addf6`), the parse-law probes (expanded-prefix +
  prefix-array), the driver smoke, the count-measure one-offs, the
  three twin run logs (the red run 1 + the green twice).
- `results/2026-12-28-xp10-seat-census/rig-transfer-md5list.txt` — the fetch fidelity record: tar md5
  `87527c829e7b3043f9a6ff2545edd88e` BOTH ends + the full 154-file
  tree md5 IDENTICAL both ends (`TREE_MD5_IDENTICAL_154`).
- **Born-clean**: the wholesale RFC1918 census (10/8 + 172.16/12 +
  192.168/16) over EVERY staged file reads 0 — the regex proven on
  synthetic literals first (the vacuous-census class guarded); no
  redaction pass owed, no address literal anywhere in the bank.

## NEXT

V2 closes the perturbation line per the plan's own branch: no
host-side buffer hunt (that is V1's follow-up), no new census block
(that is V3's), no engine change — the cross-pass perturbation is
irreducible kernel noise, the amplifier account (the bf16 lm_head
output-grid cast, bounded < 0.0653 logit, the head-f32 rung) complete.
The ledger's chain continues from the master plan's next rung.
