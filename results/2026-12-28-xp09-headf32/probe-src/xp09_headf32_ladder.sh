#!/bin/bash
# The XP-09 HEAD-F32 ladder (the seat census's first leg; the launch
# plan .scratch/xp09_headf32_plan.md, D-35 before any rig time). The
# D-36 host-side census proved the banked margin instrument read
# POST-CAST margins: every top-2 gap an exact multiple of 0.125, the
# bf16 step at logit magnitude [16,32) -- the grid enters at the
# lm_head GEMM's bf16 output alone (the head is unquantized, head_dtype
# defaults to the model dtype, model.py:2845), and upstream ships the
# redress as a pure config knob (PR 107a03ba63,
# --hf-overrides '{"head_dtype": "float32"}', XPU in the f32 path's own
# condition). This ladder re-runs the six-pass repro form on the two
# headf32 posture rows -- the ONLY change is the serve args; no image
# layer, no hook, no caps: the runner's repro face rides boot a behind
# the stock battery, six passes of the 9-face battery in the one boot
#   A battery (unsalted, boot-fresh cold), B battery_repeat (the
#   stock salt, cold), c/d repro_c/repro_d (two fresh cold salts),
#   e repro_e (unsalted again -- warm, rides A's blocks), f repro_f
#   (the stock salt again -- warm, rides B's namespace)
# with the thinking face's ladder requests carrying logprobs: true,
# top_logprobs: 2 (the margin instrument, unchanged; the stock
# battery's requests unchanged). The post-leg analyzer (pure stdlib,
# in-image python, no device) prints the 15-pair matrix, the unique
# counts, the split offsets, the top-2 margins at every split, the
# GRID census (the override-proved gate: the f32 arms' gaps must sit
# OFF the 0.125 grid or the leg names the (D) instrument-fail class),
# the head-region continuous margins, the pre-declared (A1/A2/B/C/D)
# call, and the m4 control. No fix ships in this ladder regardless of
# outcome (law 13: the leg measures; the f32 head is a measurement
# arm, never an adopted posture).
set -u
IMG=vllm-xpu:v0.36.0-106a6bd8
LEGS=/root/vllm-xpu-legs
RUNNER=/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh
SRC=/root/xp09probe
DRIVERLOG=$LEGS/xp09headf32-ladder.driver.log
mkdir -p "$LEGS"

echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG (the stock image, no layer, no hook; the f32 head rides the posture args)" >>"$DRIVERLOG"

# No image layer: the stock image serves the leg (the knob is a
# stock CLI flag the posture row carries; the hook's absence removes
# one variable the probe/flash legs carried), and the analyzer rides
# the leg's own responses, mounted read-only beside the driver.

analyze() {
  # The post-leg analyzer over the leg's own responses: the stock
  # image's python (pure stdlib; no device flags, no vllm import --
  # the analyzer reads JSON alone). Retryable the same way: pure
  # reads, a crash re-runs this, never a second boot.
  # --entrypoint python3 stays load-bearing (law 13, proven live
  # 2026-12-26): the image's ENTRYPOINT is vllm, so a bare argv never
  # reaches the script.
  local name=$1 crc
  docker run --rm --entrypoint python3 \
    -v "$SRC/xp09_headf32_analyze.py:/opt/xp09_headf32_analyze.py:ro" \
    -v "$LEGS/$name:/work:ro" "$IMG" \
    /opt/xp09_headf32_analyze.py /work "$name" \
    >"$LEGS/$name/repro_report.md" 2>"$LEGS/$name/repro_analyze.log"
  crc=$?
  if [ ! -s "$LEGS/$name/repro_report.md" ]; then
    echo "REPRO $name XP09_HF32_VERDICT: NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"
    return 1
  fi
  grep -E '^XP09_HF32_' "$LEGS/$name/repro_report.md" \
    | sed "s/^/REPRO $name /" >>"$DRIVERLOG"
  return $crc
}

leg() {
  local name=$1 posture=$2 rc crc=1
  # The measurement leg (D-35): one fresh boot per posture, the stock
  # battery its own control, the repro face's four passes behind it in
  # the same boot -- the in-boot repeat is the currency, never a
  # second leg; the engine serves every pass exactly as it serves the
  # battery (no hook, no extra env, the caps stay untouched rig-side).
  VLLM_TEST_XPU_IMAGE=$IMG \
  VLLM_TEST_XPU_OUT=$LEGS/$name \
  VLLM_TEST_XPU_POSTURES=$posture \
  VLLM_TEST_XPU_FACES=battery,repro \
  bash "$RUNNER" >"$LEGS/$name.log" 2>&1
  rc=$?
  echo "LADDER leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  # The runner's face gates are DATA, never an operational refusal: a
  # red battery face (the quality class this lane hunts -- the m8
  # repeat-divergence reds it in every leg banked) reds the runner's
  # exit (FAIL>0 -> rc=1, run_battery.sh:1559) but the leg's own
  # responses still bank -- the analyzer runs whenever they exist.
  # Only the refusal class (rc=3, the preflight refuse) leaves
  # nothing to analyze; a boot death is the wedge-watch's class,
  # never this gate's. Root-caused live 2026-12-26: the m8flash leg's
  # battery repeat-divergence reds the runner and the old rc!=0 gate
  # would have skipped the compare over good caps.
  if [ "$rc" -eq 3 ]; then
    echo "REPRO $name NO-COMPARE (runner rc=3 refusal; the bytes bank either way)" >>"$DRIVERLOG"
    return "$rc"
  fi
  analyze "$name"
  crc=$?
  echo "LADDER leg $name analyze_rc=$crc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  # The leg's success is a NAMED VERDICT, never necessarily green: a
  # NEW-CLASS red is the deliverable; NO-DATA / INSTRUMENT-FAIL means
  # the instrument failed -- a law-13 root-cause record, never a blind
  # re-run.
  if [ -s "$LEGS/$name/repro_report.md" ] \
     && ! grep -q 'NO-DATA' "$LEGS/$name/repro_report.md"; then
    # The (D) class is a NAMED failure, never a green leg: the grid
    # census found the f32 arm still on the 0.125 grid (the override did
    # not land) -- law 13 before any re-run.
    if grep -q 'INSTRUMENT-FAIL' "$LEGS/$name/repro_report.md"; then
      echo "REPRO $name INSTRUMENT_FAIL (the named (D) class; law 13 before any re-run)" >>"$DRIVERLOG"
      return 1
    fi
    return 0
  fi
  return 1
}

fails=0
leg m8hf32 qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32 || fails=$((fails + 1))
leg m4hf32 qwen3.8-27b-fp8_tp2_target_mxfp4kv_headf32 || fails=$((fails + 1))
echo "LADDER summary legs=2 report_failures=$fails" >>"$DRIVERLOG"
echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
exit "$fails"
