#!/bin/bash
# The XP-09 KV ROUND-TRIP PROBE ladder (the open question's rung; the
# launch plan .scratch/xp09_probe_plan.md, D-35 before any rig time).
# The bank results/2026-12-26-xp09-onlegs/ proved the MX-KV quality
# defect PRECISION-INDEPENDENT (the fp8-KV calibration byte-exact
# 18/18 vs stock; both MX lanes the same degenerate shapes; the two
# lanes byte-identical on 6/9). This ladder splits the cause class
# with one measurement per dtype on the SAME incumbent image
# (v0.36.0-106a6bd8 -- the probe is TEST code, no runtime change):
#
#   the hook      a PYTHONPATH sitecustomize import hook (the
#                 exec-hook class) wraps MxfpAttentionImpl's store +
#                 prefill overrides in EVERY engine process, captures
#                 the EAGER real-data calls (capture-safety law:
#                 under-capture calls are skipped -- a .cpu() inside
#                 an XPU-graph replay would poison it), and saves
#                 key/value/slot_mapping/pool-pre/post/metadata to
#                 the caps dir on the rw HF-cache mount (the engine
#                 container is removed at close -- the mount is the
#                 only extraction path).
#   the compare   an in-image pass over the caps: S1 the pool bytes
#                 vs the quant reference encode (S-SCALE); S2a the
#                 dequant kernel vs the reference decode + S2B the
#                 engine's own continuation output vs the reference
#                 attention (S-READ / S-META); S3 the v2 lane vs the
#                 float64 softmax and the v5 verify lane vs v2 --
#                 MEASURED, its fp16 packed lanes carry no unit pin
#                 (S-V5); S4 the metadata cross-checks from the
#                 engine's own bytes (S-META). All green = S-INHERENT
#                 (the format verdict, the lane's retirement form).
#
# Faces battery,census,bench on the committed twin-proven runner
# (md5 242fa20f, UNCHANGED -- the probe rides its ENGINE_ENV seam):
# the battery drives the decode/verify traffic, the bench prefill
# lanes drive the multi-chunk continuation prefill the hook captures.
# The compare phase is RETRYABLE on the persisted caps (a compare
# crash re-runs the compare, NEVER a second boot -- the in-boot
# repeats law). No fix ships in this ladder regardless of outcome:
# the probe NAMES the class; the fix is its own gated rung.
set -u
IMG=vllm-xpu:v0.36.0-106a6bd8
PROBE_IMG=vllm-xpu:v0.36.0-106a6bd8-xp09probe
LEGS=/root/vllm-xpu-legs
RUNNER=/root/vllm-xpu-ia-full/tools/vllm-xpu/run_battery.sh
PROBE_SRC=/root/xp09probe
HF_PROBE=/root/.cache/huggingface
DRIVERLOG=$LEGS/xp09probe-ladder.driver.log
mkdir -p "$LEGS"

echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$PROBE_IMG (base $IMG)" >>"$DRIVERLOG"

# One layer over the incumbent image with the probe hook on PYTHONPATH
# (test code; the incumbent image untouched). A build failure refuses
# the ladder BEFORE the device is touched.
if ! printf 'FROM %s\nCOPY sitecustomize.py xp09_probe_hook.py xp09_probe_compare.py /opt/xp09probe/\nENV PYTHONPATH=/opt/xp09probe\n' "$IMG" \
    >"$PROBE_SRC/Dockerfile" \
   || ! out=$(docker build -q -t "$PROBE_IMG" "$PROBE_SRC" 2>&1); then
  echo "LADDER refuse probe_image_build_failed" >>"$DRIVERLOG"
  echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
  exit 3
fi
echo "LADDER probe image built $(printf '%s' "$out" | tail -1)" >>"$DRIVERLOG"

compare() {
  # The in-image S1-S4 pass over the caps. Retryable: the caps persist
  # on the mount; a compare crash re-runs this, never a second boot.
  local name=$1 crc
  docker run --rm -v "$HF_PROBE/xp09probe-$name:/caps:ro" \
    -v "$LEGS/$name:/work" "$PROBE_IMG" \
    python3 /opt/xp09probe/xp09_probe_compare.py /caps /work/probe_report.md \
    >"$LEGS/$name/probe_compare.log" 2>&1
  crc=$?
  if [ ! -s "$LEGS/$name/probe_report.md" ]; then
    echo "PROBE $name XP09_PROBE_VERDICT: NO-REPORT (compare rc=$crc)" >>"$DRIVERLOG"
    return 1
  fi
  grep -E '^XP09_PROBE_' "$LEGS/$name/probe_report.md" \
    | sed "s/^/PROBE $name /" >>"$DRIVERLOG"
  return $crc
}

leg() {
  local name=$1 posture=$2 rc crc=1
  # Fresh caps dir on the rw mount BEFORE the boot (the hook's writes
  # must land in an existing dir -- its failures are logged, never
  # raised, so a missing dir would silently capture nothing).
  rm -rf "$HF_PROBE/xp09probe-$name"
  mkdir -p "$HF_PROBE/xp09probe-$name"
  # Capture budgets (evidenced): 40 stores span the boot profile
  # step's per-layer stores plus the first real battery prefills; 8
  # continuations span any profile continuations plus the first bench
  # chunks (the bench prefill8k/32k faces are the multi-chunk source).
  # Worst-case caps ~2GB rig-side against the 977G free the banked
  # preflight disk.txt records; the caps stay rig-side, the bank
  # holds report + logs. (The comment sits ABOVE the prefix block: a
  # backslash continuation cannot carry comment lines -- the twin's
  # first red proved that class.)
  VLLM_TEST_XPU_IMAGE=$PROBE_IMG \
  VLLM_TEST_XPU_OUT=$LEGS/$name \
  VLLM_TEST_XPU_POSTURES=$posture \
  VLLM_TEST_XPU_FACES=battery,census,bench \
  VLLM_TEST_XPU_ENGINE_ENV="XP09_PROBE_DIR=/root/.cache/huggingface/xp09probe-$name XP09_PROBE_MAX_STORE=40 XP09_PROBE_MAX_PREFILL=8" \
  bash "$RUNNER" >"$LEGS/$name.log" 2>&1
  rc=$?
  echo "LADDER leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  if [ "$rc" -ne 0 ]; then
    echo "PROBE $name XP09_PROBE_VERDICT: NO-COMPARE (runner rc=$rc; the bytes bank either way)" >>"$DRIVERLOG"
    return $rc
  fi
  compare "$name"
  crc=$?
  echo "LADDER leg $name compare_rc=$crc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"
  # The probe's success is a NAMED CLASS, never necessarily all-green:
  # the leg is operationally done iff the report exists and carries a
  # real verdict (a red class is the deliverable; NO-DATA means the
  # instrument failed -- a law-13 root-cause record, never a blind
  # re-run).
  if [ -s "$LEGS/$name/probe_report.md" ] \
     && ! grep -q '^XP09_PROBE_VERDICT: NO-DATA' "$LEGS/$name/probe_report.md"; then
    return 0
  fi
  return 1
}

fails=0
leg m8probe qwen3.8-27b-fp8_tp2_target_mxfp8kv || fails=$((fails + 1))
leg m4probe qwen3.8-27b-fp8_tp2_target_mxfp4kv || fails=$((fails + 1))
echo "LADDER summary legs=2 report_failures=$fails" >>"$DRIVERLOG"
echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
exit "$fails"
