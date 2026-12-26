#!/bin/bash
# The XP-09 FLASH-PATH CAPTURE ladder (the fix rung's second act; the
# launch plan .scratch/xp09_flash_capture_plan.md, D-35 before any rig
# time). The S2B root-cause bank (results/2026-12-26-xp09-s2b-
# rootcause/, commit 7c02cc6ebd) proved the verify path correct to its
# declared kernel class and moved the quality defect's seat to the
# real-bench continuation geometry the boot budget never sampled: the
# flash path (_continuation_prefill, mxfp_attn.py:653, q_len > 128).
# The probe-era prefill budget filled on the battery face's VERIFY
# calls (row-0 continuation shape, q_len = k+1 <= 8) before the bench
# face's multi-k chunks ever ran -- the reservation lesson. This
# ladder's only mechanism change is the shape gate:
#   XP09_PROBE_MIN_Q=128  a call must exceed it to spend budget, so
#   the verify rows (q <= 8), the per-row synth band (q <= 128), and
#   every first-chunk call (the _row0_cont gate) are structurally
#   excluded -- the 16-capture budget holds for the flash
#   continuations alone, whichever face fires them.
# The engine ships NO change (TEST code; the hook's gate is
# default-inert without the env). Faces battery,bench (the battery's
# real mid-size chunk continuations + the bench prefill8k/32k faces
# the probe ladder's own comment names the multi-chunk source; census
# carries no unique continuation shapes -- the D-35 minimum). The
# compare is the flash stage over the caps (the population law the
# plan derives: prefix dequant modeled through the engine's exact
# fp16-then-bf16 casts, fresh chunk RAW), rel_max <= 1e-2 the
# pre-declared band, the fp16-intermediate delta an informational
# census. Retryable on the persisted caps (never a second boot). No
# fix ships in this ladder regardless of outcome.
set -u
IMG=vllm-xpu:v0.36.0-106a6bd8
FLASH_IMG=vllm-xpu:v0.36.0-106a6bd8-xp09flash
LEGS=/root/vllm-xpu-legs
RUNNER=/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh
SRC=/root/xp09probe
HF_PROBE=/root/.cache/huggingface
DRIVERLOG=$LEGS/xp09flash-ladder.driver.log
mkdir -p "$LEGS"

echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$FLASH_IMG (base $IMG)" >>"$DRIVERLOG"

# One layer over the incumbent image with the gated hook + both
# compares on PYTHONPATH (test code; the incumbent image untouched;
# a NEW tag -- the banked probe image's bytes never drift). A build
# failure refuses the ladder BEFORE the device is touched.
if ! printf 'FROM %s\nCOPY sitecustomize.py xp09_probe_hook.py xp09_probe_compare.py xp09_flash_compare.py /opt/xp09probe/\nENV PYTHONPATH=/opt/xp09probe\n' "$IMG" \
    >"$SRC/Dockerfile" \
   || ! out=$(docker build -q -t "$FLASH_IMG" "$SRC" 2>&1); then
  echo "LADDER refuse flash_image_build_failed" >>"$DRIVERLOG"
  echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
  exit 3
fi
echo "LADDER flash image built $(printf '%s' "$out" | tail -1)" >>"$DRIVERLOG"

compare() {
  # The in-image flash stage over the caps. Retryable: the caps
  # persist on the mount; a compare crash re-runs this, never a
  # second boot. --entrypoint python3 + the device flags are
  # load-bearing (law 13, proven live 2026-12-26): the image's
  # ENTRYPOINT is vllm, so a bare argv never reaches the script, and
  # the reference passes need no Triton kernel -- but the flash
  # compare imports the probe compare, whose module body pulls the
  # mxfp_kv package, so the same device form rides along (the
  # runner's CONTAINER_FLAGS device form, run_battery.sh:322-329).
  local name=$1 crc
  docker run --rm --entrypoint python3 \
    --device /dev/dri --volume /dev/dri/by-path:/dev/dri/by-path \
    --shm-size=16g --privileged --ipc=host \
    -v "$HF_PROBE/xp09flash-$name:/caps:ro" \
    -v "$LEGS/$name:/work" "$FLASH_IMG" \
    /opt/xp09probe/xp09_flash_compare.py /caps /work/flash_report.md \
    >"$LEGS/$name/flash_compare.log" 2>&1
  crc=$?
  if [ ! -s "$LEGS/$name/flash_report.md" ]; then
    echo "FLASH $name XP09_FLASH_VERDICT: NO-REPORT (compare rc=$crc)" >>"$DRIVERLOG"
    return 1
  fi
  grep -E '^XP09_FLASH_' "$LEGS/$name/flash_report.md" \
    | sed "s/^/FLASH $name /" >>"$DRIVERLOG"
  return $crc
}

leg() {
  local name=$1 posture=$2 rc crc=1
  # Fresh caps dir on the rw mount BEFORE the boot (the hook's writes
  # must land in an existing dir -- its failures are logged, never
  # raised, so a missing dir would silently capture nothing).
  rm -rf "$HF_PROBE/xp09flash-$name"
  mkdir -p "$HF_PROBE/xp09flash-$name"
  # The reservation seam: MIN_Q holds the prefill budget for the
  # flash population alone; MAX_STORE=0 (the prefill capture payload
  # already snapshots row-0's pool blocks); MAX_PREFILL=16 spans the
  # battery's mid-size chunk continuations and the bench face's
  # prefill8k/32k chunks. Worst-case caps ~2-3GB rig-side against the
  # 977G free the banked preflight disk.txt records; the caps stay
  # rig-side, the bank holds report + logs.
  VLLM_TEST_XPU_IMAGE=$FLASH_IMG \
  VLLM_TEST_XPU_OUT=$LEGS/$name \
  VLLM_TEST_XPU_POSTURES=$posture \
  VLLM_TEST_XPU_FACES=battery,bench \
  VLLM_TEST_XPU_ENGINE_ENV="XP09_PROBE_DIR=/root/.cache/huggingface/xp09flash-$name XP09_PROBE_MAX_STORE=0 XP09_PROBE_MAX_PREFILL=16 XP09_PROBE_MIN_Q=128" \
  bash "$RUNNER" >"$LEGS/$name.log" 2>&1
  rc=$?
  echo "LADDER leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  # The runner's face gates are DATA, never an operational refusal: a
  # red battery face (the quality class this lane hunts) reds the
  # runner's exit (FAIL>0 -> rc=1, run_battery.sh:1559) but the caps
  # still bank -- the compare runs whenever the caps exist. Only the
  # refusal class (rc=3, the preflight refuse) leaves nothing to
  # compare; a boot death is the wedge-watch's class, never this
  # gate's. Root-caused live 2026-12-26: the m8flash leg's battery
  # repeat-divergence reds the runner and the old rc!=0 gate would
  # have skipped the compare over good caps.
  if [ "$rc" -eq 3 ]; then
    echo "FLASH $name XP09_FLASH_VERDICT: NO-COMPARE (runner rc=3 refusal; the bytes bank either way)" >>"$DRIVERLOG"
    return "$rc"
  fi
  compare "$name"
  crc=$?
  echo "LADDER leg $name compare_rc=$crc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  # The leg's success is a NAMED VERDICT, never necessarily green: a
  # NEW-CLASS red is the deliverable; NO-DATA / INSTRUMENT-FAIL means
  # the instrument failed -- a law-13 root-cause record, never a blind
  # re-run.
  if [ -s "$LEGS/$name/flash_report.md" ] \
     && ! grep -q '^XP09_FLASH_VERDICT: NO-DATA' "$LEGS/$name/flash_report.md"; then
    return 0
  fi
  return 1
}

fails=0
leg m8flash qwen3.8-27b-fp8_tp2_target_mxfp8kv || fails=$((fails + 1))
leg m4flash qwen3.8-27b-fp8_tp2_target_mxfp4kv || fails=$((fails + 1))
echo "LADDER summary legs=2 report_failures=$fails" >>"$DRIVERLOG"
echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
exit "$fails"
