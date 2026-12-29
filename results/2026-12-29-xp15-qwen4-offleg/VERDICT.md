# XP-15 — the fused hyper-connection off leg: the qwen4 target posture measured at par (XP15_PARITY_OK cells=4)

**VERDICT: XP15_PARITY_OK cells=4.** The P7 step (1) off leg ran the
qwen4 target posture (`qwen4-35b-a3b-fp8_tp2_target`) on the stock
GA-era image (`vllm-xpu:v0.36.0-106a6bd8`, 2×B70, TP2, MTP k3) with the
bench face alone, and every rate cell landed inside the ±1% envelope of
the fork's own P0.3 rc1 bars: the tag's fused hyper-connection
operations measure at par. XP-15 retires in the ledger with this
measurement, no patch owed.

## The measured cells (2026-12-29, one launch, one fresh boot)

| cell | mean tok/s | rc1 bar | delta |
|------|-----------|---------|-------|
| solo | 138.723 | 138.628 | +0.069% |
| agg | 327.188 | 328.905 | −0.522% |
| prefill8k | 4905.760 | 4917.150 | −0.232% |
| prefill32k | 5323.560 | 5328.530 | −0.093% |

- Boot b = 430 s (`results/2026-12-29-xp15-qwen4-offleg/offleg/qwen4-35b-a3b-fp8_tp2_target/b/boot_seconds.txt`; context, never a gate; the
  rc1-era boot context was 379 s).
- The bench ran 8 green runs (2 per cell,
  `RATES_qwen4-35b-a3b-fp8_tp2_target-b_OK n_ok=8`), the runner closed
  `RUNNER_SUMMARY ok=13 fail=0` with the kernel-rings census dropped
  reason=clean (`offleg.log`).
- The bars are the fork's own P0.3 stock baseline
  (`results/2026-12-20-p0-stock-baseline`, image `v0.36.0rc1-0a987f57`),
  the banked leg3-vs-leg4 envelope ±1%. The predecessor banked no
  canonical bar (its P7.8 wall-clock battery never ran; the plan's
  bars-locating record), so NO canonical predecessor bar exists and the
  rc1 cells are the floor.

## The honest ledger: one green leg, one analyzer red, a law-13 root cause, a post-process re-analyze

1. **The leg ran green.** Launched detached 2026-12-29T00:25:10Z (pid
   798743, the nohup detach law; the launch log
   `xp15offleg.launch.log` carries no bytes by design — the detach's
   own silence), the driver ran one leg, one fresh boot, the bench
   face: `OFFLEG leg offleg rc=0 end=00:38:26Z`. The runner's gates
   all green (quiesce, boot, rates, kernel events, close). The four
   rate cells were measured and written to
   `results/2026-12-29-xp15-qwen4-offleg/offleg/qwen4-35b-a3b-fp8_tp2_target/b/bench/means.txt` (270
   bytes, all four `RATE_` lines, mtime 00:37) — the runner's own log
   printed the four `RATE_` lines at its bench-close read.
2. **The analyzer reded NO-DATA over good bytes.** The post-leg
   analyze printed `XP15_NO-DATA means_absent
   path=/work/qwen4-35b-a3b-fp8_tp2_target/b/bench/means.txt` and the
   driver's law-13 routing fired (`OFFLEG INSTRUMENT_OR_NO_DATA`, a
   record, never a blind re-run). The driver's summary
   `report_failures=2` is both increments byte-named from the driver's
   own bytes: `analyze || fails+1` (the NO-DATA exit 1) plus the
   `INSTRUMENT_OR_NO_DATA` grep guard (one more).
3. **The root cause, proven from both ends before any fix (law 13).**
   The driver's `analyze()` mounts the legs root
   (`-v "$LEGS:/work:ro"`) and passed `/work` as the analyzer's
   legroot, while the driver's own `leg()` writes the leg tree at
   `$LEGS/$name` with `name=offleg` — so the analyzer composed
   `/work/<posture>/b/bench/means.txt`, a path that never existed. The
   rig proof (read-only): means.txt PRESENT at
   `offleg/<posture>/b/bench` (270 bytes, all four cells); the
   analyzer's `$LEGS/<posture>` ABSENT; `xp15_analyze.log` EMPTY (the
   analyzer behaved exactly as authored — the defect was the driver's
   argv). The class: the missing-leg-dir component in the analyzer's
   legroot argv, the xp10 `/work/seat1` precedent exactly — a fresh
   derive-time instance, not a byte carried: the xp10 bank's committed
   driver (`results/2026-12-28-xp10-seat-census/probe-src/xp10_seat_ladder.sh`)
   passes THREE args (`/work seat5 seat1`, the leg named as its own
   component), and the XP-15 derive folded that call to TWO args while
   carrying the legroot `/work` forward unchanged into a 2-arg
   analyzer that composes `<root>/<posture>/b`.
4. **The fix at the derivation source, the re-analyze a pure
   post-process.** The one-needle count-asserted fix
   (`results/2026-12-29-xp15-qwen4-offleg/probe-src/xp15_driver_argfix.py`, delta = 7 bytes: the argv
   legroot `/work` → `/work/offleg`) was re-shipped md5-verified
   (driver `e21d3b8a` → `7dfec82b`, both ends; the analyzer unchanged
   `60028515`), and the re-analyze ran over the banked tree as a pure
   read-only post-process (no boot, the GPUs untouched) to
   `xp15_report_reanalyze.md`: `XP15_PARITY_OK cells=4`, the four
   `XP15_CELL` lines, `XP15_BOOT_CONTEXT boot_b_seconds=430`. The
   driver log keeps the full honest sequence (the red first, the
   root-cause record, the re-analyzed verdict). The provenance chain
   is re-proven live host-side: the derive over the xp10 bank's
   committed driver reproduces the v1 bytes `e21d3b8a` exactly, the
   argfix reproduces the fixed bytes `7dfec82b` exactly (cmp
   byte-exact) — v1 is byte-reconstructible from banked bytes, so the
   bank carries the fixed form and the two derives.

## Provenance

- The committed runner is UNCHANGED: `run_battery.sh` md5
  `e46caabb` live-verified on the rig at bank time. No engine byte
  changed in this leg (a measurement, law 13).
- The whole-runner pre-rig twin ran GREEN TWICE before any rig
  contact (`probe-src/xp15_precheck_battery_twin.log` and
  `probe-src/xp15_precheck_battery_twin2.log`, both
  `TWIN: 162 ok, 0 failed`, `TWIN_RC=0`, the whole outputs
  byte-identical).
- The D-35 launch plan is banked:
  `results/2026-12-29-xp15-qwen4-offleg/probe-src/xp15_offleg_plan.md`
  (the question, the measurement, the pre-declared criteria:
  PARITY / DRIFT / GAP / NO-DATA).
- The analyzer's bars are its own committed constants (the rc1
  cells, `BARS` in
  `results/2026-12-29-xp15-qwen4-offleg/probe-src/xp15_offleg_analyze.py`); the verdict
  forms were pre-declared in the plan before any rig time.
- The bank's bytes were fetched tar+md5 from the rig (70 files, all
  `md5sum -c` OK, `probe-src/rigfetch_md5.list`); the redaction then
  changed exactly one file (below).

## The bank

- `offleg/` — the leg tree (63 files: the posture dir with `b/`
  bench artifacts, means.txt, rates.txt, boot_seconds.txt, serve.log,
  the preflight census).
- `offleg.log`, `xp15offleg.driver.log`, `xp15offleg.launch.log` —
  the runner log, the driver log (the full honest sequence), the
  empty launch log.
- `xp15_report.md`, `xp15_report_reanalyze.md`,
  `xp15_analyze.log`, `xp15_analyze_reanalyze.log` — the NO-DATA
  report as it stood at leg close, the re-analyzed verdict, both
  analyze stderr logs (empty).
- `probe-src/` — the plan, the derive, the fixed driver, the argfix,
  the analyzer, the smoke pair, the twin logs (both runs), the
  redaction pass, the rig-side fetch md5 list. Banked byte-true: the
  as-shipped plan's predecessor-era leg-code census and the smoke
  derive's provenance comment are recorded in
  `tools/vllm-xpu/legacy_sweep.allow` (byte-frozen evidence, never
  edited to satisfy a gate), and the plan's donor-tree citation in
  `tools/vllm-xpu/check_citations.allow`.
- Redaction: born-redacted BEFORE the first commit; the wholesale
  three-class census over all 70 fetched files found exactly one
  file with address forms
  (`results/2026-12-29-xp15-qwen4-offleg/offleg/qwen4-35b-a3b-fp8_tp2_target/b/serve.log`:
  6 pool-form lines, 71 bridge-form lines, zero rig-form lines; every
  other file clean, all other sweep classes zero) —
  `results/REDACTION-2026-12-29-xp15-qwen4-offleg.md`.
- Gates at commit: check_citations, leak_sweep (one invocation, all
  three passes), legacy_sweep, patch_series verify, validate_docs —
  all green on the staged bytes.
