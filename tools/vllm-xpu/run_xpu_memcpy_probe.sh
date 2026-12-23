#!/bin/bash
# P2's second measurement: the host cost of the engine's small copies
# behind in-flight work, on the image's own stack, with no fork patch in
# the way. The probe (xpu_memcpy_probe.py beside this runner) runs inside
# the image on one card and writes its record two ways: a JSON file and
# one line per cell on stdout. This runner reads both, so a cell is proven
# by two readers before it is banked.
#
# The question the leg answers is the serving trace's first finding (bank
# 2026-12-22-p2-serving-trace): the first host-to-device copy of every
# step blocks for the previous step's work (~25 ms behind the target
# forward, ~6.5 ms behind the draft forward), where the same copy costs
# tens of microseconds once the queue has drained. The torch-xpu-ops bytes
# name the mechanism (issue #5403, PR #6264): Level Zero serves a small
# `sycl::queue::memcpy` with a host-side memcpy that first drains the
# queue. The upstream maintainers place the fix at the dependency layer,
# and the failing nightly's driver stack (1.15.39122+14) is the rig's
# host stack -- but the engine runs on the image's own compute bundle
# (driver 1.17.39395+16 through the image's INTEL_OMIX_VERSION), a stack
# upstream never measured. Whether it blocks is a measurement, never an
# assumption: the probe times every copy form the step takes, and the
# forms that could replace it (a kernel reading pinned host memory
# through a UVA view; a non-contiguous copy through torch-xpu-ops' copy
# kernel), on an idle queue and behind a long chain of in-flight work.
#
# The probe runs once per adapter environment setting (the UR Level Zero
# adapter's immediate-command-list and copy-engine knobs, the levers the
# dependency layer exposes without a rebuild); every setting's container
# line, log, and record go to its own directory, and the loop stops at the
# first cell that reds: a probe that died leaves the device in an unknown
# state.
#
# The classification the runner prints (XPU_MEMCPY_CLASS) is information,
# never a gate: a measurement has no failing value. The gates are that
# every probe ran to its end marker under its bound, that its record holds
# every cell the probe documents, and that its stdout lines carry the
# record's own numbers. The classification reads the core cells against
# the holder's drain: a copy BLOCKS when its host cost behind the holder
# is at least a tenth of the drain and RETURNS when it costs at most a
# hundredth; a drain shorter than ten empty launches is too short to tell.
#
# The preflight, the quiesce, the kernel window, the reference generation,
# and the close are the graph-replay runner's, unchanged: a measurement
# leg never leaves the reference engine down, so the restore at close is
# unconditional and the chain has no continue.
#
# Usage (on the hardware host, detached; the log goes BESIDE the leg
# directory, never inside it):
#   VLLM_TEST_XPU_IMAGE=vllm-xpu:v0.36.0rc1-<sha8> \
#   VLLM_TEST_XPU_OUT=/root/vllm-xpu-legs/p2-memcpy-probe \
#   VLLM_TEST_XPU_REFERENCE_CONTAINER=<container> \
#   VLLM_TEST_XPU_REFERENCE_MODEL=<served model id> \
#   VLLM_TEST_XPU_RESTORE='<the host's clean restore command>' \
#   setsid nohup bash tools/vllm-xpu/run_xpu_memcpy_probe.sh \
#       > /root/vllm-xpu-legs/p2-memcpy-probe.log 2>&1 < /dev/null &
#
# Inputs (VLLM_TEST_XPU_<THING>, naming.md rule 11; no stale defaults):
#   IMAGE                required: the image under test.
#   OUT                  required: the leg directory; absent or empty.
#   REFERENCE_CONTAINER  required: the reference engine's container. It
#                        owns the port and is stopped before the probe.
#   REFERENCE_MODEL      required: the model id the reference engine's
#                        /v1/models names.
#   RESTORE              required: the host's clean restore command, run
#                        through bash -c at close.
#   PORT                 default 8000: the host port the reference engine
#                        publishes.
#   PROBE_TIMEOUT        default 1200: seconds allowed to each probe run;
#                        a run past it is the bounded verdict, never a wait.
#   POLL_INTERVAL        default 5: seconds between identity and quiesce
#                        polls; at least 1.
#   QUIESCE_TIMEOUT      default 120: seconds to wait for both cards to
#                        free their memory before a probe.
#   MEM_FREE_MIB         default 2000: a card is free below this, in MiB.
#   SETTLE               default 60: seconds to settle after a clean stop.
#   SETTLE_KILL          default 240: seconds to settle after a forced
#                        stop or a probe that exited by itself.
#   GEN_TIMEOUT          default 300: seconds allowed to the reference
#                        engine's generation at close.
#   MEMCPY_DEVICE        default 0: the card the probe measures.
#   MEMCPY_SIZES         default "64 1024 16384 65536 65544 131072
#                        1048576": the copies' byte sizes, multiples of 8.
#   MEMCPY_ARMS          default every cell the probe documents: the cells
#                        to time, by name.
#   MEMCPY_TRIALS        default 20: timed repetitions per cell.
#   MEMCPY_WARMUP        default 2: untimed repetitions before each cell.
#   MEMCPY_HOLDER_NODES  default 20000: the graph holder's chain length.
#   MEMCPY_EAGER_HOLDER  default 150: the eager holder's matmul count.
#   MEMCPY_ENV_SETTINGS  default "default= icc0=<immediate command lists
#                        off, both adapter names> ce1=<copy engine on,
#                        both names> ce0=<copy engine off, both names>":
#                        one probe per setting, <label>=<VAR=VAL,...>; an
#                        empty list runs the image's own environment.
#
# Output: verdict lines only, one per check (<CHECK>_OK or <CHECK>: FAIL)
# plus the informational XPU_MEMCPY_ lines, and a final RUNNER_SUMMARY
# line; timings, identifiers, and logs go to the leg directory so that two
# runs over the same stubs print the same bytes. The leg directory holds
# the preflight census, the memcpy-probe directory (one subdirectory per
# setting: the container line, the probe log, the record, the status),
# the quiesce log, and the close.
#
# Exit: 0 every check green; 1 a check red; 2 the reference engine was
# not restored at close; 3 refused before the device was touched.

set -uo pipefail

TOOLS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROBE=$TOOLS_DIR/xpu_memcpy_probe.py

IMAGE=${VLLM_TEST_XPU_IMAGE:-}
OUT=${VLLM_TEST_XPU_OUT:-}
REFERENCE_CONTAINER=${VLLM_TEST_XPU_REFERENCE_CONTAINER:-}
REFERENCE_MODEL=${VLLM_TEST_XPU_REFERENCE_MODEL:-}
RESTORE=${VLLM_TEST_XPU_RESTORE:-}
PORT=${VLLM_TEST_XPU_PORT:-8000}
PROBE_TIMEOUT=${VLLM_TEST_XPU_PROBE_TIMEOUT:-1200}
POLL_INTERVAL=${VLLM_TEST_XPU_POLL_INTERVAL:-5}
QUIESCE_TIMEOUT=${VLLM_TEST_XPU_QUIESCE_TIMEOUT:-120}
MEM_FREE_MIB=${VLLM_TEST_XPU_MEM_FREE_MIB:-2000}
SETTLE=${VLLM_TEST_XPU_SETTLE:-60}
SETTLE_KILL=${VLLM_TEST_XPU_SETTLE_KILL:-240}
GEN_TIMEOUT=${VLLM_TEST_XPU_GEN_TIMEOUT:-300}
MEMCPY_DEVICE=${VLLM_TEST_XPU_MEMCPY_DEVICE:-0}
MEMCPY_SIZES_SPEC=${VLLM_TEST_XPU_MEMCPY_SIZES:-"64 1024 16384 65536 65544 131072 1048576"}
MEMCPY_ARMS_SPEC=${VLLM_TEST_XPU_MEMCPY_ARMS:-"h2d_pinned h2d_pinned_eager h2d_pageable h2d_pinned_sync h2d_to d2d_uva_copy d2d_dev_copy kernel_read_uva kernel_read_dev noncontig_d2d_uva noncontig_h2d"}
MEMCPY_TRIALS=${VLLM_TEST_XPU_MEMCPY_TRIALS:-20}
MEMCPY_WARMUP=${VLLM_TEST_XPU_MEMCPY_WARMUP:-2}
MEMCPY_HOLDER_NODES=${VLLM_TEST_XPU_MEMCPY_HOLDER_NODES:-20000}
MEMCPY_EAGER_HOLDER=${VLLM_TEST_XPU_MEMCPY_EAGER_HOLDER:-150}
MEMCPY_ENV_SETTINGS_SPEC=${VLLM_TEST_XPU_MEMCPY_ENV_SETTINGS:-"default= icc0=SYCL_PI_LEVEL_ZERO_USE_IMMEDIATE_COMMANDLISTS=0,UR_L0_USE_IMMEDIATE_COMMANDLISTS=0 ce1=SYCL_PI_LEVEL_ZERO_USE_COPY_ENGINE=1,UR_L0_USE_COPY_ENGINE=1 ce0=SYCL_PI_LEVEL_ZERO_USE_COPY_ENGINE=0,UR_L0_USE_COPY_ENGINE=0"}

BASE_URL=http://127.0.0.1:${PORT}

# The kernel-log signatures of a GPU fault: a reset, a coredump, a wedge.
KERNEL_EVENT_RE='Engine reset|GT reset|device coredump|[Ww]edged'
# The kernel log's own clock: every line of the buffer opens with its stamp
# in seconds and microseconds. The buffer is byte-sized and wraps, so the
# leg's window is never a count of the whole buffer: the sixth leg's three
# engine resets aged older events out as they came in, and the count read
# them as none. The last stamp at the preflight opens the window; the event
# lines stamped after it close it.
KERNEL_STAMP_RE='^\[ *[0-9]+\.[0-9][0-9][0-9][0-9][0-9][0-9]\]'
export KERNEL_EVENT_RE KERNEL_STAMP_RE

# The probe's docker line: the device, its by-path tree, the shared memory,
# the host IPC, the tools read-only at /probe, the leg's probe directory
# read-write at /out for the record; the log driver is named so a log is
# always readable.
PROBE_FLAGS=(
  --device /dev/dri
  --volume /dev/dri/by-path:/dev/dri/by-path
  --shm-size=16g --privileged --ipc=host
  --log-driver json-file
)
PROBE_CONTAINER=vllm-xpu-memcpy-probe

OK=0
FAIL=0
PREFLIGHT_PASSED=0
RESTORED=0
RESTORE_FAILED=0
KERNEL_BEFORE=na
KERNEL_STAMP=na
NEXT_SETTLE=$SETTLE
MEMCPY_SIZES=()
MEMCPY_ARMS=()
MEMCPY_ENV_SETTINGS=()

pass() { echo "${1}_OK${2:+ $2}"; OK=$((OK + 1)); }

red() { echo "${1}: FAIL${2:+ $2}"; FAIL=$((FAIL + 1)); }

stamp() { printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*" >> "$OUT/timeline.txt"; }

refuse() { red PREFLIGHT "$1"; exit 3; }

is_uint() {
  case "$1" in '' | *[!0-9]*) return 1 ;; *) return 0 ;; esac
}

# The last stamp of a kernel log file as integer microseconds; empty when
# no line carries one.
kernel_last_stamp() {
  awk 'match($0, ENVIRON["KERNEL_STAMP_RE"]) {
    s = substr($0, RSTART + 1, RLENGTH - 2); gsub(/ /, "", s); sub(/\./, "", s); last = s }
    END { print last }' "$1"
}

# The kernel event lines of a window: the lines matching the fault
# signatures that are stamped after the start stamp. An unstamped event line
# counts as new, and without a start stamp the window is the whole buffer
# (an empty or cleared log at the preflight, or a reboot inside the leg).
kernel_window() {  # <buffer file> <start stamp or empty>
  awk -v start="$2" '
    $0 !~ ENVIRON["KERNEL_EVENT_RE"] { next }
    {
      if (start != "" && match($0, ENVIRON["KERNEL_STAMP_RE"])) {
        s = substr($0, RSTART + 1, RLENGTH - 2); gsub(/ /, "", s); sub(/\./, "", s)
        if ((s + 0) <= (start + 0)) next
      }
      print
    }' "$1"
}

served_id() {
  curl -s -m 10 "$BASE_URL/v1/models" 2>/dev/null | jq -r '.data[0].id // empty' 2>/dev/null
}

# The used memory of one card in whole MiB, as xpu-smi's MEMORY dump prints
# it: the data line's fifth field is a fraction (43.08203125 for 43 MiB), so
# the reader truncates it to the whole number; empty when the read failed,
# which the quiesce treats as "not free", never as zero.
mem_used_mib() {
  xpu-smi dump --device "$1" --metrics MEMORY --number 1 2>/dev/null \
    | tail -1 | awk -F',' '$5 ~ /[0-9]/ {printf "%d", $5}'
}

# Wait until both cards are below MEM_FREE_MIB, then settle. The log
# carries every poll. Returns 1 when the wait ran out.
quiesce() {
  local label=$1 settle=$2 waited=0 u0 u1
  while :; do
    u0=$(mem_used_mib 0)
    u1=$(mem_used_mib 1)
    printf '%s %s used0=%s used1=%s\n' "$(date -u +%H:%M:%SZ)" "$label" "${u0:-na}" "${u1:-na}" >> "$OUT/quiesce.log"
    if is_uint "$u0" && is_uint "$u1" \
      && [ "$u0" -lt "$MEM_FREE_MIB" ] && [ "$u1" -lt "$MEM_FREE_MIB" ]; then
      sleep "$settle"
      return 0
    fi
    if [ "$waited" -ge "$QUIESCE_TIMEOUT" ]; then
      return 1
    fi
    sleep "$POLL_INTERVAL"
    waited=$((waited + POLL_INTERVAL))
  done
}

remove_container() { docker rm -f "$1" >/dev/null 2>&1; }

# One real generation on the OpenAI-compatible endpoint of its kind: the
# request and the response are written to the posture's directory; prints
# "ok" or the reason the answer is not one.
generate() {
  local dir=$1 model=$2 kind=$3 body code tokens text endpoint
  local text_filter
  endpoint=$kind
  if [ "$kind" = chat ]; then
    endpoint=chat/completions
    body=$(jq -nc --arg m "$model" '{model: $m, messages: [{role: "user", content: "Name three prime numbers and end with the word done."}], max_tokens: 64, temperature: 0}')
    # the chat protocol at the tag names the reasoning field "reasoning" and
    # renames the deprecated "reasoning_content" on the way out; both are read
    text_filter='(.choices[0].message.content // "") + (.choices[0].message.reasoning // "") + (.choices[0].message.reasoning_content // "")'
  else
    endpoint=completions
    body=$(jq -nc --arg m "$model" '{model: $m, prompt: "The capital of Finland is", max_tokens: 16, temperature: 0}')
    text_filter='.choices[0].text // ""'
  fi
  printf '%s\n' "$body" > "$dir/${kind}_request.json"
  code=$(curl -s -m "$GEN_TIMEOUT" -o "$dir/${kind}_response.json" -w '%{http_code}' -H 'Content-Type: application/json' -d "$body" "$BASE_URL/v1/$endpoint" 2>/dev/null)
  printf '%s\n' "$code" > "$dir/${kind}_http_code.txt"
  if [ "$code" != 200 ]; then echo "http_$code"; return 1; fi
  tokens=$(jq -r '.usage.completion_tokens // 0' "$dir/${kind}_response.json" 2>/dev/null)
  text=$(jq -r "$text_filter" "$dir/${kind}_response.json" 2>/dev/null)
  if [ -z "$text" ]; then echo "empty_text tokens=$tokens"; return 1; fi
  if ! is_uint "$tokens" || ! [ "$tokens" -gt 0 ]; then echo "tokens_$tokens"; return 1; fi
  echo ok
}

# The preflight census; a refusal exits 3 before the device is touched.
preflight() {
  local s n_gpu id a setting label kv kvs labels
  [ -n "$IMAGE" ] || refuse VLLM_TEST_XPU_IMAGE_unset
  [ -n "$OUT" ] || refuse VLLM_TEST_XPU_OUT_unset
  [ -n "$REFERENCE_CONTAINER" ] || refuse VLLM_TEST_XPU_REFERENCE_CONTAINER_unset
  [ -n "$REFERENCE_MODEL" ] || refuse VLLM_TEST_XPU_REFERENCE_MODEL_unset
  [ -n "$RESTORE" ] || refuse VLLM_TEST_XPU_RESTORE_unset
  for s in "$PORT" "$POLL_INTERVAL" "$QUIESCE_TIMEOUT" "$MEM_FREE_MIB" "$SETTLE" "$SETTLE_KILL" "$GEN_TIMEOUT" "$PROBE_TIMEOUT" "$MEMCPY_DEVICE" "$MEMCPY_TRIALS" "$MEMCPY_WARMUP" "$MEMCPY_HOLDER_NODES" "$MEMCPY_EAGER_HOLDER"; do
    is_uint "$s" || refuse "not_a_number_$s"
  done
  [ "$POLL_INTERVAL" -ge 1 ] || refuse "POLL_INTERVAL_$POLL_INTERVAL"
  [ -f "$PROBE" ] || refuse memcpy_probe_absent
  for s in docker jq xpu-smi curl timeout sha256sum dmesg; do
    command -v "$s" >/dev/null 2>&1 || refuse "${s}_absent"
  done
  mkdir -p "$OUT" || refuse OUT_not_creatable
  [ -z "$(ls -A "$OUT")" ] || refuse OUT_not_empty
  mkdir -p "$OUT/preflight" "$OUT/close"
  date -u +%Y-%m-%dT%H:%M:%SZ > "$OUT/preflight/started_at.txt"
  sha256sum "$0" "$PROBE" > "$OUT/runner_sha256.txt" 2>&1
  docker version --format '{{.Server.Version}}' > "$OUT/preflight/docker_version.txt" 2>&1 || refuse docker_unreachable
  docker image inspect "$IMAGE" --format '{{.Id}} {{.Created}} {{.Size}}' > "$OUT/preflight/image.txt" 2>&1 || refuse image_absent
  docker run --rm --entrypoint uv "$IMAGE" pip list > "$OUT/preflight/toolchain.txt" 2>&1 || red TOOLCHAIN
  # the image's own driver-side packages: the compute bundle the engine
  # really runs on, beside the host's kernel driver
  docker run --rm --entrypoint dpkg "$IMAGE" -l > "$OUT/preflight/image_packages.txt" 2>&1 || red IMAGE_PACKAGES
  xpu-smi --query-gpu=index,name,memory.used,memory.total --format=csv > "$OUT/preflight/gpus.csv" 2>&1
  n_gpu=$(grep -c -E '^[0-9]+,' "$OUT/preflight/gpus.csv")
  if [ "$n_gpu" -eq 2 ]; then pass GPU_COUNT "n=2"; else refuse "gpu_count_$n_gpu"; fi
  docker ps --filter name=vllm-xpu- --format '{{.ID}} {{.Names}} {{.Status}}' > "$OUT/preflight/fork_containers_running.txt" 2>&1
  [ -s "$OUT/preflight/fork_containers_running.txt" ] && refuse fork_container_running
  docker inspect "$REFERENCE_CONTAINER" --format '{{.Config.Image}} {{.State.Status}} {{.State.StartedAt}}' > "$OUT/preflight/reference.txt" 2>&1 || refuse reference_container_absent
  grep -q ' running ' "$OUT/preflight/reference.txt" || refuse reference_not_running
  id=$(served_id)
  [ "$id" = "$REFERENCE_MODEL" ] || refuse "reference_identity_got_${id:-none}"
  pass REFERENCE_IDENTITY
  read -r -a MEMCPY_SIZES <<< "$MEMCPY_SIZES_SPEC"
  [ "${#MEMCPY_SIZES[@]}" -gt 0 ] || refuse no_memcpy_sizes
  for s in "${MEMCPY_SIZES[@]}"; do
    is_uint "$s" || refuse "memcpy_size_$s"
    [ "$s" -ge 8 ] && [ $((s % 8)) -eq 0 ] || refuse "memcpy_size_$s"
  done
  read -r -a MEMCPY_ARMS <<< "$MEMCPY_ARMS_SPEC"
  [ "${#MEMCPY_ARMS[@]}" -gt 0 ] || refuse no_memcpy_arms
  # a cell is known when the probe's own bytes name it (its DEFAULT_ARMS)
  for a in "${MEMCPY_ARMS[@]}"; do
    case "$a" in '' | *[!A-Za-z0-9_]* | [0-9]*) refuse "memcpy_arm_$a" ;; esac
    grep -q "^    \"$a\",$" "$PROBE" || refuse "memcpy_arm_unknown_$a"
  done
  for s in "$MEMCPY_TRIALS" "$MEMCPY_HOLDER_NODES" "$MEMCPY_EAGER_HOLDER"; do
    [ "$s" -ge 1 ] || refuse "memcpy_knob_$s"
  done
  [ "$MEMCPY_DEVICE" -lt "$n_gpu" ] || refuse "memcpy_device_$MEMCPY_DEVICE"
  # one setting is <label>=<VAR=VAL,...>; a label names a directory, so it
  # is plain; a variable is an upper-case environment name with a value.
  read -r -a MEMCPY_ENV_SETTINGS <<< "$MEMCPY_ENV_SETTINGS_SPEC"
  [ "${#MEMCPY_ENV_SETTINGS[@]}" -gt 0 ] || refuse no_env_settings
  labels=" "
  for setting in "${MEMCPY_ENV_SETTINGS[@]}"; do
    case "$setting" in *=*) ;; *) refuse "env_setting_$setting" ;; esac
    label=${setting%%=*}
    case "$label" in '' | *[!A-Za-z0-9_-]*) refuse "env_label_$label" ;; esac
    case "$labels" in *" $label "*) refuse "env_label_twice_$label" ;; esac
    labels="$labels$label "
    IFS=, read -r -a kvs <<< "${setting#*=}"
    for kv in "${kvs[@]}"; do
      case "$kv" in '' ) continue ;; esac
      case "$kv" in [A-Z_]*=*) ;; *) refuse "env_var_$kv" ;; esac
    done
  done
  if dmesg > "$OUT/preflight/dmesg_before.txt" 2>/dev/null; then
    KERNEL_BEFORE=$(grep -c -E "$KERNEL_EVENT_RE" "$OUT/preflight/dmesg_before.txt" || true)
    KERNEL_STAMP=$(kernel_last_stamp "$OUT/preflight/dmesg_before.txt")
  fi
  df -h "$OUT" > "$OUT/preflight/disk.txt" 2>&1
  PREFLIGHT_PASSED=1
  stamp "preflight done"
  pass PREFLIGHT
}

# Two numbers are the same number: the same text at once, else one awk for
# the pair (the stdout lines are read as text and the record as JSON, and
# the two readers print a float differently).
same_number() {
  [ -n "${1:-}" ] && [ -n "${2:-}" ] || return 1
  [ "$1" = "$2" ] && return 0
  awk -v a="$1" -v b="$2" 'BEGIN { exit (a + 0 == b + 0) ? 0 : 1 }'
}

# The value of <key>=<number> on the first line of a file matching <pattern>.
line_value() {  # line_value <pattern> <file> <key>
  grep -E "$1" "$2" 2>/dev/null | head -1 | sed -E "s/.*[[:space:]]$3=([0-9.]+).*/\1/"
}

# The cells' busy medians as the probe printed them, one per cell line (a
# cell's first line): the stdout side of the record's second reader, in one
# pass over the log, as one line of fields joined by ";" (no line ending,
# so no reader sees a host's).
cell_lines() {  # cell_lines <probe.log>
  awk '/^XPU_MEMCPY_PROBE_CELL / {
    a = ""; s = ""; b = ""
    for (i = 2; i <= NF; i++) {
      if ($i ~ /^arm=/) a = substr($i, 5)
      else if ($i ~ /^size=/) s = substr($i, 6)
      else if ($i ~ /^busy_us=/) b = substr($i, 9)
    }
    if (a != "" && s != "" && !((a, s) in seen)) { seen[a, s] = 1; out = out sep a "|" s "|" b; sep = ";" }
  }
  END { printf "%s", out }' "$1" 2>/dev/null
}

# The classifications of the core cells against their holder's drain, as
# information, in one pass: blocks when a cell's busy median costs at least
# a tenth of the drain, returns when at most a hundredth, inconclusive
# between or when the drain is shorter than ten empty launches, absent when
# the cell is not in the record. The fifteen graph-holder cells read the
# first drain and launch, the eager cell the second.
classes() {  # classes <drain us> <launch us> <eager drain us> <eager launch us>; the 16 medians on stdin
  awk -v d1="$1" -v e1="$2" -v d2="$3" -v e2="$4" '
    function cls(v, d, e) {
      if (v == "" || v == "null") return "absent"
      if (d + 0 <= 0 || d + 0 < 10 * (e + 0)) return "inconclusive"
      if (v + 0 >= 0.1 * (d + 0)) return "blocks"
      if (v + 0 <= 0.01 * (d + 0)) return "returns"
      return "inconclusive"
    }
    { v[NR] = $0 }
    END {
      printf "h2d_64B=%s h2d_64K=%s h2d_64K8=%s h2d_1M=%s pageable_64B=%s sync_64B=%s to_64B=%s uva_64B=%s uva_64K=%s dev_64B=%s kernel_uva_64B=%s kernel_uva_64K=%s kernel_dev_64B=%s noncontig_uva_64B=%s noncontig_h2d_64B=%s eager_64B=%s\n", \
        cls(v[1], d1, e1), cls(v[2], d1, e1), cls(v[3], d1, e1), cls(v[4], d1, e1), cls(v[5], d1, e1), cls(v[6], d1, e1), cls(v[7], d1, e1), cls(v[8], d1, e1), cls(v[9], d1, e1), cls(v[10], d1, e1), cls(v[11], d1, e1), cls(v[12], d1, e1), cls(v[13], d1, e1), cls(v[14], d1, e1), cls(v[15], d1, e1), cls(v[16], d2, e2)
    }'
}

# One setting of the probe inside the image under test, under a bound: a
# run that never returns is the bounded verdict, never a wait. The setting
# is <label> with <VAR=VAL,...> on the container line (an empty list runs
# the image's own environment); its container line, log and record go to
# its own directory, and the record is read twice: once as JSON (every
# cell the probe documents must be present) and once as the stdout lines
# (each carries the record's own median), each reader in one pass over its
# side. The classification of the core cells is printed as information.
# Returns 1 when the cell red, and the caller stops there: a probe that
# died leaves the device in an unknown state.
run_cell() {  # run_cell <label> <VAR=VAL,...>
  local label=$1 env_spec=$2 dir=$OUT/memcpy-probe/$1 rc s a path v lv kv i sep class_line
  local missing=0 n_keys=0 drift=0 want=0 fact_line drain launch edrain elaunch census_prog lines meds holders
  local -a rows=()
  local kvs=() env_args=() cmd=() fact_values=()
  local -A record_med=() line_med=()
  local -a fact_names=(record_stream reuse_blocked_recorded reuse_blocked_unrecorded view_same_ptr view_correct overwrite_result)
  mkdir -p "$dir"
  record=$dir/xpu_memcpy_probe.json
  if [ -n "$env_spec" ]; then
    IFS=, read -r -a kvs <<< "$env_spec"
    for kv in "${kvs[@]}"; do env_args+=(--env "$kv"); done
  fi
  cmd=(docker run --rm --name "$PROBE_CONTAINER" "${PROBE_FLAGS[@]}" "${env_args[@]}" --volume "$TOOLS_DIR:/probe:ro" --volume "$dir:/out" --entrypoint python3 "$IMAGE" /probe/xpu_memcpy_probe.py --device "$MEMCPY_DEVICE" --sizes "${MEMCPY_SIZES[@]}" --arms "${MEMCPY_ARMS[@]}" --trials "$MEMCPY_TRIALS" --warmup "$MEMCPY_WARMUP" --holder-nodes "$MEMCPY_HOLDER_NODES" --eager-holder "$MEMCPY_EAGER_HOLDER" --out /out/xpu_memcpy_probe.json)
  printf '%q ' "${cmd[@]}" > "$dir/docker_run.txt"
  printf '\n' >> "$dir/docker_run.txt"
  remove_container "$PROBE_CONTAINER"
  if ! quiesce "memcpy-probe-$label" 0; then
    red QUIESCE_MEMCPY_PROBE "$label timeout"
    return 1
  fi
  stamp "memcpy probe $label start"
  timeout "$PROBE_TIMEOUT" "${cmd[@]}" > "$dir/probe.log" 2>&1
  rc=$?
  printf '%s\n' "$rc" > "$dir/rc.txt"
  remove_container "$PROBE_CONTAINER"
  stamp "memcpy probe $label rc=$rc"
  if [ "$rc" -ne 0 ]; then
    red MEMCPY_PROBE "env=$label rc=$rc"
    NEXT_SETTLE=$SETTLE_KILL
    return 1
  fi
  if ! grep -q '^XPU_MEMCPY_PROBE_DONE$' "$dir/probe.log"; then
    red MEMCPY_PROBE "env=$label no_end_marker"
    NEXT_SETTLE=$SETTLE_KILL
    return 1
  fi
  if [ ! -s "$record" ]; then
    red MEMCPY_PROBE "env=$label no_record"
    NEXT_SETTLE=$SETTLE_KILL
    return 1
  fi
  pass MEMCPY_PROBE "env=$label rc=0 cells=$(( ${#MEMCPY_ARMS[@]} * ${#MEMCPY_SIZES[@]} ))"
  # The record's cells, read with jq: every documented key tested against
  # null, in one program (a false fact is a present fact; a path that
  # cannot be read is a missing key), so the count of present keys is
  # the answer.
  census_prog='['
  sep=' '
  for path in .census.torch .census.git_version .census.driver_version .census.device .census.device_count \
    .census.vllm_xpu_kernels .census.sycl_rt .census.ur_adapter .census.adapter_env \
    .params.device .params.sizes .params.arms .params.trials .params.warmup .params.holder_nodes .params.eager_holder \
    .holder.graph_drain_wall_us .holder.graph_empty_launch_us .holder.eager_drain_wall_us .holder.eager_empty_launch_us \
    .facts.record_stream .facts.reuse_blocked_recorded .facts.reuse_blocked_unrecorded \
    .facts.view_same_ptr .facts.view_correct .facts.view_make_us .facts.overwrite_result; do
    want=$((want + 1))
    census_prog+="$sep(try ($path) catch null)"
    sep=', '
  done
  for a in "${MEMCPY_ARMS[@]}"; do
    for s in "${MEMCPY_SIZES[@]}"; do
      for path in idle_us.median busy_us.median busy_wall_us.median busy_us.min busy_us.n; do
        want=$((want + 1))
        census_prog+=", (try (.cells[\"$a\"][\"$s\"].$path) catch null)"
      done
    done
  done
  census_prog+='] | map(if . == null then 0 else 1 end) | add // 0'
  n_keys=$(jq "$census_prog" "$record" 2>/dev/null)
  n_keys=${n_keys:-0}
  missing=$((want - n_keys))
  if [ "$missing" -eq 0 ] && [ "$n_keys" -eq "$want" ]; then
    pass MEMCPY_PROBE_RECORD "env=$label keys=$n_keys"
  else
    red MEMCPY_PROBE_RECORD "env=$label missing=$missing of $want"
  fi
  # The second reader: every cell line carries the record's own busy
  # median, and the fact line the record's own facts. Each side is read
  # in one pass (the log by awk, the record by jq, as one line of
  # fields -- a command substitution, so no reader sees a host's line
  # ending) and the pairs are compared one by one.
  lines=$(cell_lines "$dir/probe.log")
  meds=$(jq -j '[.cells // {} | to_entries[] | .key as $a | .value | to_entries[] | ($a + "|" + .key + "|" + ((.value.busy_us.median // "") | tostring))] | join(";")' "$record" 2>/dev/null)
  IFS=';' read -r -a rows <<< "$lines"
  for row in "${rows[@]}"; do IFS='|' read -r a s v <<< "$row"; line_med[$a,$s]=$v; done
  [ "${#rows[@]}" -gt 0 ] && printf '%s\n' "${rows[@]}" > "$dir/cell_lines.txt"
  IFS=';' read -r -a rows <<< "$meds"
  for row in "${rows[@]}"; do IFS='|' read -r a s v <<< "$row"; record_med[$a,$s]=$v; done
  [ "${#rows[@]}" -gt 0 ] && printf '%s\n' "${rows[@]}" > "$dir/record_medians.txt"
  for a in "${MEMCPY_ARMS[@]}"; do
    for s in "${MEMCPY_SIZES[@]}"; do
      same_number "${line_med[$a,$s]:-}" "${record_med[$a,$s]:-}" || drift=$((drift + 1))
    done
  done
  fact_line=$(grep -E '^XPU_MEMCPY_PROBE_FACT ' "$dir/probe.log" 2>/dev/null | head -1)
  facts=$(jq -j '[.facts.record_stream, .facts.reuse_blocked_recorded, .facts.reuse_blocked_unrecorded, .facts.view_same_ptr, .facts.view_correct, .facts.overwrite_result, .facts.view_make_us] | map(tostring) | join("|")' "$record" 2>/dev/null)
  IFS='|' read -r -a fact_values <<< "$facts"
  for i in "${!fact_names[@]}"; do
    kv=${fact_names[$i]}
    v=${fact_values[$i]:-}
    case " $fact_line " in *" $kv=$v "*) ;; *) drift=$((drift + 1)) ;; esac
  done
  v=${fact_values[6]:-}
  lv=$(line_value '^XPU_MEMCPY_PROBE_FACT ' "$dir/probe.log" view_make_us)
  same_number "$lv" "$v" || drift=$((drift + 1))
  if [ "$drift" -eq 0 ]; then
    pass MEMCPY_PROBE_LINES "env=$label cells=$(( ${#MEMCPY_ARMS[@]} * ${#MEMCPY_SIZES[@]} ))"
  else
    red MEMCPY_PROBE_LINES "env=$label drift=$drift"
  fi
  # The measurement itself, as information: the core cells against the
  # holder's drain.
  holders=$(jq -j '[.holder.graph_drain_wall_us, .holder.graph_empty_launch_us, .holder.eager_drain_wall_us, .holder.eager_empty_launch_us] | map(tostring) | join("|")' "$record" 2>/dev/null)
  IFS='|' read -r drain launch edrain elaunch <<< "$holders"
  class_line=$(printf '%s\n' "${record_med[h2d_pinned,64]:-}" "${record_med[h2d_pinned,65536]:-}" "${record_med[h2d_pinned,65544]:-}" "${record_med[h2d_pinned,1048576]:-}" "${record_med[h2d_pageable,64]:-}" "${record_med[h2d_pinned_sync,64]:-}" "${record_med[h2d_to,64]:-}" "${record_med[d2d_uva_copy,64]:-}" "${record_med[d2d_uva_copy,65536]:-}" "${record_med[d2d_dev_copy,64]:-}" "${record_med[kernel_read_uva,64]:-}" "${record_med[kernel_read_uva,65536]:-}" "${record_med[kernel_read_dev,64]:-}" "${record_med[noncontig_d2d_uva,64]:-}" "${record_med[noncontig_h2d,64]:-}" "${record_med[h2d_pinned_eager,64]:-}" | classes "$drain" "$launch" "$edrain" "$elaunch")
  echo "XPU_MEMCPY_CLASS env=$label $class_line graph_drain_us=${drain:-na} graph_launch_us=${launch:-na} eager_drain_us=${edrain:-na} eager_launch_us=${elaunch:-na}"
  v=$(jq -r '.census.torch + " git=" + (.census.git_version[0:12]) + " driver=" + (.census.driver_version // "na") + " kernels=" + (.census.vllm_xpu_kernels // "na") + " sycl_rt=" + (.census.sycl_rt // "na") + " ur=" + (.census.ur_adapter // "na") + " icc=" + (.census.adapter_env.UR_L0_USE_IMMEDIATE_COMMANDLISTS // "na") + " copy_engine=" + (.census.adapter_env.UR_L0_USE_COPY_ENGINE // "na")' "$record" 2>/dev/null)
  echo "XPU_MEMCPY_CENSUS env=$label ${v:-na}"
  return 0
}

# The probes inside the image under test, one per adapter environment
# setting, each after a quiesce with no settle (the cards were settled
# once before the first). The first red cell ends the loop.
run_probe() {
  local setting label spec
  if ! quiesce memcpy-probe "$NEXT_SETTLE"; then
    red QUIESCE_MEMCPY_PROBE timeout
    return 1
  fi
  pass QUIESCE_MEMCPY_PROBE
  for setting in "${MEMCPY_ENV_SETTINGS[@]}"; do
    label=${setting%%=*}
    spec=${setting#*=}
    run_cell "$label" "$spec" || return 1
  done
  NEXT_SETTLE=$SETTLE
  return 0
}

# The close of the leg: the fork containers go first, then the kernel
# log's window, then the restore with its own identity and generation
# proofs (the restore command answers from the port, so no fork engine
# may hold it). Runs once; the exit trap calls it when the leg died.
close_host() {
  local name rc id reason after end start reboot window
  if [ "$RESTORED" = 1 ]; then return 0; fi
  RESTORED=1
  for name in $(docker ps -a --filter name=vllm-xpu- --format '{{.Names}}' 2>/dev/null); do
    remove_container "$name"
  done
  if [ "$KERNEL_BEFORE" = na ]; then
    red KERNEL_EVENTS unreadable
  elif ! dmesg > "$OUT/close/dmesg_after.txt" 2>/dev/null; then
    red KERNEL_EVENTS "after_unreadable before=$KERNEL_BEFORE"
  else
    after=$(grep -c -E "$KERNEL_EVENT_RE" "$OUT/close/dmesg_after.txt" || true)
    end=$(kernel_last_stamp "$OUT/close/dmesg_after.txt")
    reboot=0
    if [ -z "$end" ] || [ -z "$KERNEL_STAMP" ]; then
      reboot=1
    elif [ "$(awk -v a="$end" -v b="$KERNEL_STAMP" 'BEGIN { print (a + 0 < b + 0) ? 1 : 0 }')" = 1 ]; then
      reboot=1
    fi
    if [ "$reboot" = 1 ]; then start=; else start=$KERNEL_STAMP; fi
    kernel_window "$OUT/close/dmesg_after.txt" "$start" > "$OUT/close/kernel_events.txt"
    window=$(grep -c '' "$OUT/close/kernel_events.txt" || true)
    if is_uint "$after" && [ "$window" -eq 0 ]; then
      pass KERNEL_EVENTS "window=0 before=$KERNEL_BEFORE after=$after start=${KERNEL_STAMP:-none} end=${end:-none} reboot=$reboot"
    else
      red KERNEL_EVENTS "window=$window before=$KERNEL_BEFORE after=$after start=${KERNEL_STAMP:-none} end=${end:-none} reboot=$reboot"
    fi
  fi
  if quiesce close "$NEXT_SETTLE"; then pass QUIESCE_CLOSE; else red QUIESCE_CLOSE timeout; fi
  stamp "restore start"
  bash -c "$RESTORE" > "$OUT/close/restore.log" 2>&1
  rc=$?
  printf '%s\n' "$rc" > "$OUT/close/restore_rc.txt"
  id=$(served_id)
  if [ "$rc" -eq 0 ] && [ "$id" = "$REFERENCE_MODEL" ]; then
    pass REFERENCE_RESTORED
  else
    red REFERENCE_RESTORED "rc=$rc id=${id:-none}"
    RESTORE_FAILED=1
  fi
  stamp "restore rc=$rc"
  if [ "$RESTORE_FAILED" = 0 ]; then
    if reason=$(generate "$OUT/close" "$REFERENCE_MODEL" completions); then
      pass REFERENCE_GENERATION "n_ok=1"
    else
      red REFERENCE_GENERATION "$reason"
    fi
  fi
  stamp "close done"
  return 0
}

on_exit() {
  local rc=$?
  trap - EXIT
  if [ "$PREFLIGHT_PASSED" = 1 ] && [ "$RESTORED" = 0 ]; then
    stamp "exit trap rc=$rc"
    close_host
  fi
  if [ "$rc" -eq 0 ] || [ "$rc" -eq 1 ]; then
    if [ "$RESTORE_FAILED" = 1 ]; then rc=2
    elif [ "$FAIL" -gt 0 ]; then rc=1
    else rc=0; fi
  fi
  echo "RUNNER_SUMMARY ok=$OK fail=$FAIL"
  exit "$rc"
}

trap on_exit EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

main() {
  preflight
  if docker stop -t 120 "$REFERENCE_CONTAINER" > "$OUT/reference_stop.log" 2>&1; then
    pass REFERENCE_STOP
  else
    red REFERENCE_STOP "rc=$?"
  fi
  stamp "reference stopped"
  run_probe
  close_host
}

main
