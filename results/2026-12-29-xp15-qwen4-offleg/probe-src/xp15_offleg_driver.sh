#!/bin/bash
# The XP-15 off-leg driver (the fused hyper-connection candidate's
# measurement leg; the launch plan .scratch/xp15_offleg_plan.md, D-35
# before any rig time). The P7 step (1) off leg on the stock image: the
# qwen4 target posture's rate cells measured against the fork's own
# rc1-era bars (the predecessor banked no canonical bar -- its P7.8
# wall-clock battery never ran; the plan's bars-locating record), a
# measurement leg, never a fix (law 13). One fresh boot, the bench face
# alone (the runner's own face law: a question about rates takes boot
# b), the committed runner e46caabb unchanged. The post-leg analyzer
# (pure stdlib, in-image python, no device) reads the leg's own
# means.txt + boot seconds and prints the pre-declared verdict:
#   XP15_PARITY_OK   every rate cell within +/-1% of its rc1 bar: the
#                    tag's fused hyper-connection operations measured
#                    at par; XP-15 retires in the ledger with this
#                    measurement, no patch owed
#   XP15_DRIFT       a cell beyond +/-1% but within +/-5%: a banked
#                    finding; the candidate still retires at par
#   XP15_GAP         a cell beyond +/-5%: root-cause FIRST from bytes
#                    (law 13) -- the rebase, the boot class, or the
#                    hc-ops path; only a PROVEN hc-ops cause opens the
#                    on-leg rung
#   The boot-b seconds are context, never a gate; the NO-DATA and
#   INSTRUMENT-FAIL classes are law-13 records, never a blind re-run.
# No engine byte changes in this leg regardless of outcome (law 13).
set -u
IMG=vllm-xpu:v0.36.0-106a6bd8
LEGS=/root/vllm-xpu-legs
RUNNER=/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh
SRC=/root/xp15probe
DRIVERLOG=$LEGS/xp15offleg.driver.log
mkdir -p "$LEGS"

echo "OFFLEG start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG (the stock GA-era image; the qwen4 target posture, the bench face alone)" >>"$DRIVERLOG"
POSTURE=qwen4-35b-a3b-fp8_tp2_target

# No image layer: the stock image serves the leg (the posture is the
# runner's own table row, the knobs the environment alone), and the
# analyzer rides the leg's own measured cells, mounted read-only.

analyze() {
  # The post-leg analyzer over the leg's own measured cells: the
  # stock image's python (pure stdlib; no device flags, no vllm
  # import -- the analyzer reads the means and the boot seconds
  # alone). One leg, one analyze after it. Retryable the same way:
  # pure reads, a crash re-runs this, never a second boot.
  # --entrypoint python3 stays load-bearing (law 13, proven live
  # 2026-12-26): the image's ENTRYPOINT is vllm, so a bare argv never
  # reaches the script.
  local crc
  docker run --rm --entrypoint python3 \
    -v "$SRC/xp15_offleg_analyze.py:/opt/xp15_offleg_analyze.py:ro" \
    -v "$LEGS:/work:ro" "$IMG" \
    /opt/xp15_offleg_analyze.py /work/offleg "$POSTURE" \
    >"$LEGS/xp15_report.md" 2>"$LEGS/xp15_analyze.log"
  crc=$?
  if [ ! -s "$LEGS/xp15_report.md" ]; then
    echo "OFFLEG analyze XP15_NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"
    return 1
  fi
  grep -E '^XP15_' "$LEGS/xp15_report.md" \
    | sed "s/^/OFFLEG /" >>"$DRIVERLOG"
  return $crc
}

leg() {
  local name=$1 rc
  # The measurement leg (D-35): one fresh boot, the banked target
  # posture, the bench face alone -- the runner's own face law (a
  # question about rates takes boot b), the runner's own quiesce
  # gate covering the fresh-boot posture. The engine serves the
  # rate lanes exactly as the P0.3 legs' boot b served them (no
  # hook, no extra env, the caps stay untouched rig-side).
  # The knobs pass through the ENVIRONMENT as standalone literal
  # assignments before the call, never a command prefix whose word
  # comes from an expansion: such a word is never re-classified as
  # an assignment after that expansion -- it becomes the COMMAND
  # word and the intended command becomes its argument (proven live
  # on the rig 2026-12-28, launch 1: rc=127, the boot-2 leg never
  # started -- the same parse-time family as the prefix-array
  # trap).
  VLLM_TEST_XPU_IMAGE=$IMG \
  VLLM_TEST_XPU_OUT=$LEGS/$name \
  VLLM_TEST_XPU_POSTURES=$POSTURE \
  VLLM_TEST_XPU_FACES=bench \
  bash "$RUNNER" >"$LEGS/$name.log" 2>&1
  rc=$?
  echo "OFFLEG leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  # The runner's face gates are DATA, never an operational refusal: a
  # red bench run (the request class) reds the runner's exit but the
  # leg's own cells still bank -- the analyzer runs whenever they
  # exist. Only the refusal class (rc=3, the preflight refuse) leaves
  # nothing to analyze; a boot death is the wedge-watch's class, never
  # this gate's. Root-caused live 2026-12-26: the old rc!=0 gate would
  # have skipped the compare over good bytes.
  if [ "$rc" -eq 3 ]; then
    echo "OFFLEG $name NO-COMPARE (runner rc=3 refusal; the bytes bank either way)" >>"$DRIVERLOG"
  fi
  return "$rc"
}

fails=0
leg offleg || fails=$((fails + 1))
# the verdict: the analyzer runs whenever the leg's bytes exist -- the
# leg's success is a NAMED VERDICT (PARITY/DRIFT/GAP), never
# necessarily green; the INSTRUMENT-FAIL / NO-DATA classes are law-13
# records, never a blind re-run
analyze || fails=$((fails + 1))
if [ -s "$LEGS/xp15_report.md" ] && grep -q 'NO-DATA\|INSTRUMENT-FAIL' "$LEGS/xp15_report.md"; then
  echo "OFFLEG INSTRUMENT_OR_NO_DATA (law 13 before any re-run)" >>"$DRIVERLOG"
  fails=$((fails + 1))
fi
echo "OFFLEG summary legs=1 report_failures=$fails" >>"$DRIVERLOG"
echo "OFFLEG end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
exit "$fails"
