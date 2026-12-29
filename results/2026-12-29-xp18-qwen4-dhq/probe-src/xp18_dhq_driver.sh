# The XP-18 driver (the draft-head-quantization measurement rung; the
# launch plan .scratch/xp18_plan.md amended 2026-12-29, D-35 before any
# rig time). The one-variable question against the banked XP-15 off leg:
# upstream's draft_lm_head_quantization fp8 knob appended inside the
# qwen4 target row's speculative config (the runner's own posture
# table, byte-proven one-variable: the stock row and the dhq row
# differ by exactly that field). TWO legs on the stock image, each its
# own fresh boot through the runner's own preflight+quiesce (a
# measurement leg, never an engine reuse): leg A the stock posture
# with the battery face alone banks the same-image greedy content bar
# (the XP-15 off leg declared the bench face alone, so its bank
# carries no battery responses; the rc1-era battery banks are
# cross-image confounded); leg B the dhq posture with battery,bench
# measures -- greedy content compared stem-by-stem against leg A
# (SHA256CONTENT, the runner's own answer-content hash instrument:
# id/created/fingerprint never enter it) and the four rate cells
# against the XP-15 bank's own measured cells (the same-image floor,
# one leg prior). The post-leg analyzer (pure stdlib, in-image python,
# no device) reads BOTH legs' own outputs and prints the pre-declared
# verdict:
#   XP18_GREEN_AT_PAR  every cell within +/-1% of its XP-15 cell, the
#                      greedy content identical, the mechanism census
#                      line present (a quantized copy of the lm_head
#                      built at the drafter's load): the rung retires
#                      with this measurement, no patch owed
#   XP18_GREEN_DRIFT   a cell beyond +/-1% but within +/-5%: a banked
#                      finding on P10's watch list
#   XP18_GREEN_GAP     a cell beyond +/-5%: root-cause FIRST from
#                      bytes (law 13); the rung re-opens only on a
#                      PROVEN cause
#   XP18_NO-OP         the census line absent while the cells hold:
#                      the knob never took effect at the load path --
#                      a law-13 record (the rates measured the stock
#                      posture), never a blind re-run
#   XP18_REFUSED       the boot refused on the knob's own guards (the
#                      head_dtype form or the share form): a law-13
#                      record, the guard line byte-named
#   XP18_GREEDY-DIVERGED  any greedy stem's content hash differs
#                      between the legs: the rung retires RED (the
#                      P7-absolute gate) -- with the mechanism absent
#                      it is the cross-boot stability finding, with it
#                      present it is the knob's own output change
#   The boot-b seconds are context, never a gate; the NO-DATA and
#   INSTRUMENT-FAIL classes are law-13 records, never a blind re-run.
# No engine byte changes in this leg regardless of outcome (law 13).

set -u
IMG=vllm-xpu:v0.36.0-106a6bd8
LEGS=/root/vllm-xpu-legs
RUNNER=/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh
SRC=/root/xp18probe
DRIVERLOG=$LEGS/xp18dhq.driver.log
mkdir -p "$LEGS"

echo "XP18 start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG (the stock GA-era image; the qwen4 target + dhq postures, the two-leg form)" >>"$DRIVERLOG"
POSTURE_A=qwen4-35b-a3b-fp8_tp2_target
POSTURE_B=qwen4-35b-a3b-fp8_tp2_target_dhq

# No image layer: the stock image serves the leg (the posture is the
# runner's own table row, the knobs the environment alone), and the
# analyzer rides the leg's own measured cells, mounted read-only.

analyze() {
  # The post-leg analyzer over BOTH legs' own outputs: the
  # stock image's python (pure stdlib; no device flags, no vllm
  # import -- the analyzer reads the means, the content hashes,
  # the serve-log census lines and the boot seconds). One analyze
  # after both legs. Retryable the same way:
  # pure reads, a crash re-runs this, never a second boot.
  # --entrypoint python3 stays load-bearing (law 13, proven live
  # 2026-12-26): the image's ENTRYPOINT is vllm, so a bare argv never
  # reaches the script.
  local crc
  docker run --rm --entrypoint python3 \
    -v "$SRC/xp18_dhq_analyze.py:/opt/xp18_dhq_analyze.py:ro" \
    -v "$LEGS:/work:ro" "$IMG" \
    /opt/xp18_dhq_analyze.py /work/barleg "$POSTURE_A" /work/dhqleg "$POSTURE_B" \
    >"$LEGS/xp18_report.md" 2>"$LEGS/xp18_analyze.log"
  crc=$?
  if [ ! -s "$LEGS/xp18_report.md" ]; then
    echo "XP18 analyze XP18_NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"
    return 1
  fi
  grep -E '^XP18_' "$LEGS/xp18_report.md" \
    | sed "s/^/XP18 /" >>"$DRIVERLOG"
  return $crc
}

leg() {
  local name=$1 posture=$2 faces=$3 rc
  # The measurement leg (D-35): one fresh boot per invocation -- the
  # runner is self-contained (preflight, quiesce, boot, faces, close),
  # so the two legs take two fresh boots. Leg A the stock posture with
  # the battery face alone banks the same-image greedy content bar
  # (the battery face rides boot a); leg B the dhq posture with
  # battery,bench measures (the runner's own face law: rates take
  # boot b), the runner's own quiesce gate covering the fresh-boot
  # posture. The engine serves the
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
  VLLM_TEST_XPU_POSTURES=$posture \
  VLLM_TEST_XPU_FACES=$faces \
  bash "$RUNNER" >"$LEGS/$name.log" 2>&1
  rc=$?
  echo "XP18 leg $name posture=$posture faces=$faces rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  # The runner's face gates are DATA, never an operational refusal: a
  # red bench run (the request class) reds the runner's exit but the
  # leg's own cells still bank -- the analyzer runs whenever they
  # exist. Only the refusal class (rc=3, the preflight refuse) leaves
  # nothing to analyze; a boot death is the wedge-watch's class, never
  # this gate's. Root-caused live 2026-12-26: the old rc!=0 gate would
  # have skipped the compare over good bytes.
  if [ "$rc" -eq 3 ]; then
    echo "XP18 $name NO-COMPARE (runner rc=3 refusal; the bytes bank either way)" >>"$DRIVERLOG"
  fi
  return "$rc"
}

fails=0
leg barleg "$POSTURE_A" battery || fails=$((fails + 1))
leg dhqleg "$POSTURE_B" battery,bench || fails=$((fails + 1))
# the verdict: the analyzer runs whenever BOTH legs' bytes exist -- the
# legs' success is a NAMED VERDICT (AT_PAR/DRIFT/GAP/NO-OP/REFUSED/
# GREEDY-DIVERGED), never necessarily green; the INSTRUMENT-FAIL /
# NO-DATA classes are law-13 records, never a blind re-run
analyze || fails=$((fails + 1))
if [ -s "$LEGS/xp18_report.md" ] && grep -q 'NO-DATA\|INSTRUMENT-FAIL' "$LEGS/xp18_report.md"; then
  echo "XP18 INSTRUMENT_OR_NO_DATA (law 13 before any re-run)" >>"$DRIVERLOG"
  fails=$((fails + 1))
fi
echo "XP18 summary legs=2 report_failures=$fails" >>"$DRIVERLOG"
echo "XP18 end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
exit "$fails"
