#!/bin/bash
# The XP-10 SEAT ladder (the seat census's discriminator leg; the launch
# plan .scratch/xp09_seat_plan.md, D-35 before any rig time). The host
# census measured the cross-pass logit perturbation GLOBAL from
# position 0 (the banked c/d fresh-cold pair: first_val_diff=0,
# val_neq=512, tok_neq=0 under f32) on a single-chunk 69-token cold
# prefill with identical request bytes -- two classes remain live, and
# this leg discriminates them by measurement, never a fix (law 13):
#   boot 1 (seat5)  A1 probe/salt-a1, A2 probe/salt-a2 (the banked c/d
#                   pair re-measured back-to-back), CHURN a different
#                   prompt's own 512-token thinking generation under
#                   its own salt (no logprobs: engine state, never
#                   evidence), A3 probe/salt-a3 AFTER the churn, W1 the
#                   a1 salt again (warm on A1's blocks; informs, never
#                   gates)
#   boot 2 (seat1)  A1' the probe under the a1 salt in a FRESH boot --
#                   THE CROSS-BOOT PAIR, the verdict axis
# Every probe is the banked ladder request byte-for-byte (temperature=0,
# logprobs=2, max_tokens=512, the thinking template kwargs) with only
# the cache_salt value differing. The post-leg analyzer (pure stdlib,
# in-image python, no device) prints the pair census (exact float
# equality over every position's top-2 pairs -- bit-identical compute
# reads equal), the warm record, the churn axis, and the pre-declared
# V1/V2/V3 verdict:
#   V1 STALE-BYTE    the cross-boot pair BIT-IDENTICAL while the
#                    in-boot colds differ: in-boot accumulated state is
#                    the carrier; a host-side buffer hunt follows, no
#                    fix without a proven single buffer
#   V2 RUN-TO-RUN    the cross-boot pair differs at the in-boot colds'
#                    own scale: the GEMM stack is not bit-reproducible,
#                    an irreducible kernel-noise class the census closes
#                    with; no engine change
#   V3 SALT-REOPEN   every pair bit-identical, the banked spread
#                    contradicted: a namespace-coupled path exists; a
#                    new census block opens
# The f32 head stays a measurement arm, never an adopted posture; no
# engine byte changes in this ladder regardless of outcome (law 13).
set -u
IMG=vllm-xpu:v0.36.0-106a6bd8
LEGS=/root/vllm-xpu-legs
RUNNER=/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh
SRC=/root/xp10probe
DRIVERLOG=$LEGS/xp10seat-ladder.driver.log
mkdir -p "$LEGS"

echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG (the stock image, no layer, no hook; the f32 head rides the posture args)" >>"$DRIVERLOG"
POSTURE=qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32

# No image layer: the stock image serves the leg (the knob is a
# stock CLI flag the posture row carries; the hook's absence removes
# one variable the probe/flash legs carried), and the analyzer rides
# the leg's own responses, mounted read-only beside the driver.

analyze() {
  # The post-leg analyzer over BOTH legs' own responses: the stock
  # image's python (pure stdlib; no device flags, no vllm import -- the
  # analyzer reads JSON alone). The cross-boot pair spans the two legs,
  # so the analyze runs ONCE after both, never per leg. Retryable the
  # same way: pure reads, a crash re-runs this, never a second boot.
  # --entrypoint python3 stays load-bearing (law 13, proven live
  # 2026-12-26): the image's ENTRYPOINT is vllm, so a bare argv never
  # reaches the script.
  local crc
  docker run --rm --entrypoint python3 \
    -v "$SRC/xp10_seat_analyze.py:/opt/xp10_seat_analyze.py:ro" \
    -v "$LEGS:/work:ro" "$IMG" \
    /opt/xp10_seat_analyze.py /work seat5 seat1 \
    >"$LEGS/seat_report.md" 2>"$LEGS/seat_analyze.log"
  crc=$?
  if [ ! -s "$LEGS/seat_report.md" ]; then
    echo "SEAT analyze XP10_SEAT_VERDICT: NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"
    return 1
  fi
  grep -E '^XP10_SEAT_' "$LEGS/seat_report.md" \
    | sed "s/^/SEAT /" >>"$DRIVERLOG"
  return $crc
}

leg() {
  local name=$1 arms=$2 rc
  # The measurement leg (D-35): one fresh boot per call, the same banked
  # measurement posture both times -- boot 1 sends the five arms under
  # their own salts, boot 2 the a1 arm alone (the cross-boot cold
  # pair); the runner's own quiesce gate covers the fresh-boot posture.
  # The engine serves every arm exactly as it serves the battery (no
  # hook, no extra env, the caps stay untouched rig-side).
  # The arms knob passes through the ENVIRONMENT, never a command
  # prefix: a word whose leading token comes from an expansion is never
  # re-classified as an assignment after that expansion -- it becomes
  # the COMMAND word and the intended command becomes its argument
  # (proven live on the rig, launch 1: "line 87:
  # VLLM_TEST_XPU_SEAT_ARMS=a1: command not found", rc=127, the boot-2
  # leg never started -- the same parse-time family as the prefix-array
  # trap), so the knob is assigned standalone + exported before the
  # call, and unset for the default five-arm leg.
  if [ -n "$arms" ]; then
    export VLLM_TEST_XPU_SEAT_ARMS=$arms
  else
    unset VLLM_TEST_XPU_SEAT_ARMS
  fi
  VLLM_TEST_XPU_IMAGE=$IMG \
  VLLM_TEST_XPU_OUT=$LEGS/$name \
  VLLM_TEST_XPU_POSTURES=$POSTURE \
  VLLM_TEST_XPU_FACES=seat \
  bash "$RUNNER" >"$LEGS/$name.log" 2>&1
  rc=$?
  echo "LADDER leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  # The runner's face gates are DATA, never an operational refusal: a
  # red seat arm (the request class) reds the runner's exit but the
  # leg's own responses still bank -- the analyzer runs whenever they
  # exist. Only the refusal class (rc=3, the preflight refuse) leaves
  # nothing to analyze; a boot death is the wedge-watch's class, never
  # this gate's. Root-caused live 2026-12-26: the old rc!=0 gate would
  # have skipped the compare over good bytes.
  if [ "$rc" -eq 3 ]; then
    echo "SEAT $name NO-COMPARE (runner rc=3 refusal; the bytes bank either way)" >>"$DRIVERLOG"
  fi
  return "$rc"
}

fails=0
leg seat5 "" || fails=$((fails + 1))
leg seat1 a1 || fails=$((fails + 1))
# the verdict: the analyzer runs whenever the legs' bytes exist -- the
# leg's success is a NAMED VERDICT (V1/V2/V3), never necessarily green;
# the INSTRUMENT-FAIL / NO-DATA classes are law-13 records, never a
# blind re-run
analyze || fails=$((fails + 1))
if [ -s "$LEGS/seat_report.md" ] && grep -q 'NO-DATA\|INSTRUMENT-FAIL' "$LEGS/seat_report.md"; then
  echo "SEAT INSTRUMENT_OR_NO_DATA (law 13 before any re-run)" >>"$DRIVERLOG"
  fails=$((fails + 1))
fi
echo "LADDER summary legs=2 report_failures=$fails" >>"$DRIVERLOG"
echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
exit "$fails"
