#!/bin/bash
# tools/vllm-xpu/run_graph_replay_probe_twin.sh -- whole-runner twin of
# run_graph_replay_probe.sh.
#
# Runs the real P2 graph-replay runner end to end on this machine, over
# stubs of the things it touches outside its leg directory: the container
# runtime (which answers the toolchain listing and runs the stub probe,
# writing a canned record and canned lines into the leg directory), the
# HTTP client (which answers as the reference engine), the device monitor,
# the kernel log, and the restore command. The stubs are built at run time
# from the fragments below, live on PATH ahead of the real tools, and keep
# their state in the scratch directory. Every check of the runner is
# exercised clean and with the one defect it exists for; its exit status is
# checked each time. The scratch directory is removed on exit; nothing here
# touches this repository's files, a container, or a device.
#
#   tools/vllm-xpu/run_graph_replay_probe_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one check
# missing, to show that the twin sees the defect); the default is the
# repository's own tools/vllm-xpu/run_graph_replay_probe.sh. The probe the
# runner mounts is the repository's xpu_graph_replay_probe.py; the stub
# runtime answers for it with a canned record.
#
# Arms (each on a fresh state and a fresh leg directory; the waits are zero
# so the only sleep is the one-second bound of a probe that never returns;
# a knob is a file in the stubs' state, named in the arm):
#   POS_GREEN          the probe runs to its end marker, the record holds
#                      every key, the lines carry the record's numbers: the
#                      exact bytes; the container line and the record file
#   POS_DETERMINISTIC  a second POS_GREEN run prints the same bytes
#   POS_CLASS_BLOCKS   (POS_GREEN) a second launch onto the same executable
#                      that costs the drain is classified blocks
#   POS_CLASS_RETURNS  a second launch that costs microseconds is
#                      classified returns; the leg stays green
#   POS_CLASS_SHORT    a drain shorter than ten empty launches is
#                      classified inconclusive
#   POS_CLASS_MID      a cost between the bands is classified inconclusive
#   POS_CLASS_UNORDERED two in-flight replays out of order: recorded, green
#   POS_KERNEL_REBOOT_CLEAN a reboot into a clean ring: a green window with
#                      reboot=1 on its line
#   NEG_IMAGE_UNSET    a required input missing: refused, device untouched
#   NEG_OUT_NOT_EMPTY  the leg directory holds a file
#   NEG_PROBE_ABSENT   the probe file is absent beside the runner
#   NEG_IMAGE_MISSING  the image is absent
#   NEG_GPU_COUNT      one card
#   NEG_GRAPH_NODES    a node count that is not a whole number
#   NEG_GRAPH_NODES_ZERO a node count of zero
#   NEG_GRAPH_NODES_EMPTY no node counts at all
#   NEG_GRAPH_DEVICE   a card index the host does not have
#   NEG_FORK_RUNNING   a fork container is already running
#   NEG_REFERENCE_DOWN the reference engine is not running
#   NEG_REFERENCE_ID   the reference names another model
#   NEG_REF_STOP_FAIL  the reference engine does not stop
#   NEG_QUIESCE_STUCK  a card never frees its memory
#   NEG_MEM_UNREADABLE the monitor's memory read fails (never read as zero)
#   NEG_PROBE_FAIL     the probe exits non-zero
#   NEG_PROBE_HANG     the probe never returns (the bound fires)
#   NEG_PROBE_NO_MARKER the probe exits 0 without its end marker
#   NEG_PROBE_NO_RECORD the end marker without a record
#   NEG_PROBE_BAD_RECORD the record is not JSON
#   NEG_PROBE_MISSING_KEY a record without one ladder cell's eager wall
#   NEG_PROBE_LINE_DRIFT a stdout line carrying another number than the record
#   NEG_KERNEL_DELTA   a GPU fault in the kernel log during the leg
#   NEG_DMESG_UNREADABLE the kernel log cannot be read
#   NEG_KERNEL_RESET   a reset stamped after the preflight's last line
#   NEG_KERNEL_WRAP    the buffer wraps inside the leg; the count is blind
#   NEG_KERNEL_REBOOT  the end stamp older than the start
#   NEG_KERNEL_CLOSE_UNREADABLE the close's read of the kernel log fails
#   NEG_TOOLCHAIN      the toolchain listing fails
#   NEG_RESTORE_FAIL   the restore command fails
#   NEG_RESTORE_ID     the restore returns 0 but the identity is absent
#   NEG_REF_GEN_EMPTY  the restored reference answers an empty generation
#   DEFECT_NO_MARKER   a copy of the runner whose end-marker check never
#                      fires passes the marker-less probe
#   DEFECT_NO_KEYS     a copy of the runner whose key census cannot count
#                      a missing key passes the key-less record
#   DEFECT_NO_LINES    a copy of the runner without the second reader passes
#                      the drifting line
#   DEFECT_KERNEL_COUNT a copy of the runner whose window is the count's
#                      delta passes the wrapped buffer's new reset as none
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of
# a green run is deterministic, so two runs are compared byte for byte
# before the runner or this twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/run_graph_replay_probe.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
[ -f "$SCRIPT" ] || {
  echo "SCRIPT: FAIL -- $SCRIPT not found"
  exit 2
}
[ -f tools/vllm-xpu/xpu_graph_replay_probe.py ] || {
  echo "SCRIPT: FAIL -- tools/vllm-xpu/xpu_graph_replay_probe.py not found"
  exit 2
}
# The runner resolves the probe in its own directory, so the script under
# test must sit beside one (the repository's own does).
[ -f "$(dirname "$SCRIPT")/xpu_graph_replay_probe.py" ] || {
  echo "SCRIPT: FAIL -- no xpu_graph_replay_probe.py beside $SCRIPT"
  exit 2
}
command -v jq >/dev/null 2>&1 || {
  echo "TWIN: FAIL -- jq is needed"
  exit 2
}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
BIN=$WORK/bin
ST=$WORK/state
LEGS=$WORK/legs
mkdir -p "$BIN" "$LEGS"
export STUB_STATE=$ST
EXTRA_ENV=()
ok=0
bad=0

write_stubs() {  # the stubs, on PATH ahead of the real tools
  cat >"$BIN/docker" <<'EOF'
#!/bin/bash
# stub container runtime; state in $STUB_STATE
set -uo pipefail
ST=${STUB_STATE:?}
cmd=${1:-}
shift || true
resolve() {  # a container id or name to its posture name, or itself
  local n
  n=$(cat "$ST/idmap.$1" 2>/dev/null) || true
  echo "${n:-$1}"
}
busy() {  # an engine holds the device: the reference, a fork container, the probe
  [ -e "$ST/reference_up" ] || ls "$ST"/container.* >/dev/null 2>&1 || [ -e "$ST/probe_running" ]
}
mounted() {  # a path is under a mount's container side (the second field of host:container[:mode])
  local m target
  for m in "${mounts[@]}"; do
    target=${m#*:}; target=${target%%:*}
    case "$1" in "$target" | "$target"/*) return 0 ;; esac
  done
  return 1
}
case "$cmd" in
  version) echo "27.0.0-stub" ;;
  image)
    if [ -e "$ST/image_missing" ]; then echo "Error: No such image: $1" >&2; exit 1; fi
    echo "sha256:stub 2026-01-01T00:00:00Z 123456789"
    ;;
  run)
    name='' entry='' image_seen=0 model=''
    out=''
    probe_args=() mounts=()
    while [ $# -gt 0 ]; do
      case "$1" in
        --name | --volume | -v | --env | -e | --publish | -p | --entrypoint | --network | --log-driver | --device)
          case "$1" in --entrypoint) entry=$2 ;; --name) name=$2 ;; --volume | -v) mounts+=("$2") ;; esac
          shift 2
          ;;
        --detach | -d | --rm | --privileged | --ipc=* | --network=* | --shm-size=*) shift ;;
        *)
          if [ "$image_seen" = 0 ]; then image_seen=1; shift
          else probe_args+=("$1"); shift; fi
          ;;
      esac
    done
    model=${probe_args[0]:-}
    if [ "$entry" = uv ]; then
      if [ -e "$ST/toolchain_fail" ]; then exit 1; fi
      printf 'torch 2.15.0\ntriton 3.9.0+xpu\nvllm 0.36.0rc1\n'
      exit 0
    fi
    if [ "$entry" = python3 ]; then
      # the stub probe: a canned record into the host directory the runner
      # mounted at /out, and the canned lines; the knobs are the probe's
      # failure modes, and the kernel-log knobs fire here, where the leg's
      # one container runs
      touch "$ST/probe_running"
      if [ -e "$ST/graph_hang" ]; then sleep 30; fi
      record=''; prev=''
      for a in "${probe_args[@]}"; do
        if [ "$prev" = --out ]; then out=$a; fi
        prev=$a
      done
      for m in "${mounts[@]}"; do
        target=${m#*:}; target=${target%%:*}
        if [ "$target" = /out ]; then record="${m%%:*}${out#/out}"; fi
      done
      if [ -e "$ST/graph_fail" ]; then rm -f "$ST/probe_running"; exit 7; fi
      if [ -e "$ST/kern_delta" ]; then echo "Engine reset on stub card" >>"$ST/dmesg_lines"; fi
      if [ -e "$ST/kern_close" ] && [ ! -e "$ST/kern_close_done" ]; then cp "$ST/kern_close" "$ST/dmesg_lines"; touch "$ST/kern_close_done"; fi
      if [ -e "$ST/kern_close_unreadable" ]; then touch "$ST/dmesg_unreadable"; fi
      if [ ! -e "$ST/graph_no_record" ] && [ -n "$record" ]; then cat "$ST/graph_record" >"$record"; fi
      if [ -e "$ST/graph_bad_record" ] && [ -n "$record" ]; then echo 'not json' >"$record"; fi
      cat "$ST/graph_lines"
      if [ ! -e "$ST/graph_no_marker" ]; then echo "GRAPH_REPLAY_PROBE_DONE"; fi
      rm -f "$ST/probe_running"
      exit 0
    fi
    if busy; then      echo "docker: Error response from daemon: Bind for 0.0.0.0:8000 failed: port is already allocated" >&2
      exit 125
    fi
    if [ -e "$ST/run_fail" ] && grep -q "^${name#vllm-xpu-}$" "$ST/run_fail"; then
      echo "docker: Error response from daemon: driver failed programming external connectivity" >&2
      exit 125
    fi
    n=${name#vllm-xpu-}
    # the container's view: a model path no mount covers does not exist in
    # it, and the engine exits at once (the second host launch's bytes)
    if ! mounted "$model"; then
      echo "stub engine: $model is under no mount; exiting" >"$ST/canned/$n.log"
      touch "$ST/exited.$n"
      cid="c0ffee$(printf '%s' "$name" | cksum | cut -c1-8)"
      echo "$n" >"$ST/idmap.$cid"
      echo "$cid"
      exit 0
    fi
    touch "$ST/container.$n"
    echo "$model" >"$ST/served_model"
    echo "$n" >"$ST/last_container"
    if [ -e "$ST/kern_delta" ]; then echo "Engine reset on stub card" >>"$ST/dmesg_lines"; fi
    if [ -e "$ST/kern_close" ] && [ ! -e "$ST/kern_close_done" ]; then cp "$ST/kern_close" "$ST/dmesg_lines"; touch "$ST/kern_close_done"; fi
    if [ -e "$ST/kern_close_unreadable" ]; then touch "$ST/dmesg_unreadable"; fi
    cid="c0ffee$(printf '%s' "$name" | cksum | cut -c1-8)"
    echo "$n" >"$ST/idmap.$cid"
    if [ -e "$ST/exit_early" ] && grep -q "^$n$" "$ST/exit_early"; then
      rm -f "$ST/container.$n"
      touch "$ST/exited.$n"
    fi
    echo "$cid"
    ;;
  inspect)
    fmt=''; target=''
    for a in "$@"; do
      case "$a" in -f | --format) continue ;; esac
      if [ "${a#*\{}" != "$a" ]; then fmt=$a; else target=$a; fi
    done
    if [ "$target" = "$(cat "$ST/reference_name")" ]; then
      if [ -e "$ST/reference_up" ]; then echo "reference-image running 2026-01-01T00:00:00Z"
      else echo "reference-image exited 2026-01-01T00:00:00Z"; fi
      exit 0
    fi
    target=$(resolve "$target")
    if [ -e "$ST/container.$target" ]; then echo true; else echo false; fi
    ;;
  logs)
    target=$(resolve "${@: -1}")
    if [ -e "$ST/logs_fail" ] && grep -q "^$target$" "$ST/logs_fail"; then exit 1; fi
    if [ -e "$ST/canned/$target.log" ]; then cat "$ST/canned/$target.log"; else echo "stub serve log for $target"; fi
    ;;
  stop)
    # The runner stops by container id; the knob names the posture.
    target=$(resolve "${@: -1}")
    if [ -e "$ST/stop_fail" ] && grep -q "^$target$" "$ST/stop_fail"; then exit 1; fi
    if [ "$target" = "$(cat "$ST/reference_name")" ]; then rm -f "$ST/reference_up"; exit 0; fi
    target=${target#vllm-xpu-}
    rm -f "$ST/container.$target"
    ;;
  rm)
    for target in "$@"; do
      [ "$target" = -f ] && continue
      if [ "$target" = "$(cat "$ST/reference_name")" ]; then continue; fi
      target=$(resolve "$target")
      target=${target#vllm-xpu-}
      [ "$target" = graph-probe ] && rm -f "$ST/probe_running"
      rm -f "$ST/container.$target" "$ST/exited.$target"
    done
    ;;
  ps)
    all=0
    names_only=0
    for a in "$@"; do
      [ "$a" = -a ] && all=1
      [ "$a" = "{{.Names}}" ] && names_only=1
    done
    for f in "$ST"/container.*; do
      [ -e "$f" ] || continue
      n=${f##*/container.}
      if [ "$names_only" = 1 ]; then echo "vllm-xpu-$n"; else echo "id$vllm-xpu-$n vllm-xpu-$n Up"; fi
    done
    if [ "$all" = 1 ]; then
      for f in "$ST"/exited.*; do
        [ -e "$f" ] || continue
        n=${f##*/exited.}
        if [ "$names_only" = 1 ]; then echo "vllm-xpu-$n"; else echo "id$vllm-xpu-$n vllm-xpu-$n Exited"; fi
      done
    fi
    ;;
  *) echo "stub docker: unknown command $cmd" >&2; exit 1 ;;
esac
EOF
  cat >"$BIN/curl" <<'EOF'
#!/bin/bash
# stub HTTP client: the engine on the port answers, or nothing does
set -uo pipefail
ST=${STUB_STATE:?}
out=''; url=''; wfmt=''
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out=$2; shift 2 ;;
    -m | -H | -d) shift 2 ;;
    -w) wfmt=$2; shift 2 ;;
    -s) shift ;;
    *) url=$1; shift ;;
  esac
done
current=$(cat "$ST/last_container" 2>/dev/null) || current=''
up=0
ls "$ST"/container.* >/dev/null 2>&1 && up=1
if [ "$up" = 1 ]; then model=$(cat "$ST/served_model")
elif [ -e "$ST/reference_up" ]; then model=$(cat "$ST/reference_model")
else model=''; fi
fail=0
case "$url" in
  */v1/models)
    if [ -z "$model" ]; then fail=1; fi
    if [ "$up" = 1 ] && grep -q "^$current$" "$ST/boot_fail" 2>/dev/null; then fail=1; fi
    if [ "$up" = 1 ] && grep -q "^$current$" "$ST/wrong_id" 2>/dev/null; then model=other-model; fi
    body=$(printf '{"object":"list","data":[{"id":"%s","max_model_len":32768}]}' "$model")
    ;;
  */v1/chat/completions)
    if [ -z "$model" ]; then fail=1
    elif { [ "$up" = 1 ] && grep -q "^$current$" "$ST/gen_fail" 2>/dev/null; } || { [ "$up" = 0 ] && [ -e "$ST/gen_fail_reference" ]; }; then
      body='{"choices":[{"message":{"content":"","reasoning_content":""}}],"usage":{"completion_tokens":0}}'
    elif [ "$up" = 1 ] && grep -q "^$current$" "$ST/gen_reasoning" 2>/dev/null; then
      body='{"choices":[{"message":{"content":null,"reasoning":"2, 3, 5 done."}}],"usage":{"completion_tokens":8}}'
    else body='{"choices":[{"message":{"content":"2, 3, 5 done.","reasoning_content":""}}],"usage":{"completion_tokens":8}}'; fi
    ;;
  */v1/completions)
    if [ -z "$model" ]; then fail=1
    elif { [ "$up" = 1 ] && grep -q "^$current$" "$ST/gen_fail" 2>/dev/null; } || { [ "$up" = 0 ] && [ -e "$ST/gen_fail_reference" ]; }; then
      body='{"choices":[{"text":""}],"usage":{"completion_tokens":0}}'
    else body='{"choices":[{"text":" Helsinki."}],"usage":{"completion_tokens":3}}'; fi
    ;;
  *) fail=1 ;;
esac
if [ "$fail" = 1 ]; then
  if [ -n "$out" ]; then : >"$out"; fi
  [ -n "$wfmt" ] && printf 000
  exit 7
fi
if [ -n "$out" ]; then printf '%s' "$body" >"$out"; else printf '%s' "$body"; fi
if [ -n "$wfmt" ]; then printf 200; fi
EOF
  cat >"$BIN/xpu-smi" <<'EOF'
#!/bin/bash
# stub device monitor: two cards, busy while an engine holds them
set -uo pipefail
ST=${STUB_STATE:?}
used=100
if [ -e "$ST/reference_up" ] || ls "$ST"/container.* >/dev/null 2>&1 || [ -e "$ST/probe_running" ] || [ -e "$ST/mem_stuck" ]; then used=32000; fi
case "${1:-}" in
  --query-gpu=*)
    echo "index, name, memory.used (MiB), memory.total (MiB)"
    echo "0, Stub Card, $used.4375, 32656"
    [ -e "$ST/gpu_count_1" ] || echo "1, Stub Card, $used.4375, 32656"
    ;;
  dump)
    # the host's real data line: nine fields, the fifth a fraction (43.08203125
    # for 43 MiB); an unreadable monitor prints nothing and fails
    [ -e "$ST/mem_unreadable" ] && exit 1
    dev=${3:-0}
    echo "Timestamp, DeviceId, utilization.memory (%), memory.total (MiB), memory.used (MiB), memory.free (MiB), memory.read.bandwidth (kB/s), memory.write.bandwidth (kB/s), memory.bandwidth.utilization (%)"
    echo "2026-01-01T00:00:00.000, $dev, 0.13, 32656, $used.08203125, 32612.91796875, 9199.945132755745, 4595.50648262987, 0.0022158093286430945"
    ;;
  *) echo "stub xpu-smi: unknown command" >&2; exit 1 ;;
esac
EOF
  cat >"$BIN/dmesg" <<'EOF'
#!/bin/bash
# stub kernel log
ST=${STUB_STATE:?}
[ -e "$ST/dmesg_unreadable" ] && exit 1
cat "$ST/dmesg_lines" 2>/dev/null
exit 0
EOF
  cat >"$BIN/restore" <<'EOF'
#!/bin/bash
# the host's clean restore command, as the twin writes it
ST=${STUB_STATE:?}
[ -e "$ST/restore_fail" ] && exit 1
[ -e "$ST/restore_no_identity" ] && exit 0
touch "$ST/reference_up"
exit 0
EOF
  chmod +x "$BIN"/*
}

# The stub probe's record and its lines, from one set of values: the two
# readers agree by construction, and an arm breaks one of them on purpose.
# The ladder's medians follow the node count; every value carries a
# fractional part, so the two readers print the same text as well.
canned_probe() {  # canned_probe <same> <shared> <separate> <drain> <launch> <ordered>
  local same=$1 shared=$2 separate=$3 drain=$4 launch=$5 ordered=$6 n rh wall
  {
    echo '{'
    echo ' "census": {'
    echo '  "build": ["stub build line"],'
    echo '  "capture_warnings": [],'
    echo '  "device": "stub device",'
    echo '  "device_count": 2,'
    echo '  "git_version": "0123456789abcdef0123",'
    echo '  "torch": "2.15.0+xpu",'
    echo '  "xpu_graph_replay_source": "bound",'
    echo '  "xpu_graph_source_file": "/stub/torch/xpu/graphs.py"'
    echo ' },'
    echo ' "inflight": {'
    echo "  \"drain_wall_us\": $drain,"
    echo '  "elements": 256,'
    echo "  \"empty_launch_us\": $launch,"
    echo '  "nodes": 20000,'
    echo "  \"samegraph_inflight_median_us\": $same,"
    echo "  \"samegraph_inflight_ordered\": $ordered,"
    echo "  \"samegraph_inflight_us\": [$same, $same, $same],"
    echo '  "samegraph_inflight_wall_us": [20000.5, 20000.5, 20000.5],'
    echo "  \"separate_pool_alt_median_us\": $separate,"
    echo "  \"separate_pool_alt_us\": [$separate, $separate, $separate],"
    echo "  \"shared_pool_alt_median_us\": $shared,"
    echo "  \"shared_pool_alt_us\": [$shared, $shared, $shared]"
    echo ' },'
    echo ' "ladder": {'
    for n in 1 10 50 135 400 1000 6000; do
      rh=$(awk -v n="$n" 'BEGIN { printf "%.1f", 7.5 + 0.002 * n }')
      wall=$(awk -v n="$n" 'BEGIN { printf "%.1f", 100.5 + n }')
      echo "  \"$n\": {"
      echo '   "capture_ms": 1.5,'
      echo '   "eager_host_us": {"median": 50.5, "min": 50.0, "n": 200, "ninth_decile": 51.5},'
      echo '   "eager_wall_us": {"median": 150.5, "min": 150.0, "n": 200, "ninth_decile": 151.5},'
      echo '   "first_replay_wall_us": 20.5,'
      echo '   "iters": 200,'
      echo "   \"replay_host_us\": {\"median\": $rh, \"min\": $rh, \"n\": 200, \"ninth_decile\": $rh},"
      echo "   \"replay_wall_us\": {\"median\": $wall, \"min\": $wall, \"n\": 200, \"ninth_decile\": $wall}"
      if [ "$n" = 6000 ]; then echo '  }'; else echo '  },'; fi
    done
    echo ' },'
    echo ' "params": {'
    echo '  "device": 0,'
    echo '  "inflight_elements": 256,'
    echo '  "inflight_nodes": 20000,'
    echo '  "iters": 200,'
    echo '  "large_above": 400,'
    echo '  "large_iters": 50,'
    echo '  "ladder_shape": [2048, 2048],'
    echo '  "nodes": [1, 10, 50, 135, 400, 1000, 6000],'
    echo '  "trials": 3,'
    echo '  "warmup": 3'
    echo ' },'
    echo ' "schema": 1'
    echo '}'
  } >"$ST/graph_record"
  {
    echo "GRAPH_REPLAY_PROBE torch=2.15.0+xpu git=0123456789ab devices=2"
    for n in 1 10 50 135 400 1000 6000; do
      rh=$(awk -v n="$n" 'BEGIN { printf "%.1f", 7.5 + 0.002 * n }')
      wall=$(awk -v n="$n" 'BEGIN { printf "%.1f", 100.5 + n }')
      echo "GRAPH_REPLAY_PROBE_LADDER nodes=$n capture_ms=1.5 first_replay_wall_us=20.5 replay_host_us=$rh replay_wall_us=$wall eager_host_us=50.5 eager_wall_us=150.5 iters=200"
    done
    echo "GRAPH_REPLAY_PROBE_INFLIGHT nodes=20000 drain_wall_us=$drain empty_launch_us=$launch samegraph_inflight_us=$same shared_pool_alt_us=$shared separate_pool_alt_us=$separate ordered=$ordered"
  } >"$ST/graph_lines"
}

mk_state() {  # a fresh state: the reference engine up, the canned probe, every knob cleared
  NO_IMAGE='' LEG_FILE='' GRAPH_DEVICE=0 GRAPH_NODES='' PROBE_TIMEOUT=1200
  EXTRA_ENV=()
  rm -rf "$ST"
  mkdir -p "$ST"
  touch "$ST/reference_up"
  echo reference-stub >"$ST/reference_name"
  echo "$1" >"$ST/reference_model"
  echo '[    1.000000] stub kernel: the buffer at the preflight' >"$ST/dmesg_lines"
  canned_probe 13960.5 10.5 9.5 13960.5 7.5 true
}

show_out() {  # the captured output, indented, under a failing arm's verdict line
  local l
  while IFS= read -r l; do
    echo "    | $l"
  done <<<"$OUT"
}

expect() {  # expect <label> <status> <line>...: the status matches; each fixed line is in $OUT; `!` must be absent from it; @file must exist in the stubs' state, @!file must not
  local label="$1" want="$2" line miss=0
  shift 2
  if [ "$RC" != "$want" ]; then
    echo "$label: FAIL -- exit $RC, expected $want"
    show_out
    bad=$((bad + 1))
    return
  fi
  for line in "$@"; do
    if [ "${line#@}" != "$line" ] || [ "${line#@!}" != "$line" ]; then
      if [ "${line#@!}" != "$line" ]; then
        line=${line#@!}
        if [ -e "$ST/$line" ]; then echo "$label: FAIL -- state must not hold: $line"; miss=1; fi
      else
        line=${line#@}
        if [ ! -e "$ST/$line" ]; then echo "$label: FAIL -- state lacks: $line"; miss=1; fi
      fi
    elif [ "${line#!}" != "$line" ]; then
      line="${line#!}"
      if grep -qF -- "$line" <<<"$OUT"; then
        echo "$label: FAIL -- output must not contain: $line"
        miss=1
      fi
    elif ! grep -qF -- "$line" <<<"$OUT"; then
      echo "$label: FAIL -- output lacks: $line"
      show_out
      miss=1
    fi
  done
  if [ "$miss" -eq 0 ]; then
    echo "$label: _OK"
    ok=$((ok + 1))
  else
    bad=$((bad + 1))
  fi
}

expect_exact() {  # expect_exact <label> <status> <expected stdout>: the status and the whole stdout are exactly these
  local label=$1 want=$2 expected=$3
  if [ "$RC" != "$want" ] || [ "$OUT" != "$expected" ]; then
    echo "$label: FAIL -- exit $RC, expected $want; the stdout against the expectation:"
    diff <(printf '%s\n' "$expected") <(printf '%s\n' "$OUT") | sed 's/^/    | /'
    bad=$((bad + 1))
    return
  fi
  echo "$label: _OK"
  ok=$((ok + 1))
}

run() {  # run [name of a fresh leg directory]: the runner's output in $OUT, its status in $RC
  LEG="$LEGS/$1"
  rm -rf "$LEG"
  [ "${LEG_FILE:-}" = 1 ] && { mkdir -p "$LEG"; touch "$LEG/stale.txt"; }
  local env=(env PATH="$BIN:$PATH"
    VLLM_TEST_XPU_OUT="$LEG"
    VLLM_TEST_XPU_REFERENCE_CONTAINER=reference-stub
    VLLM_TEST_XPU_REFERENCE_MODEL=reference-model
    VLLM_TEST_XPU_RESTORE="bash $BIN/restore"
    VLLM_TEST_XPU_QUIESCE_TIMEOUT=0
    VLLM_TEST_XPU_SETTLE=0
    VLLM_TEST_XPU_SETTLE_KILL=0
    VLLM_TEST_XPU_PROBE_TIMEOUT="${PROBE_TIMEOUT:-1200}"
    VLLM_TEST_XPU_GRAPH_DEVICE="${GRAPH_DEVICE:-0}"
    VLLM_TEST_XPU_GRAPH_NODES="${GRAPH_NODES:-}"
    VLLM_TEST_XPU_GRAPH_ITERS="${GRAPH_ITERS:-200}"
    VLLM_TEST_XPU_GRAPH_INFLIGHT_NODES="${GRAPH_INFLIGHT_NODES:-20000}"
    VLLM_TEST_XPU_GRAPH_TRIALS="${GRAPH_TRIALS:-3}")
  [ "${NO_IMAGE:-}" = 1 ] || env+=(VLLM_TEST_XPU_IMAGE=twin-image:stub)
  env+=("${EXTRA_ENV[@]}" "$SCRIPT")
  OUT=$("${env[@]}" 2>&1)
  RC=$?
}

# The setup: the stubs on PATH. The stubs must be the tools the runner
# finds: a real tool of the same name further on PATH would be driven
# instead, so each lookup is checked to resolve inside the scratch
# directory before the first arm.
write_stubs
stub_ok=1
for t in docker curl xpu-smi dmesg; do
  found=$(PATH="$BIN:$PATH" command -v "$t")
  if [ "$found" != "$BIN/$t" ]; then
    echo "STUBS_ON_PATH: FAIL -- $t resolves to ${found:-nothing}, not $BIN/$t"
    stub_ok=0
  fi
done
if [ "$stub_ok" = 1 ]; then echo "STUBS_ON_PATH: _OK"; ok=$((ok + 1)); else bad=$((bad + 1)); fi

# ---- the arms -----------------------------------------------------------------

REPO_RUNNER=$SCRIPT
TOOLS_DIR_RO=$(cd "$(dirname "$REPO_RUNNER")" && pwd)
GRAPH_ITERS=200
GRAPH_INFLIGHT_NODES=20000
GRAPH_TRIALS=3

# The exact stdout of a green leg over the stubs: every verdict line and
# the informational lines, in the runner's order. Nothing a second run
# could print differently is on stdout; the timings, the container ids,
# and the logs are in the leg directory. The canned inflight cell is the
# predecessor's shape: the second launch onto the same executable costs the
# drain itself (blocks).
GREEN_EXPECTED=$(cat <<EOF
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
QUIESCE_GRAPH_PROBE_OK
GRAPH_PROBE_OK rc=0 nodes=7
GRAPH_PROBE_RECORD_OK keys=66
GRAPH_PROBE_LINES_OK ladder=7 inflight=1
GRAPH_REPLAY_INFLIGHT samegraph_inflight_us=13960.5 shared_pool_alt_us=10.5 separate_pool_alt_us=9.5 drain_wall_us=13960.5 empty_launch_us=7.5 ratio=1.0000 ordered=true
GRAPH_REPLAY_CLASS same_exec_in_flight=blocks
GRAPH_REPLAY_TORCH 2.15.0+xpu git=0123456789ab capture_warnings=0
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=12 fail=0
EOF
)

echo "== POS_GREEN: the whole runner, clean"
mk_state reference-model
run green
expect_exact POS_GREEN 0 "$GREEN_EXPECTED"
expect POS_GREEN_STATE 0 '@reference_up' '@!probe_running' '@!container.leftover'
# the container line mounts the tools read-only and the leg's probe
# directory read-write, names the python entrypoint, the probe, and the
# record under /out; the record in the leg directory is the stub's own
# bytes, and the probe log ends with its end marker
n_mounted=$(grep -l -F -- "--volume $TOOLS_DIR_RO:/probe:ro --volume $LEG/graph-probe:/out --entrypoint python3 twin-image:stub /probe/xpu_graph_replay_probe.py --device 0 --nodes 1 10 50 135 400 1000 6000 --iters 200 --inflight-nodes 20000 --trials 3 --out /out/xpu_graph_replay_probe.json" "$LEG/graph-probe/docker_run.txt" 2>/dev/null | wc -l)
if [ "$n_mounted" -eq 1 ] && cmp -s "$LEG/graph-probe/xpu_graph_replay_probe.json" "$ST/graph_record" \
  && [ "$(cat "$LEG/graph-probe/rc.txt")" = 0 ] && [ "$(tail -1 "$LEG/graph-probe/probe.log")" = GRAPH_REPLAY_PROBE_DONE ] \
  && [ "$(wc -l <"$LEG/runner_sha256.txt")" = 2 ]; then
  echo "POS_GREEN_LINE: _OK"
  ok=$((ok + 1))
else
  echo "POS_GREEN_LINE: FAIL -- the container line, the record, the status, the marker, or the hash list is not the stub's"
  bad=$((bad + 1))
fi

echo "== POS_DETERMINISTIC: a second run, the same bytes"
mk_state reference-model
run green_again
expect_exact POS_DETERMINISTIC 0 "$GREEN_EXPECTED"

echo "== POS_CLASS_RETURNS: a second launch that costs microseconds is returns"
mk_state reference-model
canned_probe 10.5 10.5 9.5 13960.5 7.5 true
run class_returns
expect POS_CLASS_RETURNS 0 'GRAPH_REPLAY_INFLIGHT samegraph_inflight_us=10.5 shared_pool_alt_us=10.5 separate_pool_alt_us=9.5 drain_wall_us=13960.5 empty_launch_us=7.5 ratio=0.0008 ordered=true' \
  'GRAPH_REPLAY_CLASS same_exec_in_flight=returns' 'GRAPH_PROBE_LINES_OK ladder=7 inflight=1' 'RUNNER_SUMMARY ok=12 fail=0'

echo "== POS_CLASS_SHORT: a drain shorter than ten empty launches is inconclusive"
mk_state reference-model
canned_probe 100.5 10.5 9.5 70.5 7.5 true
run class_short
expect POS_CLASS_SHORT 0 'GRAPH_REPLAY_INFLIGHT samegraph_inflight_us=100.5 shared_pool_alt_us=10.5 separate_pool_alt_us=9.5 drain_wall_us=70.5 empty_launch_us=7.5 ratio=1.4255 ordered=true' \
  'GRAPH_REPLAY_CLASS same_exec_in_flight=inconclusive' 'RUNNER_SUMMARY ok=12 fail=0'

echo "== POS_CLASS_MID: a cost between the bands is inconclusive"
mk_state reference-model
canned_probe 700.5 10.5 9.5 13960.5 7.5 true
run class_mid
expect POS_CLASS_MID 0 'GRAPH_REPLAY_INFLIGHT samegraph_inflight_us=700.5 shared_pool_alt_us=10.5 separate_pool_alt_us=9.5 drain_wall_us=13960.5 empty_launch_us=7.5 ratio=0.0502 ordered=true' \
  'GRAPH_REPLAY_CLASS same_exec_in_flight=inconclusive' 'RUNNER_SUMMARY ok=12 fail=0'

echo "== POS_CLASS_UNORDERED: two in-flight replays out of order are recorded, not gated"
mk_state reference-model
canned_probe 13960.5 10.5 9.5 13960.5 7.5 false
run class_unordered
expect POS_CLASS_UNORDERED 0 'GRAPH_REPLAY_INFLIGHT samegraph_inflight_us=13960.5 shared_pool_alt_us=10.5 separate_pool_alt_us=9.5 drain_wall_us=13960.5 empty_launch_us=7.5 ratio=1.0000 ordered=false' \
  'GRAPH_PROBE_RECORD_OK keys=66' 'GRAPH_REPLAY_CLASS same_exec_in_flight=blocks' 'RUNNER_SUMMARY ok=12 fail=0'

echo "== NEG_IMAGE_UNSET: a required input missing"
mk_state reference-model
NO_IMAGE=1
run image_unset
expect NEG_IMAGE_UNSET 3 'PREFLIGHT: FAIL VLLM_TEST_XPU_IMAGE_unset' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up' '@!probe_running'

echo "== NEG_OUT_NOT_EMPTY: the leg directory holds a file"
mk_state reference-model
LEG_FILE=1
run out_not_empty
expect NEG_OUT_NOT_EMPTY 3 'PREFLIGHT: FAIL OUT_not_empty' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_IMAGE_MISSING: the image is absent"
mk_state reference-model
touch "$ST/image_missing"
run image_missing
expect NEG_IMAGE_MISSING 3 'PREFLIGHT: FAIL image_absent' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_GPU_COUNT: one card"
mk_state reference-model
touch "$ST/gpu_count_1"
run gpu_count_1
expect NEG_GPU_COUNT 3 'PREFLIGHT: FAIL gpu_count_1' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_FORK_RUNNING: a fork container is already running"
mk_state reference-model
touch "$ST/container.leftover"
run fork_running
expect NEG_FORK_RUNNING 3 'PREFLIGHT: FAIL fork_container_running' 'RUNNER_SUMMARY ok=1 fail=1' '!PREFLIGHT_OK' '@reference_up' '@container.leftover'

echo "== NEG_REFERENCE_DOWN: the reference engine is not running"
mk_state reference-model
rm -f "$ST/reference_up"
run reference_down
expect NEG_REFERENCE_DOWN 3 'PREFLIGHT: FAIL reference_not_running' 'RUNNER_SUMMARY ok=1 fail=1' '!PREFLIGHT_OK'

echo "== NEG_REFERENCE_ID: the reference names another model"
mk_state other-model
run reference_id
expect NEG_REFERENCE_ID 3 'PREFLIGHT: FAIL reference_identity_got_other-model' 'RUNNER_SUMMARY ok=1 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_POLL_ZERO: a poll interval of zero"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_POLL_INTERVAL=0)
run poll_zero
expect NEG_POLL_ZERO 3 'PREFLIGHT: FAIL POLL_INTERVAL_0' 'RUNNER_SUMMARY ok=0 fail=1' '@reference_up'

echo "== NEG_PROBE_ABSENT: the probe file is absent beside the runner"
# the runner resolves the probe in its own directory: a copy alone in the
# scratch directory is refused before the device is touched
cp "$REPO_RUNNER" "$WORK/lone.sh"
mk_state reference-model
SCRIPT="$WORK/lone.sh"
run probe_absent
SCRIPT=$REPO_RUNNER
expect NEG_PROBE_ABSENT 3 'PREFLIGHT: FAIL graph_probe_absent' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_GRAPH_NODES: a node count that is not a whole number"
mk_state reference-model
GRAPH_NODES="1 10 fifty"
run graph_nodes_text
expect NEG_GRAPH_NODES 3 'PREFLIGHT: FAIL graph_node_fifty' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_GRAPH_NODES_ZERO: a node count of zero"
mk_state reference-model
GRAPH_NODES=0
run graph_nodes_zero
expect NEG_GRAPH_NODES_ZERO 3 'PREFLIGHT: FAIL graph_node_0' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_GRAPH_NODES_EMPTY: no node counts at all"
mk_state reference-model
GRAPH_NODES=' '
run graph_nodes_empty
expect NEG_GRAPH_NODES_EMPTY 3 'PREFLIGHT: FAIL no_graph_nodes' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_GRAPH_DEVICE: a card index the host does not have"
mk_state reference-model
GRAPH_DEVICE=2
run graph_device
expect NEG_GRAPH_DEVICE 3 'PREFLIGHT: FAIL graph_device_2' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_REF_STOP_FAIL: the reference engine does not stop"
mk_state reference-model
echo reference-stub >"$ST/stop_fail"
run ref_stop_fail
expect NEG_REF_STOP_FAIL 1 'REFERENCE_STOP: FAIL rc=1' "QUIESCE_GRAPH_PROBE: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=6 fail=3' '!GRAPH_REPLAY' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_QUIESCE_STUCK: a card never frees its memory"
mk_state reference-model
touch "$ST/mem_stuck"
run quiesce_stuck
expect NEG_QUIESCE_STUCK 1 "QUIESCE_GRAPH_PROBE: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=7 fail=2' '!GRAPH_REPLAY' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_MEM_UNREADABLE: the device monitor's memory read fails"
mk_state reference-model
touch "$ST/mem_unreadable"
run mem_unreadable
expect NEG_MEM_UNREADABLE 1 "QUIESCE_GRAPH_PROBE: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=7 fail=2' '!GRAPH_REPLAY' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_PROBE_FAIL: the probe exits non-zero"
mk_state reference-model
touch "$ST/graph_fail"
run probe_fail
expect NEG_PROBE_FAIL 1 'GRAPH_PROBE: FAIL rc=7' 'RUNNER_SUMMARY ok=9 fail=1' 'QUIESCE_GRAPH_PROBE_OK' '!GRAPH_PROBE_RECORD' '!GRAPH_REPLAY_CLASS' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK' '@!probe_running'

echo "== NEG_PROBE_HANG: the probe never returns (the bound fires)"
mk_state reference-model
touch "$ST/graph_hang"
PROBE_TIMEOUT=1
run probe_hang
expect NEG_PROBE_HANG 1 'GRAPH_PROBE: FAIL rc=124' 'RUNNER_SUMMARY ok=9 fail=1' 'QUIESCE_GRAPH_PROBE_OK' '!GRAPH_PROBE_RECORD' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1' '@!probe_running'

echo "== NEG_PROBE_NO_MARKER: the probe exits 0 without its end marker"
mk_state reference-model
touch "$ST/graph_no_marker"
run probe_no_marker
expect NEG_PROBE_NO_MARKER 1 'GRAPH_PROBE: FAIL no_end_marker' 'RUNNER_SUMMARY ok=9 fail=1' '!GRAPH_PROBE_RECORD' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_PROBE_NO_RECORD: the end marker without a record"
mk_state reference-model
touch "$ST/graph_no_record"
run probe_no_record
expect NEG_PROBE_NO_RECORD 1 'GRAPH_PROBE: FAIL no_record' 'RUNNER_SUMMARY ok=9 fail=1' '!GRAPH_PROBE_RECORD' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_PROBE_BAD_RECORD: the record is not JSON"
mk_state reference-model
touch "$ST/graph_bad_record"
run probe_bad_record
# the end marker is there, so the probe itself is green; both readers red,
# and the informational lines say na rather than a number
expect NEG_PROBE_BAD_RECORD 1 'GRAPH_PROBE_OK rc=0 nodes=7' 'GRAPH_PROBE_RECORD: FAIL missing=66 of 66' 'GRAPH_PROBE_LINES: FAIL drift=10' \
  'GRAPH_REPLAY_INFLIGHT samegraph_inflight_us=na shared_pool_alt_us=na separate_pool_alt_us=na drain_wall_us=na empty_launch_us=na ratio=na ordered=na' \
  'GRAPH_REPLAY_CLASS same_exec_in_flight=inconclusive' 'GRAPH_REPLAY_TORCH na' 'RUNNER_SUMMARY ok=10 fail=2' 'REFERENCE_RESTORED_OK'

echo "== NEG_PROBE_MISSING_KEY: a record without one ladder cell's eager wall"
mk_state reference-model
jq 'del(.ladder["135"].eager_wall_us)' "$ST/graph_record" >"$ST/graph_record.new" && mv "$ST/graph_record.new" "$ST/graph_record"
run probe_missing_key
# a key the second reader never reads: the census alone reds, the lines
# still carry the record's medians (the two readers are independent)
expect NEG_PROBE_MISSING_KEY 1 'GRAPH_PROBE_RECORD: FAIL missing=1 of 66' 'GRAPH_PROBE_LINES_OK ladder=7 inflight=1' 'RUNNER_SUMMARY ok=11 fail=1' 'REFERENCE_RESTORED_OK'

echo "== NEG_PROBE_LINE_DRIFT: a stdout line carrying another number than the record"
mk_state reference-model
sed -E 's/^(GRAPH_REPLAY_PROBE_LADDER nodes=400 .*replay_host_us=)[0-9.]+ /\1999.0 /' "$ST/graph_lines" >"$ST/graph_lines.new" && mv "$ST/graph_lines.new" "$ST/graph_lines"
run probe_line_drift
expect NEG_PROBE_LINE_DRIFT 1 'GRAPH_PROBE_RECORD_OK keys=66' 'GRAPH_PROBE_LINES: FAIL drift=1' 'RUNNER_SUMMARY ok=11 fail=1' 'REFERENCE_RESTORED_OK'

echo "== NEG_KERNEL_DELTA: a GPU fault in the kernel log during the leg"
mk_state reference-model
touch "$ST/kern_delta"
run kernel_delta
expect NEG_KERNEL_DELTA 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=1000000 end=1000000 reboot=0' 'RUNNER_SUMMARY ok=11 fail=1' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_DMESG_UNREADABLE: the kernel log cannot be read"
mk_state reference-model
touch "$ST/dmesg_unreadable"
run dmesg_unreadable
expect NEG_DMESG_UNREADABLE 1 'KERNEL_EVENTS: FAIL unreadable' 'RUNNER_SUMMARY ok=11 fail=1' 'REFERENCE_RESTORED_OK'

echo "== NEG_KERNEL_EMPTY: the buffer is empty at the preflight; the window is the whole buffer"
# the stubs hold no line before the leg; the hook's unstamped events are the
# whole buffer at the close, and the census counts them
mk_state reference-model
rm -f "$ST/dmesg_lines"
touch "$ST/kern_delta"
run kernel_empty
expect NEG_KERNEL_EMPTY 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=none end=none reboot=1' \
  'RUNNER_SUMMARY ok=11 fail=1' 'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_RESET: a reset stamped after the preflight's last line"
# the sixth leg's own bytes: the last line of the buffer at the preflight
# and the reset the count read as none
mk_state reference-model
echo '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
printf '%s\n' '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' \
  '[1376821.977322] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' > "$ST/kern_close"
run kernel_reset
expect NEG_KERNEL_RESET 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=1371459975095 end=1376821977322 reboot=0' \
  'RUNNER_SUMMARY ok=11 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_WRAP: the buffer wraps inside the leg; the count is blind, the stamp is not"
# an old reset ages out as the new one comes in: before=1 and after=1, a
# count window closes at delta=0 (the sixth leg's green), the stamped window
# holds the new line (as strings 10000000 would order before 3000000)
mk_state reference-model
printf '%s\n' '[    1.000000] stub kernel: the buffer at the preflight' \
  '[    2.000000] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' \
  '[    3.000000] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
printf '%s\n' '[    9.000000] docker0: port 3(vethcae6c49) entered blocking state' \
  '[   10.000000] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
run kernel_wrap
expect NEG_KERNEL_WRAP 1 'KERNEL_EVENTS: FAIL window=1 before=1 after=1 start=3000000 end=10000000 reboot=0' \
  'RUNNER_SUMMARY ok=11 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_REBOOT: the end stamp is older than the start; the whole buffer is the window"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
run kernel_reboot
expect NEG_KERNEL_REBOOT 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=5000000000 end=5000001 reboot=1' \
  'RUNNER_SUMMARY ok=11 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_CLOSE_UNREADABLE: the close's read of the kernel log fails"
mk_state reference-model
touch "$ST/kern_close_unreadable"
run kernel_close_unreadable
expect NEG_KERNEL_CLOSE_UNREADABLE 1 'KERNEL_EVENTS: FAIL after_unreadable before=0' 'RUNNER_SUMMARY ok=11 fail=1' \
  'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== POS_KERNEL_REBOOT_CLEAN: a reboot into a clean ring is a green window with reboot=1"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] Linux version 6.8.0-stub (gcc 13) #1 SMP' > "$ST/kern_close"
run kernel_reboot_clean
expect POS_KERNEL_REBOOT_CLEAN 0 'KERNEL_EVENTS_OK window=0 before=0 after=0 start=5000000000 end=5000001 reboot=1' 'RUNNER_SUMMARY ok=12 fail=0' 'REFERENCE_RESTORED_OK'

echo "== NEG_TOOLCHAIN: the toolchain listing fails"
mk_state reference-model
touch "$ST/toolchain_fail"
run toolchain
expect NEG_TOOLCHAIN 1 'TOOLCHAIN: FAIL' 'RUNNER_SUMMARY ok=12 fail=1' 'PREFLIGHT_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_RESTORE_FAIL: the restore command fails"
mk_state reference-model
touch "$ST/restore_fail"
run restore_fail
# The failed restore also withholds the reference generation: two green lines
# fewer than the healthy run.
expect NEG_RESTORE_FAIL 2 'REFERENCE_RESTORED: FAIL rc=1 id=none' 'RUNNER_SUMMARY ok=10 fail=1' '!REFERENCE_GENERATION' '@!reference_up'

echo "== NEG_RESTORE_ID: the restore returns 0 but the identity is absent"
mk_state reference-model
touch "$ST/restore_no_identity"
run restore_no_identity
expect NEG_RESTORE_ID 2 'REFERENCE_RESTORED: FAIL rc=0 id=none' 'RUNNER_SUMMARY ok=10 fail=1' '!REFERENCE_GENERATION'

echo "== NEG_REF_GEN_EMPTY: the restored reference answers an empty generation"
mk_state reference-model
touch "$ST/gen_fail_reference"
run ref_gen_empty
expect NEG_REF_GEN_EMPTY 1 'REFERENCE_GENERATION: FAIL empty_text tokens=0' 'RUNNER_SUMMARY ok=11 fail=1' 'REFERENCE_RESTORED_OK'

echo "== DEFECT_NO_MARKER: a runner whose end-marker check never fires is seen"
# The copy drops the negation of the marker test, so the check fires on a
# probe that DID end and never on one that did not; the count assertion
# pins the substitution to exactly one line. Under the marker-less probe
# the copy passes the probe green, where the committed runner reds.
# shellcheck disable=SC2016
sed -e "s/if ! grep -q '^GRAPH_REPLAY_PROBE_DONE/if grep -q '^GRAPH_REPLAY_PROBE_DONE/" "$REPO_RUNNER" >"$WORK/nomarker.sh"
n_marker=$(grep -c "^  if grep -q '^GRAPH_REPLAY_PROBE_DONE" "$WORK/nomarker.sh")
if cmp -s "$REPO_RUNNER" "$WORK/nomarker.sh" || [ "$n_marker" -ne 1 ]; then
  echo "DEFECT_NO_MARKER: FAIL -- the copy changed $n_marker lines, not 1"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/xpu_graph_replay_probe.py "$WORK/"
  mk_state reference-model
  touch "$ST/graph_no_marker"
  SCRIPT="$WORK/nomarker.sh"
  run no_marker
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_MARKER 0 'GRAPH_PROBE_OK rc=0 nodes=7' 'GRAPH_PROBE_RECORD_OK keys=66' 'GRAPH_PROBE_LINES_OK ladder=7 inflight=1' 'GRAPH_REPLAY_CLASS same_exec_in_flight=blocks' 'RUNNER_SUMMARY ok=12 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "== DEFECT_NO_KEYS: a runner whose key census cannot count a missing key is seen"
# The copy's census is satisfied by any present key: the count's guard is
# gone. Under the record without a key the second reader never reads the
# copy passes the census green, where the committed runner reds.
# shellcheck disable=SC2016
sed -e 's/^  if \[ "\$missing" -eq 0 \] && \[ "\$n_keys" -eq "\$want" \]; then$/  if [ "$missing" -ge 0 ]; then/' "$REPO_RUNNER" >"$WORK/nokeys.sh"
# shellcheck disable=SC2016
n_keys=$(grep -c '^  if \[ "\$missing" -ge 0 \]; then$' "$WORK/nokeys.sh")
if cmp -s "$REPO_RUNNER" "$WORK/nokeys.sh" || [ "$n_keys" -ne 1 ]; then
  echo "DEFECT_NO_KEYS: FAIL -- the copy changed $n_keys lines, not 1"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/xpu_graph_replay_probe.py "$WORK/"
  mk_state reference-model
  jq 'del(.ladder["135"].eager_wall_us)' "$ST/graph_record" >"$ST/graph_record.new" && mv "$ST/graph_record.new" "$ST/graph_record"
  SCRIPT="$WORK/nokeys.sh"
  run no_keys
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_KEYS 0 'GRAPH_PROBE_RECORD_OK keys=65' 'GRAPH_PROBE_LINES_OK ladder=7 inflight=1' 'RUNNER_SUMMARY ok=12 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "== DEFECT_NO_LINES: a runner without the second reader is seen"
# The copy's drift counter never counts: the two counters are gone (the
# ladder loop's and the inflight loop's; each covers its comparisons).
# Under the drifting line the copy passes the lines green, where the
# committed runner reds.
# shellcheck disable=SC2016
sed -e 's/|| drift=\$((drift + 1))$/|| true/' "$REPO_RUNNER" >"$WORK/nolines.sh"
# shellcheck disable=SC2016
n_drift=$(( $(grep -c 'drift=\$((drift + 1))' "$REPO_RUNNER") - $(grep -c 'drift=\$((drift + 1))' "$WORK/nolines.sh") ))
# shellcheck disable=SC2016
n_true=$(( $(grep -c '|| true$' "$WORK/nolines.sh") - $(grep -c '|| true$' "$REPO_RUNNER") ))
if cmp -s "$REPO_RUNNER" "$WORK/nolines.sh" || [ "$n_drift" -ne 2 ] || [ "$n_true" -ne 2 ]; then
  echo "DEFECT_NO_LINES: FAIL -- the copy removed $n_drift counters and added $n_true no-ops, not 2 and 2"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/xpu_graph_replay_probe.py "$WORK/"
  mk_state reference-model
  sed -E 's/^(GRAPH_REPLAY_PROBE_LADDER nodes=400 .*replay_host_us=)[0-9.]+ /\1999.0 /' "$ST/graph_lines" >"$ST/graph_lines.new" && mv "$ST/graph_lines.new" "$ST/graph_lines"
  SCRIPT="$WORK/nolines.sh"
  run no_lines
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_LINES 0 'GRAPH_PROBE_LINES_OK ladder=7 inflight=1' 'RUNNER_SUMMARY ok=12 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "== DEFECT_KERNEL_COUNT: a runner that counts the buffer instead of reading the window is seen"
# The copy restores the sixth leg's census: the window is the count's delta.
# Under the wrapped buffer's state the copy passes the new reset as none,
# where the committed runner reds (NEG_KERNEL_WRAP).
# shellcheck disable=SC2016
sed -e 's|^    window=.*kernel_events\.txt.*$|    window=$((after > KERNEL_BEFORE ? after - KERNEL_BEFORE : 0))|' "$REPO_RUNNER" >"$WORK/counting.sh"
# shellcheck disable=SC2016
n_counting=$(grep -c 'window=$((after > KERNEL_BEFORE' "$WORK/counting.sh")
if cmp -s "$REPO_RUNNER" "$WORK/counting.sh" || [ "$n_counting" -ne 1 ]; then
  echo "DEFECT_KERNEL_COUNT: FAIL -- the copy changed $n_counting lines, not 1"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/xpu_graph_replay_probe.py "$WORK/"
  mk_state reference-model
  printf '%s\n' '[    1.000000] stub kernel: the buffer at the preflight' \
    '[    2.000000] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' \
    '[    3.000000] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
  printf '%s\n' '[    9.000000] docker0: port 3(vethcae6c49) entered blocking state' \
    '[   10.000000] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
  SCRIPT="$WORK/counting.sh"
  run kernel_counting
  SCRIPT=$REPO_RUNNER
  expect DEFECT_KERNEL_COUNT 0 'KERNEL_EVENTS_OK window=0 before=1 after=1 start=3000000 end=10000000 reboot=0' 'RUNNER_SUMMARY ok=12 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
