#!/bin/bash
# P2's first measurement: the XPU graph capture and replay behavior of the
# image's own toolchain, with no fork patch in the way. The probe
# (xpu_graph_replay_probe.py beside this runner) runs inside the image on
# one card and writes its record two ways: a JSON file and one line per
# cell on stdout. This runner reads both, so a cell is proven by two
# readers before it is banked.
#
# The question the leg answers is the alignment ledger's XP-04(b) row: the
# predecessor measured, on the torch of its day, that a replay of an XPU
# graph executable BLOCKS while that executable's own previous launch is
# still running on the device, and shipped a second executable (the
# double buffer) for it. Whether the stock torch of this tag still does is
# a measurement, never an assumption: the probe's inflight cells time the
# second launch onto the same executable against the executable's drain
# and against two executables sharing one memory pool.
#
# The classification the runner prints (GRAPH_REPLAY_CLASS) is
# information, never a gate: a measurement has no failing value. The gates
# are that the probe ran to its end marker under its bound, that the record
# holds every cell the probe documents, and that the stdout lines carry
# the record's own numbers. The classification reads the inflight cell:
# the second launch onto the same executable BLOCKS when it costs at least
# a tenth of the drain and RETURNS when it costs at most a hundredth; a
# drain shorter than ten empty launches is too short to tell (inconclusive).
# The predecessor's two measured outcomes sat three orders of magnitude
# apart (the drain itself against microseconds), so the bands are wide.
#
# The preflight, the quiesce, the kernel window, the reference generation,
# and the close are the build-spike runner's (run_boot_generate.sh),
# unchanged: a measurement leg never leaves the reference engine down, so
# the restore at close is unconditional and the chain has no continue.
#
# Usage (on the hardware host, detached; the log goes BESIDE the leg
# directory, never inside it):
#   VLLM_TEST_XPU_IMAGE=vllm-xpu:v0.36.0rc1-<sha8> \
#   VLLM_TEST_XPU_OUT=/root/vllm-xpu-legs/p2-graph-replay \
#   VLLM_TEST_XPU_REFERENCE_CONTAINER=<container> \
#   VLLM_TEST_XPU_REFERENCE_MODEL=<served model id> \
#   VLLM_TEST_XPU_RESTORE='<the host's clean restore command>' \
#   setsid nohup bash tools/vllm-xpu/run_graph_replay_probe.sh \
#       > /root/vllm-xpu-legs/p2-graph-replay.log 2>&1 < /dev/null &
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
#   PROBE_TIMEOUT        default 1200: seconds allowed to the probe; a run
#                        past it is the bounded verdict, never a wait.
#   POLL_INTERVAL        default 5: seconds between identity and quiesce
#                        polls; at least 1.
#   QUIESCE_TIMEOUT      default 120: seconds to wait for both cards to
#                        free their memory before the probe.
#   MEM_FREE_MIB         default 2000: a card is free below this, in MiB.
#   SETTLE               default 60: seconds to settle after a clean stop.
#   SETTLE_KILL          default 240: seconds to settle after a forced
#                        stop or a probe that exited by itself.
#   GEN_TIMEOUT          default 300: seconds allowed to the reference
#                        engine's generation at close.
#   GRAPH_DEVICE         default 0: the card the probe measures.
#   GRAPH_NODES          default "1 10 50 135 400 1000 6000": the ladder's
#                        node counts.
#   GRAPH_ITERS          default 200: timed repetitions per ladder cell.
#   GRAPH_INFLIGHT_NODES default 20000: the inflight cells' chain length.
#   GRAPH_TRIALS         default 3: timed trials of each inflight cell.
#
# Output: verdict lines only, one per check (<CHECK>_OK or <CHECK>: FAIL)
# plus the informational GRAPH_REPLAY_ lines, and a final RUNNER_SUMMARY
# line; timings, identifiers, and logs go to the leg directory so that two
# runs over the same stubs print the same bytes. The leg directory holds
# the preflight census, the graph-probe directory (the container line, the
# probe log, the record, the status), the quiesce log, and the close.
#
# Exit: 0 every check green; 1 a check red; 2 the reference engine was
# not restored at close; 3 refused before the device was touched.

set -uo pipefail

TOOLS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROBE=$TOOLS_DIR/xpu_graph_replay_probe.py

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
GRAPH_DEVICE=${VLLM_TEST_XPU_GRAPH_DEVICE:-0}
GRAPH_NODES_SPEC=${VLLM_TEST_XPU_GRAPH_NODES:-"1 10 50 135 400 1000 6000"}
GRAPH_ITERS=${VLLM_TEST_XPU_GRAPH_ITERS:-200}
GRAPH_INFLIGHT_NODES=${VLLM_TEST_XPU_GRAPH_INFLIGHT_NODES:-20000}
GRAPH_TRIALS=${VLLM_TEST_XPU_GRAPH_TRIALS:-3}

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
PROBE_CONTAINER=vllm-xpu-graph-probe

OK=0
FAIL=0
PREFLIGHT_PASSED=0
RESTORED=0
RESTORE_FAILED=0
KERNEL_BEFORE=na
KERNEL_STAMP=na
NEXT_SETTLE=$SETTLE
GRAPH_NODES=()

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
  local s n_gpu id
  [ -n "$IMAGE" ] || refuse VLLM_TEST_XPU_IMAGE_unset
  [ -n "$OUT" ] || refuse VLLM_TEST_XPU_OUT_unset
  [ -n "$REFERENCE_CONTAINER" ] || refuse VLLM_TEST_XPU_REFERENCE_CONTAINER_unset
  [ -n "$REFERENCE_MODEL" ] || refuse VLLM_TEST_XPU_REFERENCE_MODEL_unset
  [ -n "$RESTORE" ] || refuse VLLM_TEST_XPU_RESTORE_unset
  for s in "$PORT" "$POLL_INTERVAL" "$QUIESCE_TIMEOUT" "$MEM_FREE_MIB" "$SETTLE" "$SETTLE_KILL" "$GEN_TIMEOUT" "$PROBE_TIMEOUT" "$GRAPH_DEVICE" "$GRAPH_ITERS" "$GRAPH_INFLIGHT_NODES" "$GRAPH_TRIALS"; do
    is_uint "$s" || refuse "not_a_number_$s"
  done
  [ "$POLL_INTERVAL" -ge 1 ] || refuse "POLL_INTERVAL_$POLL_INTERVAL"
  [ -f "$PROBE" ] || refuse graph_probe_absent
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
  read -r -a GRAPH_NODES <<< "$GRAPH_NODES_SPEC"
  [ "${#GRAPH_NODES[@]}" -gt 0 ] || refuse no_graph_nodes
  for s in "${GRAPH_NODES[@]}"; do
    is_uint "$s" || refuse "graph_node_$s"
    [ "$s" -ge 1 ] || refuse "graph_node_$s"
  done
  for s in "$GRAPH_ITERS" "$GRAPH_INFLIGHT_NODES" "$GRAPH_TRIALS"; do
    [ "$s" -ge 1 ] || refuse "graph_knob_$s"
  done
  [ "$GRAPH_DEVICE" -lt "$n_gpu" ] || refuse "graph_device_$GRAPH_DEVICE"
  if dmesg > "$OUT/preflight/dmesg_before.txt" 2>/dev/null; then
    KERNEL_BEFORE=$(grep -c -E "$KERNEL_EVENT_RE" "$OUT/preflight/dmesg_before.txt" || true)
    KERNEL_STAMP=$(kernel_last_stamp "$OUT/preflight/dmesg_before.txt")
  fi
  df -h "$OUT" > "$OUT/preflight/disk.txt" 2>&1
  PREFLIGHT_PASSED=1
  stamp "preflight done"
  pass PREFLIGHT
}

# Two numbers are the same number: the stdout lines are read as text and
# the record as JSON, and the two readers print a float differently.
same_number() {
  [ -n "${1:-}" ] && [ -n "${2:-}" ] && awk -v a="$1" -v b="$2" 'BEGIN { exit (a + 0 == b + 0) ? 0 : 1 }'
}

# The value of <key>=<number> on the first line of a file matching <pattern>.
line_value() {  # line_value <pattern> <file> <key>
  grep -E "$1" "$2" 2>/dev/null | head -1 | sed -E "s/.*[[:space:]]$3=([0-9.]+).*/\1/"
}

# The probe inside the image under test, under a bound: a run that never
# returns is the bounded verdict, never a wait. The record is read twice:
# once as JSON (every cell the probe documents must be present) and once
# as the stdout lines (each carries the record's own median). The
# classification of the in-flight launch is printed as information.
run_probe() {
  local dir=$OUT/graph-probe rc s path v lv ordered missing=0 n_keys=0 drift=0 want=0
  local drain launch same shared separate ratio class record
  local cmd=()
  mkdir -p "$dir"
  record=$dir/xpu_graph_replay_probe.json
  cmd=(docker run --rm --name "$PROBE_CONTAINER" "${PROBE_FLAGS[@]}" --volume "$TOOLS_DIR:/probe:ro" --volume "$dir:/out" --entrypoint python3 "$IMAGE" /probe/xpu_graph_replay_probe.py --device "$GRAPH_DEVICE" --nodes "${GRAPH_NODES[@]}" --iters "$GRAPH_ITERS" --inflight-nodes "$GRAPH_INFLIGHT_NODES" --trials "$GRAPH_TRIALS" --out /out/xpu_graph_replay_probe.json)
  printf '%q ' "${cmd[@]}" > "$dir/docker_run.txt"
  printf '\n' >> "$dir/docker_run.txt"
  remove_container "$PROBE_CONTAINER"
  if ! quiesce graph-probe "$NEXT_SETTLE"; then
    red QUIESCE_GRAPH_PROBE timeout
    return 1
  fi
  pass QUIESCE_GRAPH_PROBE
  stamp "graph probe start"
  timeout "$PROBE_TIMEOUT" "${cmd[@]}" > "$dir/probe.log" 2>&1
  rc=$?
  printf '%s\n' "$rc" > "$dir/rc.txt"
  remove_container "$PROBE_CONTAINER"
  stamp "graph probe rc=$rc"
  if [ "$rc" -ne 0 ]; then
    red GRAPH_PROBE "rc=$rc"
    NEXT_SETTLE=$SETTLE_KILL
    return 1
  fi
  if ! grep -q '^GRAPH_REPLAY_PROBE_DONE$' "$dir/probe.log"; then
    red GRAPH_PROBE no_end_marker
    NEXT_SETTLE=$SETTLE_KILL
    return 1
  fi
  if [ ! -s "$record" ]; then
    red GRAPH_PROBE no_record
    NEXT_SETTLE=$SETTLE_KILL
    return 1
  fi
  pass GRAPH_PROBE "rc=0 nodes=${#GRAPH_NODES[@]}"
  # The record's cells, read with jq: one test per documented key. The
  # test is against null, so a false cell is a present cell.
  for path in .census.torch .census.git_version .census.build .census.device .census.xpu_graph_source_file .census.capture_warnings \
    .params.nodes .params.iters .params.inflight_nodes .ladder .inflight \
    .inflight.drain_wall_us .inflight.empty_launch_us .inflight.samegraph_inflight_median_us \
    .inflight.shared_pool_alt_median_us .inflight.separate_pool_alt_median_us .inflight.samegraph_inflight_ordered; do
    want=$((want + 1))
    jq -e "($path) != null" "$record" >/dev/null 2>&1 && n_keys=$((n_keys + 1)) || missing=$((missing + 1))
  done
  for s in "${GRAPH_NODES[@]}"; do
    for path in capture_ms first_replay_wall_us replay_host_us.median replay_wall_us.median eager_host_us.median eager_wall_us.median iters; do
      want=$((want + 1))
      jq -e "(.ladder[\"$s\"].$path) != null" "$record" >/dev/null 2>&1 && n_keys=$((n_keys + 1)) || missing=$((missing + 1))
    done
  done
  if [ "$missing" -eq 0 ] && [ "$n_keys" -eq "$want" ]; then
    pass GRAPH_PROBE_RECORD "keys=$n_keys"
  else
    red GRAPH_PROBE_RECORD "missing=$missing of $want"
  fi
  # The second reader: every ladder line and the inflight line carry the
  # record's own medians.
  for s in "${GRAPH_NODES[@]}"; do
    v=$(jq -r ".ladder[\"$s\"].replay_host_us.median" "$record" 2>/dev/null)
    lv=$(line_value "^GRAPH_REPLAY_PROBE_LADDER nodes=$s " "$dir/probe.log" replay_host_us)
    same_number "$lv" "$v" || drift=$((drift + 1))
  done
  for key in samegraph_inflight shared_pool_alt separate_pool_alt; do
    v=$(jq -r ".inflight.${key}_median_us" "$record" 2>/dev/null)
    lv=$(line_value "^GRAPH_REPLAY_PROBE_INFLIGHT " "$dir/probe.log" "${key}_us")
    same_number "$lv" "$v" || drift=$((drift + 1))
  done
  if [ "$drift" -eq 0 ]; then
    pass GRAPH_PROBE_LINES "ladder=${#GRAPH_NODES[@]} inflight=1"
  else
    red GRAPH_PROBE_LINES "drift=$drift"
  fi
  # The measurement itself, as information.
  drain=$(jq -r '.inflight.drain_wall_us' "$record" 2>/dev/null)
  launch=$(jq -r '.inflight.empty_launch_us' "$record" 2>/dev/null)
  same=$(jq -r '.inflight.samegraph_inflight_median_us' "$record" 2>/dev/null)
  shared=$(jq -r '.inflight.shared_pool_alt_median_us' "$record" 2>/dev/null)
  separate=$(jq -r '.inflight.separate_pool_alt_median_us' "$record" 2>/dev/null)
  ordered=$(jq -r '.inflight.samegraph_inflight_ordered' "$record" 2>/dev/null)
  ratio=$(awk -v a="${same:-0}" -v b="${drain:-0}" 'BEGIN { if (b + 0 <= 0) print "na"; else printf "%.4f", (a + 0) / (b + 0) }')
  class=$(awk -v a="${same:-0}" -v b="${drain:-0}" -v e="${launch:-0}" 'BEGIN {
    if (b + 0 <= 0 || b + 0 < 10 * (e + 0)) print "inconclusive"
    else if (a + 0 >= 0.1 * (b + 0)) print "blocks"
    else if (a + 0 <= 0.01 * (b + 0)) print "returns"
    else print "inconclusive" }')
  echo "GRAPH_REPLAY_INFLIGHT samegraph_inflight_us=${same:-na} shared_pool_alt_us=${shared:-na} separate_pool_alt_us=${separate:-na} drain_wall_us=${drain:-na} empty_launch_us=${launch:-na} ratio=$ratio ordered=${ordered:-na}"
  echo "GRAPH_REPLAY_CLASS same_exec_in_flight=$class"
  v=$(jq -r '.census.torch + " git=" + (.census.git_version[0:12]) + " capture_warnings=" + (.census.capture_warnings | length | tostring)' "$record" 2>/dev/null)
  echo "GRAPH_REPLAY_TORCH ${v:-na}"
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
