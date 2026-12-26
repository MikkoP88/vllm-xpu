#!/bin/bash
# The image-B leg day (XP-20 measured + the MX-online postures seated;
# D-35 launch plans, D-36 batched per image, D-38 gate-driven): three
# measurement legs, one engine at a time (the GPU serial law), each a
# fresh boot (a measurement leg never reuses a live engine). The
# runner is the committed, twin-proven bytes of commit B (md5
# 38bb7f5b9a323195ee7c2c00e147dd49), md5-verified against the
# checkout before launch.
#   ib-xp20-on     the target posture + VLLM_XPU_FP8_CONT_PREFILL=1:
#                  the XP-20 question -- greedy output byte-identical
#                  to the banked off generations (the image-A off
#                  leg's banked bytes), and the prefill rate at 8K
#                  and 32K vs the banked off lanes; the minimum
#                  measurement is the battery's greedy generations +
#                  the bench face's four rate cells; faces
#                  battery,census,bench; ~15 min.
#   ib-mx8-online  the mxfp8 ONLINE-quantization posture, its first
#                  boot anywhere in this fork: the lane-seat question
#                  -- the posture boots and serves the full face set
#                  green (the known stock compact-grammar cell
#                  excepted) with its rate lanes recorded; faces
#                  battery,nontext,census,guided,bench; ~21 min.
#   ib-mx4-online  the mxfp4 ONLINE-quantization posture, the same
#                  lane-seat question and faces; ~21 min.
# Success: the on leg's greedy generations identical to the banked
# off bytes and its prefill lanes no worse than the banked off
# numbers; each MX leg green on boot + battery (the standing
# compact-grammar cell excepted) with its rate lanes recorded. Red =
# any other face red or a boot refusal; the bytes bank either way.
# A red leg records its rc and the ladder continues.
set -u
IMG=vllm-xpu:v0.36.0-36b67202
LEGS=/root/vllm-xpu-legs
RUNNER=/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh
DRIVERLOG=$LEGS/ib-ladder.driver.log

echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG" >>"$DRIVERLOG"

leg() {
  local name=$1 posture=$2 faces=$3 env=$4 rc=0
  VLLM_TEST_XPU_IMAGE=$IMG \
  VLLM_TEST_XPU_OUT=$LEGS/$name \
  VLLM_TEST_XPU_POSTURES=$posture \
  VLLM_TEST_XPU_FACES=$faces \
  VLLM_TEST_XPU_ENGINE_ENV="$env" \
  bash "$RUNNER" >"$LEGS/$name.log" 2>&1
  rc=$?
  echo "LADDER leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
}

leg ib-xp20-on    qwen3.8-27b-fp8_tp2_target   battery,census,bench              'VLLM_XPU_FP8_CONT_PREFILL=1'
leg ib-mx8-online qwen3.8-27b_tp2_mxfp8_online battery,nontext,census,guided,bench ''
leg ib-mx4-online qwen3.8-27b_tp2_mxfp4_online battery,nontext,census,guided,bench ''

echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
