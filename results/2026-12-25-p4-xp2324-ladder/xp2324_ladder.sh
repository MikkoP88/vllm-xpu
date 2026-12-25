#!/bin/bash
# The image-A knob ladder (XP-23/XP-24 measured; D-35 launch plans, D-36
# batched per image, D-38 gate-driven): four measurement legs on the
# target posture, one engine at a time (the GPU serial law), each a fresh
# boot (a measurement leg never reuses a live engine). The runner is the
# committed, twin-proven bytes of the clone on this host, md5-verified
# against the checkout before launch.
#   xp2324-off    knobs off, the full battery -- image A's baseline
#   xp23-on       VLLM_XPU_WARMUP_FULLSIZE=1: the boot-warmup question
#   xp24-on       VLLM_XPU_MTP_SHARED_EMBED=1: the draft-weights question
#   xp2324-allon  both knobs: the composed posture
# A red leg records its rc and the ladder continues: every leg boots
# fresh and its bytes are evidence either way.
set -u
IMG=vllm-xpu:v0.36.0-dac160f5
POSTURE=qwen3.8-27b-fp8_tp2_target
LEGS=/root/vllm-xpu-legs
RUNNER=/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh
DRIVERLOG=$LEGS/xp2324-ladder.driver.log

echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG posture=$POSTURE" >>"$DRIVERLOG"

leg() {
  local name=$1 faces=$2 env=$3 rc=0
  VLLM_TEST_XPU_IMAGE=$IMG \
  VLLM_TEST_XPU_OUT=$LEGS/$name \
  VLLM_TEST_XPU_POSTURES=$POSTURE \
  VLLM_TEST_XPU_FACES=$faces \
  VLLM_TEST_XPU_ENGINE_ENV="$env" \
  bash "$RUNNER" >"$LEGS/$name.log" 2>&1
  rc=$?
  echo "LADDER leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
}

leg xp2324-off   battery,nontext,census,guided,bench ''
leg xp23-on      bench                           'VLLM_XPU_WARMUP_FULLSIZE=1'
leg xp24-on      battery,census                  'VLLM_XPU_MTP_SHARED_EMBED=1'
leg xp2324-allon battery,census,bench            'VLLM_XPU_WARMUP_FULLSIZE=1 VLLM_XPU_MTP_SHARED_EMBED=1'

echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
