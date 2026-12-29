# XP-18 — the draft-head-quantization rung: the knob took effect, the greedy stream stayed byte-identical, two cells measured faster (XP18_GREEN_DRIFT)

**VERDICT: XP18_GREEN_DRIFT cells=agg:+3.300%,solo:+7.357%** (the
corrected re-analysis, `xp18_report_corrected.md`). Upstream's
`draft_lm_head_quantization: "fp8"` knob, appended as the ONE variable
to the qwen4 target posture's speculative config, booted green on the
stock GA-era image (`vllm-xpu:v0.36.0-106a6bd8`, 2×B70, TP2, MTP k3),
provably took effect at the load path (the quantized lm_head copy's
own census line in both TP workers), left the greedy outputs
byte-identical to the same-image stock bar (8/8 stems,
`SHA256CONTENT`), and measured FASTER beyond the ±1% envelope on the
two decode cells while the two prefill cells held at par. Per the
plan's pre-declared DRIFT form — "faster is a finding too" — the rung
retires with this measurement, a banked finding joining the watch
list; no patch is owed.

The rig-delivered report (`xp18_report.md`) printed
`XP18_NO-OP quantized_head_census=0`. That verdict was REFUTED by the
leg's own bytes before any splice: both defects are proven below
(law 13), fixed at the derivation source, and the re-analysis ran as a
pure read-only post-process over the banked tree — the XP-15
precedent exactly.

## The question and the one variable

The plan
(`results/2026-12-29-xp18-qwen4-dhq/probe-src/xp18_plan.md`) asked:
does the knob boot green on the GA-era stock image, keep the greedy
stream byte-identical (the P7-absolute gate), and what does it do to
the four rate cells against the XP-15 bank's own measured floor
(same image, one leg prior)? The candidate row `qwen4-35b-a3b-fp8_tp2_target_dhq`
(`tools/vllm-xpu/run_battery.sh:595-606`) is the committed stock row
carried with exactly one delta — `"draft_lm_head_quantization":"fp8"`
inside the speculative config; the twin's `POS_DHQ` arm pins both
sides. The law-14 read is banked in the plan: the knob's wiring is
end-to-end at the tag (`MTPSpeculatorConfig` inherits eagle's
`supported_options`; the loader passes it into
`share_target_lm_head`, which builds `quantized_lm_head_copy`
(`vllm/model_executor/layers/quantization/online/lm_head.py:320-341`)
and installs it with the MTP per-layer fixup) — a measurement
question, unless the leg's own bytes proved otherwise.

## The two legs, both green (one launch, two fresh boots each)

Launched detached 2026-12-29T02:46:38Z (pid 854678, the nohup detach
law; `xp18dhq.launch.log` carries no bytes by design). The driver
(`xp18dhq.driver.log`) ran leg A then leg B:

- **Leg A (the bar leg)** — the stock posture byte-for-byte,
  `FACES=battery`: banks the same-image greedy bar. Closed rc=0 at
  02:55:58Z, `RUNNER_SUMMARY ok=13 fail=0` (`barleg.log`), the
  in-boot greedy repeat `greedy_same=9/9`, 17 battery outputs, quiesce
  close clean, device free.
- **Leg B (the measurement leg)** — the dhq posture,
  `FACES=battery,bench`: the a-engine battery (its own
  `greedy_same=9/9`, 17 outputs) then the b-engine bench
  (`RATES_..._dhq-b_OK n_ok=8`, the four `RATE_` lines). Closed rc=0
  at 03:15:55Z, `RUNNER_SUMMARY ok=17 fail=0` (`dhqleg.log`), quiesce
  close clean, device free. No refusal line anywhere: the
  `XP18_REFUSED` branch is excluded by the boots themselves.

The driver's summary: `XP18 summary legs=2 report_failures=0` — both
legs green; the report's own defect is the record below.

## The measured cells (the corrected re-analysis)

| cell | dhq mean tok/s | XP-15 bar | delta |
|------|---------------|-----------|-------|
| solo | 148.929 | 138.723 | +7.357% |
| agg | 337.984 | 327.188 | +3.300% |
| prefill8k | 4908.600 | 4905.760 | +0.058% |
| prefill32k | 5310.960 | 5323.560 | −0.237% |

The bars are the XP-15 bank's own measured cells
(`results/2026-12-29-xp15-qwen4-offleg`), the same image one leg
prior — never the rc1 cross-image cells. Boot context: the b-engine
booted in 374 s against the off leg's 430 s (context, never a gate).

## The honest ledger: two legs green, one refuted verdict, two law-13 root causes

1. **The rig-delivered report red NO-OP over good bytes.**
   `XP18_NO-OP quantized_head_census=0` — yet the fetched serve log
   carries the census line in BOTH TP workers:
   `(Worker_TP1 pid=889) INFO 12-29 03:07:09 [lm_head.py:336]
   Quantized a fp8 copy of the lm_head (124160 x 2048 per rank).` and
   the TP0 twin 1 s later
   (`results/2026-12-29-xp18-qwen4-dhq/dhqleg/qwen4-35b-a3b-fp8_tp2_target_dhq/b/serve.log:116,124`).
   The mechanism the report denied is the leg's own first-class
   evidence.
2. **Root cause 1 — the analyzer's serve-path fold (the XP-15 legroot
   class, a fresh derive-time instance).** The analyzer's two new
   blocks composed `<legroot>/<posture>/a/serve.log`
   (`results/2026-12-29-xp18-qwen4-dhq/probe-src/xp18_dhq_analyze.py`
   at the rig, lines 161 and 172)
   while the runner banks the captured serve log at `b/serve.log` —
   its own close capture, written only under the bench face
   (`tools/vllm-xpu/run_battery.sh:1667`, `bdir=$dir/b` at `:1581`).
   The `grep_file` helper returns `[]` on an absent path, so both the
   census read and both legs' SpecDecoding reads printed vacuous
   zeros (`quantized_head_census=0`, `SPECDEC ... lines=0` for BOTH
   legs). The bar leg's honest form is a different record (root cause
   in section 5): it has NO serve log at all — battery-only legs bank
   none — so its `lines=0` was doubly wrong (a vacuous absent-file
   read where the honest form is `serve_log_absent`).
3. **Root cause 2 — the retained abs() envelope composing GAP on a
   FASTER cell.** The corrected re-analysis first composed
   `XP18_GREEN_GAP cells=solo:+7.357%` — refuted against the plan's
   pre-declared criteria: GAP is "a cell beyond **-5%**" (the
   regression tail), while DRIFT carries "beyond ±1% (faster is a
   finding too)". The XP-15 skeleton's envelope — retained by the
   derive — keys on `abs(pct)`, putting a +7.4% faster cell into GAP.
   The smoke's boundary arms covered -5%/-5.1% but never the positive
   tail: the missing-boundary-arm class, the same shape as the
   analyzer-parse catches this smoke did prove.
4. **The fixes at the derivation source, never the emitted file.**
   `results/2026-12-29-xp18-qwen4-dhq/probe-src/xp18_analyze_derive.py`
   now: (a) reads both serve logs
   from `b/serve.log` with the honest absent-file forms
   (`quantized_head_census=na serve_log_absent`, `XP18_SPECDEC <leg>
   serve_log_absent`) — an uncaptured log can never again claim the
   knob a no-op, and an absent bar log can never print a vacuous
   zero; (b) picks the busiest SpecDecoding window (max `Accepted:`
   tokens, last on tie) instead of the last line — the dhq log's last
   window is an idle tail (`mean 1.00`, `0.0%`), the predecessor
   era's window-artifact class; (c) keys the envelope on the plan's
   sign law (`pct >= -5.0` drift, the negative tail alone for GAP)
   with a new count-asserted rep over the retained skeleton block.
   The smoke
   (`results/2026-12-29-xp18-qwen4-dhq/probe-src/xp18_analyze_smoke.py`)
   grew to 22 checks: the
   `+5.1%` boundary arm (the class whose absence hid root cause 2),
   the serve-absent arm (the absent log never composes NO-OP), the
   real banked census form (`lm_head.py:336`, `124160 x 2048`), and
   the busiest-window pick with the idle tail excluded — GREEN TWICE,
   byte-identical (`probe-src/xp18_smoke_run1.log`,
   `xp18_smoke_run2.log`). The corrected analyzer is
   `results/2026-12-29-xp18-qwen4-dhq/probe-src/xp18_dhq_analyze.py`
   (md5 `7a10e1f34d6ebbda650b3120402597c4`, 12205 bytes); the driver is unchanged (its argv was correct — the
   XP-15 argfix's own form).
5. **The re-analysis: a pure read-only post-process.** The corrected
   analyzer ran over the banked leg trees with no rig contact, no
   boot, the GPUs untouched:
   `XP18_GREEDY stems=8 same=8 diverged=0`;
   `XP18_MECHANISM quantized_head_census=1 lines=2`;
   `XP18_SPECDEC dhq lines=15 mean_acc=2.28 avg_acc=42.5%`;
   the four cells above; and the verdict
   `XP18_GREEN_DRIFT cells=agg:+3.300%,solo:+7.357%`
   (`xp18_report_corrected.md`). The rig-delivered report is banked
   unchanged as the honest record of the instrument's own state.

## The mechanism read and the acceptance family (data, never a gate)

- **The knob took effect**: both workers built the fp8 head copy at
  the b-boot (03:07:09/10, `serve.log:116,124`). The a-engine's boot
  carried the same argv
  (`results/2026-12-29-xp18-qwen4-dhq/dhqleg/qwen4-35b-a3b-fp8_tp2_target_dhq/a/docker_run.txt`
  holds the knob) but its
  log was never captured — the runner banks `b/serve.log` only under
  the bench face; a battery-only leg banks none (a runner design
  fact, `run_battery.sh:1657-1671`, not a defect of this leg).
- **The greedy stream is byte-identical**: 8/8 stems' answer-content
  hashes match the same-image stock bar exactly — the target verifies
  with its own head, so the emission stream is unchanged by the
  drafter's quantized copy, as the knob's docstring predicts.
- **The acceptance family stayed in band**: the dhq bench's busiest
  window `Accepted=454 mean=2.28 avg=42.5%` (of 15 family lines);
  the same-image stock reference (the XP-15 bank's serve log, same
  busiest-window rule) `Accepted=809 mean=2.88 avg=62.7%` (of 14
  lines). The windows are one-leg single-boot samples of different
  bench phases — the honest read is that acceptance did not
  collapse, and the decode cells' gain is not an acceptance artifact
  the greedy compare did not already gate.
- **Leg A's own serve log never existed** (the plan's measurement
  section assumed both legs' logs): the plan erratum is banked with
  this record — the stock-side acceptance reference is the XP-15
  bank's serve log, which is same-image and one variable prior.

## The bank, the redaction, the gates

The legs' trees are banked as fetched (`barleg/`, `dhqleg/`, 269
files, the fetch tarball md5 `0a198b413f12720b4f0463f6ffa06557`, the
per-file as-fetched digests in `fetch-manifest-md5.txt`). The
`dhqleg` bench serve log was born-redacted before the first commit:
85 address forms in four classes (7 rig-form → `<rig-addr>`
length-neutral, 1 `mq_connect_ip` bridge → `<docker-ip>`, 71
access-log client bridge forms → `<docker-gw>`, 6 pool client forms
→ `10.100.8.<client>`), byte delta +114, all 201 native CR bytes
preserved, the wholesale RFC1918 re-census over the whole bank is
zero-hit, and the raw pre-redaction digest is retained in
`raw-serve-log-md5.txt` — the note is
`results/REDACTION-2026-12-29-xp18-qwen4-dhq.md`. The probe bank
(`probe-src/`) carries the plan, the driver, the corrected analyzer,
all three derives, both smokes, and the twin's GREEN TWICE precheck
logs (`xp18_twin_run1.log`, `xp18_twin_run2.log`, whole outputs
byte-identical, 164 ok / 0 failed both runs).

XP-18 retires in the ledger with this measurement. The finding joins
the watch list: the fp8 draft head is a free decode-rate win on this
model+platform pair (+7.4% solo, +3.3% agg) with the greedy stream
provably unchanged; whether it generalizes beyond this pair is a
question for a later rung, not a patch.
