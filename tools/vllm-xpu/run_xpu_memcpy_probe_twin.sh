#!/bin/bash
# tools/vllm-xpu/run_xpu_memcpy_probe_twin.sh -- whole-runner twin of
# run_xpu_memcpy_probe.sh.
#
# Runs the real P2 memcpy runner end to end on this machine, over stubs of
# the things it touches outside its leg directory: the container runtime
# (which answers the toolchain and package listings and runs the stub probe,
# building a canned record and canned lines from the cell list and the
# adapter variables the runner passed, one set per environment setting, into
# the leg directory), the HTTP client (which answers as the reference
# engine), the device monitor, the kernel log, and the restore command. The
# stubs are built at run time from the fragments below, live on PATH ahead
# of the real tools, and keep their state in the scratch directory. Every
# check of the runner is exercised clean and with the one defect it exists
# for; its exit status is checked each time. The scratch directory is
# removed on exit; nothing here touches this repository's files, a
# container, or a device.
#
#   tools/vllm-xpu/run_xpu_memcpy_probe_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one check
# missing, to show that the twin sees the defect); the default is the
# repository's own tools/vllm-xpu/run_xpu_memcpy_probe.sh. The probe the
# runner mounts is the repository's xpu_memcpy_probe.py; the stub runtime
# answers for it with a canned record.
#
# Arms (each on a fresh state and a fresh leg directory; the waits are zero
# so the only sleep is the one-second bound of a probe that never returns;
# a knob is a file in the stubs' state, named in the arm):
#   POS_GREEN          every probe runs to its end marker, every record
#                      holds every key, the lines carry the record's
#                      numbers: the exact bytes; each setting's container
#                      line carries its variables, its record is the
#                      stub's own bytes, and the image's package listing is
#                      in the leg directory
#   POS_DETERMINISTIC  a second POS_GREEN run prints the same bytes
#   POS_CLASS_RETURNS  h2d copies that cost microseconds are classified
#                      returns; the leg stays green
#   POS_CLASS_SHORT    a drain shorter than ten empty launches is
#                      classified inconclusive
#   POS_CLASS_MID      a cost between the bands is classified inconclusive
#   POS_CLASS_ABSENT   fewer sizes: the cells outside the record read
#                      absent; the keys and cells follow the arguments
#   POS_ENV_SINGLE     one setting: one cell's lines, its variable on its
#                      container line and in its census
#   POS_KERNEL_REBOOT_CLEAN a reboot into a clean ring: a green window with
#                      reboot=1 on its line
#   NEG_IMAGE_UNSET    a required input missing: refused, device untouched
#   NEG_OUT_NOT_EMPTY  the leg directory holds a file
#   NEG_PROBE_ABSENT   the probe file is absent beside the runner
#   NEG_IMAGE_MISSING  the image is absent
#   NEG_GPU_COUNT      one card
#   NEG_MEMCPY_SIZES   a size that is not a whole number
#   NEG_MEMCPY_SIZES_ODD a size that is not a multiple of eight
#   NEG_MEMCPY_SIZES_EMPTY no sizes at all
#   NEG_MEMCPY_ARMS_UNKNOWN a cell the probe's own bytes do not name
#   NEG_MEMCPY_ARMS_EMPTY no cells at all
#   NEG_MEMCPY_DEVICE  a card index the host does not have
#   NEG_ENV_SETTINGS_EMPTY no settings at all
#   NEG_ENV_SETTING_MALFORMED a setting without '='
#   NEG_ENV_LABEL_TWICE a label naming two settings (two directories)
#   NEG_ENV_VAR_LOWER  a variable that is not an upper-case environment name
#   NEG_FORK_RUNNING   a fork container is already running
#   NEG_REFERENCE_DOWN the reference engine is not running
#   NEG_REFERENCE_ID   the reference names another model
#   NEG_REF_STOP_FAIL  the reference engine does not stop
#   NEG_QUIESCE_STUCK  a card never frees its memory
#   NEG_MEM_UNREADABLE the monitor's memory read fails (never read as zero)
#   NEG_PROBE_FAIL     the first probe exits non-zero
#   NEG_PROBE_FAIL_CELL the third setting's probe exits non-zero: the loop
#                      stops there, the fourth never runs
#   NEG_PROBE_HANG     the probe never returns (the bound fires)
#   NEG_PROBE_NO_MARKER the probe exits 0 without its end marker
#   NEG_PROBE_NO_RECORD the end marker without a record
#   NEG_PROBE_BAD_RECORD the record is not JSON
#   NEG_PROBE_MISSING_KEY a record without one cell's busy minimum (a key
#                      the second reader never reads), in one setting only
#   NEG_PROBE_LINE_DRIFT a stdout line carrying another number than the
#                      record, in one setting only
#   NEG_KERNEL_DELTA   a GPU fault in the kernel log during the leg
#   NEG_DMESG_UNREADABLE the kernel log cannot be read
#   NEG_KERNEL_RESET   a reset stamped after the preflight's last line
#   NEG_KERNEL_WRAP    the buffer wraps inside the leg; the count is blind
#   NEG_KERNEL_REBOOT  the end stamp older than the start
#   NEG_KERNEL_CLOSE_UNREADABLE the close's read of the kernel log fails
#   NEG_TOOLCHAIN      the toolchain listing fails
#   NEG_IMAGE_PACKAGES the image's package listing fails
#   NEG_RESTORE_FAIL   the restore command fails
#   NEG_RESTORE_ID     the restore returns 0 but the identity is absent
#   NEG_REF_GEN_EMPTY  the restored reference answers an empty generation
#   DEFECT_NO_MARKER   a copy of the runner whose end-marker check never
#                      fires passes the marker-less probe
#   DEFECT_NO_KEYS     a copy of the runner whose key census cannot count
#                      a missing key passes the key-less record
#   DEFECT_NO_LINES    a copy of the runner without the second reader passes
#                      the drifting line
#   DEFECT_NO_ENV      a copy of the runner that drops the adapter variables
#                      from the container line passes the stub, and the
#                      container line shows it
#   DEFECT_KERNEL_COUNT a copy of the runner whose window is the count's
#                      delta passes the wrapped buffer's new reset as none
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of
# a green run is deterministic, so two runs are compared byte for byte
# before the runner or this twin are committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/run_xpu_memcpy_probe.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
[ -f "$SCRIPT" ] || {
  echo "SCRIPT: FAIL -- $SCRIPT not found"
  exit 2
}
[ -f tools/vllm-xpu/xpu_memcpy_probe.py ] || {
  echo "SCRIPT: FAIL -- tools/vllm-xpu/xpu_memcpy_probe.py not found"
  exit 2
}
# The runner resolves the probe in its own directory, so the script under
# test must sit beside one (the repository's own does).
[ -f "$(dirname "$SCRIPT")/xpu_memcpy_probe.py" ] || {
  echo "SCRIPT: FAIL -- no xpu_memcpy_probe.py beside $SCRIPT"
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
arm_busy() {  # a cell's canned busy median: the h2d cells follow the canned values, the rest are their own
  case "$1" in
    h2d_pinned | h2d_pinned_eager)
      if [ "$2" = 1048576 ]; then echo 26.5; elif [ "$1" = h2d_pinned ]; then echo "$3"; else echo "$4"; fi ;;
    h2d_pageable) echo 26010.5 ;;
    h2d_pinned_sync) echo 26011.5 ;;
    h2d_to) echo 26012.5 ;;
    d2d_uva_copy) echo 26013.5 ;;
    d2d_dev_copy) echo 27.5 ;;
    kernel_read_uva) echo 28.5 ;;
    kernel_read_dev) echo 29.5 ;;
    noncontig_d2d_uva) echo 26014.5 ;;
    noncontig_h2d) echo 26015.5 ;;
    *) echo 99.5 ;;
  esac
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
    probe_args=() mounts=() envs=()
    while [ $# -gt 0 ]; do
      case "$1" in
        --name | --volume | -v | --env | -e | --publish | -p | --entrypoint | --network | --log-driver | --device)
          case "$1" in --entrypoint) entry=$2 ;; --name) name=$2 ;; --volume | -v) mounts+=("$2") ;; --env | -e) envs+=("$2") ;; esac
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
    if [ "$entry" = dpkg ]; then
      if [ -e "$ST/packages_fail" ]; then exit 1; fi
      printf 'ii  intel-gpu-compute  1.17.39395+16-0  amd64  the stub compute bundle\nii  intel-opencl-icd  26.27.39122.14-1  amd64  the stub opencl runtime\n'
      exit 0
    fi
    if [ "$entry" = python3 ]; then
      # the stub probe: a record into the host directory the runner mounted
      # at /out (one per adapter environment setting, named by the
      # directory's own name), built from the cell list and the adapter
      # variables the runner passed and the canned values in the state; the
      # knobs are the probe's failure modes, and the kernel-log knobs fire
      # here, where the leg's containers run
      touch "$ST/probe_running"
      if [ -e "$ST/memcpy_hang" ]; then sleep 30; fi
      out=''; prev=''; label=unknown; sizes=() arms=() take=''
      for a in "${probe_args[@]}"; do
        if [ "$prev" = --out ]; then out=$a; fi
        case "$a" in
          --sizes) take=sizes ;;
          --arms) take=arms ;;
          --*) take='' ;;
          *) case "$take" in sizes) sizes+=("$a") ;; arms) arms+=("$a") ;; esac ;;
        esac
        prev=$a
      done
      for m in "${mounts[@]}"; do
        target=${m#*:}; target=${target%%:*}
        if [ "$target" = /out ]; then record="${m%%:*}${out#/out}"; label=${m%%:*}; label=${label##*/}; fi
      done
      if [ -e "$ST/memcpy_fail" ] || { [ -e "$ST/probe_fail_env" ] && grep -q -F -f "$ST/probe_fail_env" <<<"${envs[*]}"; }; then
        rm -f "$ST/probe_running"; exit 7
      fi
      if [ -e "$ST/kern_delta" ]; then echo "Engine reset on stub card" >>"$ST/dmesg_lines"; fi
      if [ -e "$ST/kern_close" ] && [ ! -e "$ST/kern_close_done" ]; then cp "$ST/kern_close" "$ST/dmesg_lines"; touch "$ST/kern_close_done"; fi
      if [ -e "$ST/kern_close_unreadable" ]; then touch "$ST/dmesg_unreadable"; fi
      # the census's adapter variables are the ones on this container line
      env_json='{'; sep=''
      for name in SYCL_PI_LEVEL_ZERO_USE_COPY_ENGINE SYCL_PI_LEVEL_ZERO_USE_IMMEDIATE_COMMANDLISTS TORCH_XPU_USE_COPY_ENGINE UR_L0_USE_COPY_ENGINE UR_L0_USE_IMMEDIATE_COMMANDLISTS; do
        value=unset
        for kv in "${envs[@]}"; do [ "${kv%%=*}" = "$name" ] && value=${kv#*=}; done
        env_json+="$sep\"$name\": \"$value\""; sep=', '
      done
      env_json+='}'
      busy=$(cat "$ST/canned_busy") ebusy=$(cat "$ST/canned_ebusy")
      drain=$(cat "$ST/canned_drain") edrain=$(cat "$ST/canned_edrain")
      launch=$(cat "$ST/canned_launch") elaunch=$(cat "$ST/canned_elaunch")
      wall=$(awk -v d="$drain" 'BEGIN { printf "%.1f", d + 150.5 }')
      last_arm=${arms[-1]} last_size=${sizes[-1]}
      {
        echo '{'
        echo ' "census": {'
        echo "  \"adapter_env\": $env_json,"
        echo '  "device": "stub device",'
        echo '  "device_count": 2,'
        echo '  "driver_version": "1.17.39395+16",'
        echo '  "git_version": "0123456789abcdef0123",'
        echo '  "platform_name": "stub platform",'
        echo '  "sycl_rt": "2026.1.2",'
        echo '  "torch": "2.15.0+xpu",'
        echo '  "ur_adapter": "2026.1.2",'
        echo '  "vllm_xpu_kernels": "0.1.18"'
        echo ' },'
        echo ' "cells": {'
        for a in "${arms[@]}"; do
          echo "  \"$a\": {"
          for s in "${sizes[@]}"; do
            b=$(arm_busy "$a" "$s" "$busy" "$ebusy")
            echo "   \"$s\": {"
            echo "    \"busy_us\": {\"median\": $b, \"min\": $b, \"n\": 20, \"ninth_decile\": $b},"
            echo "    \"busy_wall_us\": {\"median\": $wall, \"min\": $wall, \"n\": 20, \"ninth_decile\": $wall},"
            echo "    \"idle_us\": {\"median\": 10.5, \"min\": 10.5, \"n\": 20, \"ninth_decile\": 10.5}"
            if [ "$s" = "$last_size" ]; then echo '   }'; else echo '   },'; fi
          done
          if [ "$a" = "$last_arm" ]; then echo '  }'; else echo '  },'; fi
        done
        echo ' },'
        echo ' "facts": {'
        echo '  "overwrite_result": "original",'
        echo '  "record_stream": "supported",'
        echo '  "reuse_blocked_recorded": true,'
        echo '  "reuse_blocked_unrecorded": false,'
        echo '  "view_correct": true,'
        echo '  "view_make_us": 11.5,'
        echo '  "view_same_ptr": true'
        echo ' },'
        echo ' "holder": {'
        echo "  \"eager_drain_wall_us\": $edrain,"
        echo "  \"eager_empty_launch_us\": $elaunch,"
        echo "  \"graph_drain_wall_us\": $drain,"
        echo "  \"graph_empty_launch_us\": $launch"
        echo ' },'
        echo ' "params": {'
        echo "  \"arms\": [$(printf '"%s", ' "${arms[@]}" | sed 's/, $//')],"
        echo '  "device": 0,'
        echo '  "eager_holder": 150,'
        echo '  "eager_shape": [2048, 2048],'
        echo '  "holder_elements": 256,'
        echo '  "holder_nodes": 20000,'
        echo "  \"sizes\": [$(printf '"%s", ' "${sizes[@]}" | sed 's/, $//')],"
        echo '  "trials": 20,'
        echo '  "warmup": 2'
        echo ' },'
        echo ' "schema": 1'
        echo '}'
      } >"$ST/memcpy_written_$label"
      if [ -e "$ST/missing_key_$label" ]; then
        jq 'del(.cells["h2d_to"]["1024"].busy_us.min)' "$ST/memcpy_written_$label" >"$ST/memcpy_written_$label.new" && mv "$ST/memcpy_written_$label.new" "$ST/memcpy_written_$label"
      fi
      if [ ! -e "$ST/memcpy_no_record" ] && [ -n "$record" ]; then cp "$ST/memcpy_written_$label" "$record"; fi
      if [ -e "$ST/memcpy_bad_record" ] && [ -n "$record" ]; then echo 'not json' >"$record"; fi
      {
        echo "XPU_MEMCPY_PROBE torch=2.15.0+xpu git=0123456789ab devices=2 driver=1.17.39395+16"
        echo "XPU_MEMCPY_HOLDER graph_drain_us=$drain graph_empty_launch_us=$launch eager_drain_us=$edrain eager_empty_launch_us=$elaunch"
        for a in "${arms[@]}"; do
          for s in "${sizes[@]}"; do
            echo "XPU_MEMCPY_PROBE_CELL arm=$a size=$s idle_us=10.5 busy_us=$(arm_busy "$a" "$s" "$busy" "$ebusy") busy_wall_us=$wall"
          done
        done
        echo "XPU_MEMCPY_PROBE_FACT record_stream=supported reuse_blocked_recorded=true reuse_blocked_unrecorded=false view_same_ptr=true view_correct=true overwrite_result=original view_make_us=11.5"
      } >"$ST/memcpy_lines_$label"
      if [ -e "$ST/drift_$label" ]; then
        # shellcheck disable=SC2016
        sed -E 's/^(XPU_MEMCPY_PROBE_CELL arm=h2d_to size=1024 .*busy_us=)[0-9.]+ /\1999.0 /' "$ST/memcpy_lines_$label" >"$ST/memcpy_lines_$label.new" && mv "$ST/memcpy_lines_$label.new" "$ST/memcpy_lines_$label"
      fi
      cat "$ST/memcpy_lines_$label"
      if [ ! -e "$ST/memcpy_no_marker" ]; then echo "XPU_MEMCPY_PROBE_DONE"; fi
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
      [ "$target" = memcpy-probe ] && rm -f "$ST/probe_running"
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

# The stub probe's values, from one set: the two readers agree by
# construction (the stub builds the record and the lines from the same
# numbers), and an arm breaks one of them on purpose. Every value carries
# a fractional part, so the two readers print the same text as well. The
# h2d cells' busy medians follow the canned value; the drain shorter than
# ten empty launches is the short arm's.
canned_values() {  # canned_values <busy> <ebusy> <drain> <edrain> <launch> <elaunch>
  echo "$1" >"$ST/canned_busy"
  echo "$2" >"$ST/canned_ebusy"
  echo "$3" >"$ST/canned_drain"
  echo "$4" >"$ST/canned_edrain"
  echo "$5" >"$ST/canned_launch"
  echo "$6" >"$ST/canned_elaunch"
}

mk_state() {  # a fresh state: the reference engine up, the canned values, every knob cleared
  NO_IMAGE='' LEG_FILE='' MEMCPY_DEVICE=0 SIZES='' ARMS='' PROBE_TIMEOUT=1200 ENV_SETTINGS=''
  EXTRA_ENV=()
  rm -rf "$ST"
  mkdir -p "$ST"
  touch "$ST/reference_up"
  echo reference-stub >"$ST/reference_name"
  echo "$1" >"$ST/reference_model"
  echo '[    1.000000] stub kernel: the buffer at the preflight' >"$ST/dmesg_lines"
  canned_values 26000.5 12000.5 26150.5 12000.5 9.9 500.5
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
    VLLM_TEST_XPU_MEMCPY_DEVICE="${MEMCPY_DEVICE:-0}"
    VLLM_TEST_XPU_MEMCPY_SIZES="${SIZES:-}"
    VLLM_TEST_XPU_MEMCPY_ARMS="${ARMS:-}"
    VLLM_TEST_XPU_MEMCPY_TRIALS="${TRIALS:-20}"
    VLLM_TEST_XPU_MEMCPY_ENV_SETTINGS="${ENV_SETTINGS:-}")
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

# The cells' class line and the census line of a green cell: the canned
# values through the runner's bands (the drain 26150.5, ten launches 99).
CLASS_BLOCKS='h2d_64B=blocks h2d_64K=blocks h2d_64K8=blocks h2d_1M=returns pageable_64B=blocks sync_64B=blocks to_64B=blocks uva_64B=blocks uva_64K=blocks dev_64B=returns kernel_uva_64B=returns kernel_uva_64K=returns kernel_dev_64B=returns noncontig_uva_64B=blocks noncontig_h2d_64B=blocks eager_64B=blocks graph_drain_us=26150.5 graph_launch_us=9.9 eager_drain_us=12000.5 eager_launch_us=500.5'
CENSUS_TAIL='2.15.0+xpu git=0123456789ab driver=1.17.39395+16 kernels=0.1.18 sycl_rt=2026.1.2 ur=2026.1.2'

# The exact stdout of a green leg over the stubs: every verdict line and
# the informational lines, in the runner's order, one probe per adapter
# environment setting. Nothing a second run could print differently is on
# stdout; the timings, the container ids, and the logs are in the leg
# directory. The canned cells carry the synchronous shape the trace saw:
# the h2d copies cost the drain behind the holder (blocks), the kernel
# reads and the copies above the cliff return at once.
GREEN_EXPECTED="GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
QUIESCE_MEMCPY_PROBE_OK
MEMCPY_PROBE_OK env=default rc=0 cells=77
MEMCPY_PROBE_RECORD_OK env=default keys=412
MEMCPY_PROBE_LINES_OK env=default cells=77
XPU_MEMCPY_CLASS env=default $CLASS_BLOCKS
XPU_MEMCPY_CENSUS env=default $CENSUS_TAIL icc=unset copy_engine=unset
MEMCPY_PROBE_OK env=icc0 rc=0 cells=77
MEMCPY_PROBE_RECORD_OK env=icc0 keys=412
MEMCPY_PROBE_LINES_OK env=icc0 cells=77
XPU_MEMCPY_CLASS env=icc0 $CLASS_BLOCKS
XPU_MEMCPY_CENSUS env=icc0 $CENSUS_TAIL icc=0 copy_engine=unset
MEMCPY_PROBE_OK env=ce1 rc=0 cells=77
MEMCPY_PROBE_RECORD_OK env=ce1 keys=412
MEMCPY_PROBE_LINES_OK env=ce1 cells=77
XPU_MEMCPY_CLASS env=ce1 $CLASS_BLOCKS
XPU_MEMCPY_CENSUS env=ce1 $CENSUS_TAIL icc=unset copy_engine=1
MEMCPY_PROBE_OK env=ce0 rc=0 cells=77
MEMCPY_PROBE_RECORD_OK env=ce0 keys=412
MEMCPY_PROBE_LINES_OK env=ce0 cells=77
XPU_MEMCPY_CLASS env=ce0 $CLASS_BLOCKS
XPU_MEMCPY_CENSUS env=ce0 $CENSUS_TAIL icc=unset copy_engine=0
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=21 fail=0"

echo "== POS_GREEN: the whole runner, clean"
mk_state reference-model
run green
expect_exact POS_GREEN 0 "$GREEN_EXPECTED"
expect POS_GREEN_STATE 0 '@reference_up' '@!probe_running' '@!container.leftover'
# each setting's container line mounts the tools read-only and its own
# directory read-write, carries its adapter variables (none for the image's
# own environment), names the python entrypoint, the probe, the cells, and
# the record under /out; each record in the leg directory is the stub's own
# bytes, its probe log ends with its end marker, the hash list names the
# runner and the probe, and the image's package listing is in the preflight
n_mounted=0
for cell in default icc0 ce1 ce0; do
  case "$cell" in
    default) env_part='' ;;
    icc0) env_part=' --env SYCL_PI_LEVEL_ZERO_USE_IMMEDIATE_COMMANDLISTS=0 --env UR_L0_USE_IMMEDIATE_COMMANDLISTS=0' ;;
    ce1) env_part=' --env SYCL_PI_LEVEL_ZERO_USE_COPY_ENGINE=1 --env UR_L0_USE_COPY_ENGINE=1' ;;
    ce0) env_part=' --env SYCL_PI_LEVEL_ZERO_USE_COPY_ENGINE=0 --env UR_L0_USE_COPY_ENGINE=0' ;;
  esac
  if grep -q -F -- "--log-driver json-file$env_part --volume $TOOLS_DIR_RO:/probe:ro --volume $LEG/memcpy-probe/$cell:/out --entrypoint python3 twin-image:stub /probe/xpu_memcpy_probe.py --device 0 --sizes 64 1024 16384 65536 65544 131072 1048576 --arms h2d_pinned h2d_pinned_eager h2d_pageable h2d_pinned_sync h2d_to d2d_uva_copy d2d_dev_copy kernel_read_uva kernel_read_dev noncontig_d2d_uva noncontig_h2d --trials 20 --warmup 2 --holder-nodes 20000 --eager-holder 150 --out /out/xpu_memcpy_probe.json" "$LEG/memcpy-probe/$cell/docker_run.txt" 2>/dev/null \
    && cmp -s "$LEG/memcpy-probe/$cell/xpu_memcpy_probe.json" "$ST/memcpy_written_$cell" \
    && [ "$(cat "$LEG/memcpy-probe/$cell/rc.txt")" = 0 ] \
    && [ "$(tail -1 "$LEG/memcpy-probe/$cell/probe.log")" = XPU_MEMCPY_PROBE_DONE ]; then
    n_mounted=$((n_mounted + 1))
  fi
done
if [ "$n_mounted" -eq 4 ] && [ "$(wc -l <"$LEG/runner_sha256.txt")" = 2 ] && grep -q '^ii  intel-gpu-compute' "$LEG/preflight/image_packages.txt"; then
  echo "POS_GREEN_LINE: _OK"
  ok=$((ok + 1))
else
  echo "POS_GREEN_LINE: FAIL -- $n_mounted of 4 container lines, records, statuses, markers, the hash list, or the package listing are not the stub's"
  bad=$((bad + 1))
fi

echo "== POS_DETERMINISTIC: a second run, the same bytes"
mk_state reference-model
run green_again
expect_exact POS_DETERMINISTIC 0 "$GREEN_EXPECTED"

echo "== POS_CLASS_RETURNS: h2d copies that cost microseconds are returns"
mk_state reference-model
canned_values 10.5 10.5 26150.5 12000.5 9.9 500.5
run class_returns
expect POS_CLASS_RETURNS 0 "XPU_MEMCPY_CLASS env=default h2d_64B=returns h2d_64K=returns h2d_64K8=returns h2d_1M=returns pageable_64B=blocks sync_64B=blocks to_64B=blocks uva_64B=blocks uva_64K=blocks dev_64B=returns kernel_uva_64B=returns kernel_uva_64K=returns kernel_dev_64B=returns noncontig_uva_64B=blocks noncontig_h2d_64B=blocks eager_64B=returns graph_drain_us=26150.5 graph_launch_us=9.9 eager_drain_us=12000.5 eager_launch_us=500.5" \
  'MEMCPY_PROBE_LINES_OK env=default cells=77' 'RUNNER_SUMMARY ok=21 fail=0'

echo "== POS_CLASS_SHORT: a drain shorter than ten empty launches is inconclusive"
mk_state reference-model
canned_values 26000.5 12000.5 70.5 12000.5 9.9 500.5
run class_short
expect POS_CLASS_SHORT 0 "XPU_MEMCPY_CLASS env=default h2d_64B=inconclusive h2d_64K=inconclusive h2d_64K8=inconclusive h2d_1M=inconclusive pageable_64B=inconclusive sync_64B=inconclusive to_64B=inconclusive uva_64B=inconclusive uva_64K=inconclusive dev_64B=inconclusive kernel_uva_64B=inconclusive kernel_uva_64K=inconclusive kernel_dev_64B=inconclusive noncontig_uva_64B=inconclusive noncontig_h2d_64B=inconclusive eager_64B=blocks graph_drain_us=70.5 graph_launch_us=9.9 eager_drain_us=12000.5 eager_launch_us=500.5" \
  'RUNNER_SUMMARY ok=21 fail=0'

echo "== POS_CLASS_MID: a cost between the bands is inconclusive"
mk_state reference-model
canned_values 700.5 12000.5 26150.5 12000.5 9.9 500.5
run class_mid
expect POS_CLASS_MID 0 "XPU_MEMCPY_CLASS env=default h2d_64B=inconclusive h2d_64K=inconclusive h2d_64K8=inconclusive h2d_1M=returns pageable_64B=blocks sync_64B=blocks to_64B=blocks uva_64B=blocks uva_64K=blocks dev_64B=returns kernel_uva_64B=returns kernel_uva_64K=returns kernel_dev_64B=returns noncontig_uva_64B=blocks noncontig_h2d_64B=blocks eager_64B=blocks graph_drain_us=26150.5 graph_launch_us=9.9 eager_drain_us=12000.5 eager_launch_us=500.5" \
  'RUNNER_SUMMARY ok=21 fail=0'

echo "== POS_CLASS_ABSENT: fewer sizes; the cells outside the record read absent"
mk_state reference-model
SIZES='64 1024'
run class_absent
expect POS_CLASS_ABSENT 0 'MEMCPY_PROBE_OK env=default rc=0 cells=22' 'MEMCPY_PROBE_RECORD_OK env=default keys=137' 'MEMCPY_PROBE_LINES_OK env=default cells=22' \
  "XPU_MEMCPY_CLASS env=default h2d_64B=blocks h2d_64K=absent h2d_64K8=absent h2d_1M=absent pageable_64B=blocks sync_64B=blocks to_64B=blocks uva_64B=blocks uva_64K=absent dev_64B=returns kernel_uva_64B=returns kernel_uva_64K=absent kernel_dev_64B=returns noncontig_uva_64B=blocks noncontig_h2d_64B=blocks eager_64B=blocks graph_drain_us=26150.5 graph_launch_us=9.9 eager_drain_us=12000.5 eager_launch_us=500.5" \
  'RUNNER_SUMMARY ok=21 fail=0'

echo "== POS_ENV_SINGLE: one setting, its variable on its line and in its census"
mk_state reference-model
ENV_SETTINGS='icc0=UR_L0_USE_COPY_ENGINE=0'
run env_single
expect POS_ENV_SINGLE 0 'QUIESCE_MEMCPY_PROBE_OK' 'MEMCPY_PROBE_OK env=icc0 rc=0 cells=77' 'MEMCPY_PROBE_RECORD_OK env=icc0 keys=412' 'MEMCPY_PROBE_LINES_OK env=icc0 cells=77' \
  "XPU_MEMCPY_CENSUS env=icc0 $CENSUS_TAIL icc=unset copy_engine=0" 'RUNNER_SUMMARY ok=12 fail=0' '!env=default' '!env=ce1' '!env=ce0'
if grep -q -F -- "--log-driver json-file --env UR_L0_USE_COPY_ENGINE=0 --volume $TOOLS_DIR_RO:/probe:ro --volume $LEG/memcpy-probe/icc0:/out --entrypoint python3 twin-image:stub" "$LEG/memcpy-probe/icc0/docker_run.txt" \
  && [ ! -e "$LEG/memcpy-probe/default" ]; then
  echo "POS_ENV_SINGLE_LINE: _OK"
  ok=$((ok + 1))
else
  echo "POS_ENV_SINGLE_LINE: FAIL -- the one cell's container line or its directory"
  bad=$((bad + 1))
fi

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
expect NEG_PROBE_ABSENT 3 'PREFLIGHT: FAIL memcpy_probe_absent' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_MEMCPY_SIZES: a size that is not a whole number"
mk_state reference-model
SIZES="64 1024 sixty"
run sizes_text
expect NEG_MEMCPY_SIZES 3 'PREFLIGHT: FAIL memcpy_size_sixty' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_MEMCPY_SIZES_ODD: a size that is not a multiple of eight"
mk_state reference-model
SIZES="64 12"
run sizes_odd
expect NEG_MEMCPY_SIZES_ODD 3 'PREFLIGHT: FAIL memcpy_size_12' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_MEMCPY_SIZES_EMPTY: no sizes at all"
mk_state reference-model
SIZES=' '
run sizes_empty
expect NEG_MEMCPY_SIZES_EMPTY 3 'PREFLIGHT: FAIL no_memcpy_sizes' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_MEMCPY_ARMS_UNKNOWN: a cell the probe's own bytes do not name"
mk_state reference-model
ARMS="h2d_pinned frobnicate"
run arms_unknown
expect NEG_MEMCPY_ARMS_UNKNOWN 3 'PREFLIGHT: FAIL memcpy_arm_unknown_frobnicate' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_MEMCPY_ARMS_EMPTY: no cells at all"
mk_state reference-model
ARMS=' '
run arms_empty
expect NEG_MEMCPY_ARMS_EMPTY 3 'PREFLIGHT: FAIL no_memcpy_arms' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_MEMCPY_DEVICE: a card index the host does not have"
mk_state reference-model
MEMCPY_DEVICE=2
run memcpy_device
expect NEG_MEMCPY_DEVICE 3 'PREFLIGHT: FAIL memcpy_device_2' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_ENV_SETTINGS_EMPTY: no settings at all"
mk_state reference-model
ENV_SETTINGS=' '
run env_settings_empty
expect NEG_ENV_SETTINGS_EMPTY 3 'PREFLIGHT: FAIL no_env_settings' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_ENV_SETTING_MALFORMED: a setting without '='"
mk_state reference-model
ENV_SETTINGS='default= bad'
run env_setting_malformed
expect NEG_ENV_SETTING_MALFORMED 3 'PREFLIGHT: FAIL env_setting_bad' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_ENV_LABEL_TWICE: a label naming two settings"
mk_state reference-model
ENV_SETTINGS='default= icc0=UR_L0_USE_COPY_ENGINE=0 icc0=UR_L0_USE_COPY_ENGINE=1'
run env_label_twice
expect NEG_ENV_LABEL_TWICE 3 'PREFLIGHT: FAIL env_label_twice_icc0' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_ENV_VAR_LOWER: a variable that is not an upper-case environment name"
mk_state reference-model
ENV_SETTINGS='default= icc0=x=1'
run env_var_lower
expect NEG_ENV_VAR_LOWER 3 'PREFLIGHT: FAIL env_var_x=1' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_REF_STOP_FAIL: the reference engine does not stop"
mk_state reference-model
echo reference-stub >"$ST/stop_fail"
run ref_stop_fail
expect NEG_REF_STOP_FAIL 1 'REFERENCE_STOP: FAIL rc=1' "QUIESCE_MEMCPY_PROBE: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=6 fail=3' '!XPU_MEMCPY_CLASS' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_QUIESCE_STUCK: a card never frees its memory"
mk_state reference-model
touch "$ST/mem_stuck"
run quiesce_stuck
expect NEG_QUIESCE_STUCK 1 "QUIESCE_MEMCPY_PROBE: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=7 fail=2' '!XPU_MEMCPY_CLASS' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_MEM_UNREADABLE: the device monitor's memory read fails"
mk_state reference-model
touch "$ST/mem_unreadable"
run mem_unreadable
expect NEG_MEM_UNREADABLE 1 "QUIESCE_MEMCPY_PROBE: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=7 fail=2' '!XPU_MEMCPY_CLASS' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_PROBE_FAIL: the first probe exits non-zero"
mk_state reference-model
touch "$ST/memcpy_fail"
run probe_fail
expect NEG_PROBE_FAIL 1 'MEMCPY_PROBE: FAIL env=default rc=7' 'RUNNER_SUMMARY ok=9 fail=1' 'QUIESCE_MEMCPY_PROBE_OK' '!MEMCPY_PROBE_RECORD' '!XPU_MEMCPY_CLASS' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK' '@!probe_running'

echo "== NEG_PROBE_FAIL_CELL: the third setting's probe exits non-zero; the loop stops there"
mk_state reference-model
echo UR_L0_USE_COPY_ENGINE=0 >"$ST/probe_fail_env"
run probe_fail_cell
expect NEG_PROBE_FAIL_CELL 1 'MEMCPY_PROBE_OK env=icc0 rc=0 cells=77' 'MEMCPY_PROBE_OK env=ce1 rc=0 cells=77' 'MEMCPY_PROBE: FAIL env=ce0 rc=7' \
  'RUNNER_SUMMARY ok=18 fail=1' '!env=ce0 cells' '!MEMCPY_PROBE_RECORD env=ce0' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK' '@!probe_running'

echo "== NEG_PROBE_HANG: the probe never returns (the bound fires)"
mk_state reference-model
touch "$ST/memcpy_hang"
PROBE_TIMEOUT=1
run probe_hang
expect NEG_PROBE_HANG 1 'MEMCPY_PROBE: FAIL env=default rc=124' 'RUNNER_SUMMARY ok=9 fail=1' 'QUIESCE_MEMCPY_PROBE_OK' '!MEMCPY_PROBE_RECORD' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1' '@!probe_running'

echo "== NEG_PROBE_NO_MARKER: the probe exits 0 without its end marker"
mk_state reference-model
touch "$ST/memcpy_no_marker"
run probe_no_marker
expect NEG_PROBE_NO_MARKER 1 'MEMCPY_PROBE: FAIL env=default no_end_marker' 'RUNNER_SUMMARY ok=9 fail=1' '!MEMCPY_PROBE_RECORD' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_PROBE_NO_RECORD: the end marker without a record"
mk_state reference-model
touch "$ST/memcpy_no_record"
run probe_no_record
expect NEG_PROBE_NO_RECORD 1 'MEMCPY_PROBE: FAIL env=default no_record' 'RUNNER_SUMMARY ok=9 fail=1' '!MEMCPY_PROBE_RECORD' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_PROBE_BAD_RECORD: the record is not JSON"
mk_state reference-model
touch "$ST/memcpy_bad_record"
run probe_bad_record
# the end marker is there, so the probe itself is green; both readers red,
# and the informational lines say absent and na rather than a value. The
# record's content is a counting gate (the P2.1 posture: only a failed probe
# ends the loop), so every setting's cell runs and reds both readers: the
# four probes green, four record reds and four line reds (77 medians and
# seven facts against nothing).
expect NEG_PROBE_BAD_RECORD 1 'MEMCPY_PROBE_OK env=default rc=0 cells=77' 'MEMCPY_PROBE_RECORD: FAIL env=default missing=412 of 412' 'MEMCPY_PROBE_LINES: FAIL env=default drift=84' \
  'XPU_MEMCPY_CLASS env=default h2d_64B=absent h2d_64K=absent h2d_64K8=absent h2d_1M=absent pageable_64B=absent sync_64B=absent to_64B=absent uva_64B=absent uva_64K=absent dev_64B=absent kernel_uva_64B=absent kernel_uva_64K=absent kernel_dev_64B=absent noncontig_uva_64B=absent noncontig_h2d_64B=absent eager_64B=absent graph_drain_us=na graph_launch_us=na eager_drain_us=na eager_launch_us=na' \
  'XPU_MEMCPY_CENSUS env=default na' 'MEMCPY_PROBE_RECORD: FAIL env=ce0 missing=412 of 412' 'RUNNER_SUMMARY ok=13 fail=8' 'REFERENCE_RESTORED_OK'

echo "== NEG_PROBE_MISSING_KEY: a record without one cell's busy minimum, in one setting only"
mk_state reference-model
touch "$ST/missing_key_ce1"
run probe_missing_key
# a key the second reader never reads: the census alone reds, the lines
# still carry the record's medians (the two readers are independent)
expect NEG_PROBE_MISSING_KEY 1 'MEMCPY_PROBE_RECORD: FAIL env=ce1 missing=1 of 412' 'MEMCPY_PROBE_LINES_OK env=ce1 cells=77' 'MEMCPY_PROBE_RECORD_OK env=default keys=412' 'RUNNER_SUMMARY ok=20 fail=1' 'REFERENCE_RESTORED_OK'

echo "== NEG_PROBE_LINE_DRIFT: a stdout line carrying another number than the record, in one setting only"
mk_state reference-model
touch "$ST/drift_icc0"
run probe_line_drift
expect NEG_PROBE_LINE_DRIFT 1 'MEMCPY_PROBE_RECORD_OK env=icc0 keys=412' 'MEMCPY_PROBE_LINES: FAIL env=icc0 drift=1' 'MEMCPY_PROBE_LINES_OK env=default cells=77' 'RUNNER_SUMMARY ok=20 fail=1' 'REFERENCE_RESTORED_OK'

echo "== NEG_KERNEL_DELTA: a GPU fault in the kernel log during the leg"
mk_state reference-model
touch "$ST/kern_delta"
run kernel_delta
expect NEG_KERNEL_DELTA 1 'KERNEL_EVENTS: FAIL window=4 before=0 after=4 start=1000000 end=1000000 reboot=0' 'RUNNER_SUMMARY ok=20 fail=1' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_DMESG_UNREADABLE: the kernel log cannot be read"
mk_state reference-model
touch "$ST/dmesg_unreadable"
run dmesg_unreadable
expect NEG_DMESG_UNREADABLE 1 'KERNEL_EVENTS: FAIL unreadable' 'RUNNER_SUMMARY ok=20 fail=1' 'REFERENCE_RESTORED_OK'

echo "== NEG_KERNEL_EMPTY: the buffer is empty at the preflight; the window is the whole buffer"
# the stubs hold no line before the leg; the hook's unstamped events are the
# whole buffer at the close, and the census counts them
mk_state reference-model
rm -f "$ST/dmesg_lines"
touch "$ST/kern_delta"
run kernel_empty
expect NEG_KERNEL_EMPTY 1 'KERNEL_EVENTS: FAIL window=4 before=0 after=4 start=none end=none reboot=1' \
  'RUNNER_SUMMARY ok=20 fail=1' 'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_RESET: a reset stamped after the preflight's last line"
# the sixth leg's own bytes: the last line of the buffer at the preflight
# and the reset the count read as none
mk_state reference-model
echo '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
printf '%s\n' '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' \
  '[1376821.977322] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' > "$ST/kern_close"
run kernel_reset
expect NEG_KERNEL_RESET 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=1371459975095 end=1376821977322 reboot=0' \
  'RUNNER_SUMMARY ok=20 fail=1' '!KERNEL_EVENTS_OK'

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
  'RUNNER_SUMMARY ok=20 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_REBOOT: the end stamp is older than the start; the whole buffer is the window"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
run kernel_reboot
expect NEG_KERNEL_REBOOT 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=5000000000 end=5000001 reboot=1' \
  'RUNNER_SUMMARY ok=20 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_CLOSE_UNREADABLE: the close's read of the kernel log fails"
mk_state reference-model
touch "$ST/kern_close_unreadable"
run kernel_close_unreadable
expect NEG_KERNEL_CLOSE_UNREADABLE 1 'KERNEL_EVENTS: FAIL after_unreadable before=0' 'RUNNER_SUMMARY ok=20 fail=1' \
  'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== POS_KERNEL_REBOOT_CLEAN: a reboot into a clean ring is a green window with reboot=1"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] Linux version 6.8.0-stub (gcc 13) #1 SMP' > "$ST/kern_close"
run kernel_reboot_clean
expect POS_KERNEL_REBOOT_CLEAN 0 'KERNEL_EVENTS_OK window=0 before=0 after=0 start=5000000000 end=5000001 reboot=1' 'RUNNER_SUMMARY ok=21 fail=0' 'REFERENCE_RESTORED_OK'

echo "== NEG_TOOLCHAIN: the toolchain listing fails"
mk_state reference-model
touch "$ST/toolchain_fail"
run toolchain
expect NEG_TOOLCHAIN 1 'TOOLCHAIN: FAIL' 'RUNNER_SUMMARY ok=21 fail=1' 'PREFLIGHT_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_IMAGE_PACKAGES: the image's package listing fails"
mk_state reference-model
touch "$ST/packages_fail"
run image_packages
expect NEG_IMAGE_PACKAGES 1 'IMAGE_PACKAGES: FAIL' 'RUNNER_SUMMARY ok=21 fail=1' 'PREFLIGHT_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_RESTORE_FAIL: the restore command fails"
mk_state reference-model
touch "$ST/restore_fail"
run restore_fail
# The failed restore also withholds the reference generation: two green lines
# fewer than the healthy run.
expect NEG_RESTORE_FAIL 2 'REFERENCE_RESTORED: FAIL rc=1 id=none' 'RUNNER_SUMMARY ok=19 fail=1' '!REFERENCE_GENERATION' '@!reference_up'

echo "== NEG_RESTORE_ID: the restore returns 0 but the identity is absent"
mk_state reference-model
touch "$ST/restore_no_identity"
run restore_no_identity
expect NEG_RESTORE_ID 2 'REFERENCE_RESTORED: FAIL rc=0 id=none' 'RUNNER_SUMMARY ok=19 fail=1' '!REFERENCE_GENERATION'

echo "== NEG_REF_GEN_EMPTY: the restored reference answers an empty generation"
mk_state reference-model
touch "$ST/gen_fail_reference"
run ref_gen_empty
expect NEG_REF_GEN_EMPTY 1 'REFERENCE_GENERATION: FAIL empty_text tokens=0' 'RUNNER_SUMMARY ok=20 fail=1' 'REFERENCE_RESTORED_OK'

echo "== DEFECT_NO_MARKER: a runner whose end-marker check never fires is seen"
# The copy drops the negation of the marker test, so the check fires on a
# probe that DID end and never on one that did not; the count assertion
# pins the substitution to exactly one line. Under the marker-less probe
# the copy passes the probe green, where the committed runner reds.
# shellcheck disable=SC2016
sed -e "s/if ! grep -q '^XPU_MEMCPY_PROBE_DONE/if grep -q '^XPU_MEMCPY_PROBE_DONE/" "$REPO_RUNNER" >"$WORK/nomarker.sh"
n_marker=$(grep -c "^  if grep -q '^XPU_MEMCPY_PROBE_DONE" "$WORK/nomarker.sh")
if cmp -s "$REPO_RUNNER" "$WORK/nomarker.sh" || [ "$n_marker" -ne 1 ]; then
  echo "DEFECT_NO_MARKER: FAIL -- the copy changed $n_marker lines, not 1"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/xpu_memcpy_probe.py "$WORK/"
  mk_state reference-model
  touch "$ST/memcpy_no_marker"
  SCRIPT="$WORK/nomarker.sh"
  run no_marker
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_MARKER 0 'MEMCPY_PROBE_OK env=default rc=0 cells=77' 'MEMCPY_PROBE_RECORD_OK env=default keys=412' 'MEMCPY_PROBE_LINES_OK env=default cells=77' 'XPU_MEMCPY_CLASS env=default h2d_64B=blocks' 'RUNNER_SUMMARY ok=21 fail=0' 'REFERENCE_RESTORED_OK'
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
  cp tools/vllm-xpu/xpu_memcpy_probe.py "$WORK/"
  mk_state reference-model
  touch "$ST/missing_key_ce1"
  SCRIPT="$WORK/nokeys.sh"
  run no_keys
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_KEYS 0 'MEMCPY_PROBE_RECORD_OK env=ce1 keys=411' 'MEMCPY_PROBE_LINES_OK env=ce1 cells=77' 'RUNNER_SUMMARY ok=21 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "== DEFECT_NO_LINES: a runner without the second reader is seen"
# The copy's drift counter never counts: the three counters are gone (the
# cell loop's, the fact line's and the view cost's; each covers its
# comparisons).
# Under the drifting line the copy passes the lines green, where the
# committed runner reds.
# shellcheck disable=SC2016
sed -e 's/|| drift=\$((drift + 1))$/|| true/' -e 's/\*) drift=\$((drift + 1)) ;;/*) ;;/' "$REPO_RUNNER" >"$WORK/nolines.sh"
# shellcheck disable=SC2016
n_drift=$(( $(grep -c 'drift=\$((drift + 1))' "$REPO_RUNNER") - $(grep -c 'drift=\$((drift + 1))' "$WORK/nolines.sh") ))
# shellcheck disable=SC2016
n_true=$(( $(grep -c '|| true$' "$WORK/nolines.sh") - $(grep -c '|| true$' "$REPO_RUNNER") ))
if cmp -s "$REPO_RUNNER" "$WORK/nolines.sh" || [ "$n_drift" -ne 3 ] || [ "$n_true" -ne 2 ]; then
  echo "DEFECT_NO_LINES: FAIL -- the copy removed $n_drift counters and added $n_true no-ops, not 3 and 2"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/xpu_memcpy_probe.py "$WORK/"
  mk_state reference-model
  touch "$ST/drift_icc0"
  SCRIPT="$WORK/nolines.sh"
  run no_lines
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_LINES 0 'MEMCPY_PROBE_LINES_OK env=icc0 cells=77' 'RUNNER_SUMMARY ok=21 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "== DEFECT_NO_ENV: a runner that drops the adapter variables from the container line is seen"
# The copy's env_args stay empty: the container line names no variable. The
# stub answers the same way, so the copy passes green where the committed
# runner's container line is the proof; the leg directory shows the defect.
# shellcheck disable=SC2016
sed -e 's/env_args+=(--env "\$kv")/:/' "$REPO_RUNNER" >"$WORK/noenv.sh"
# shellcheck disable=SC2016
n_noenv=$(( $(grep -c 'env_args+=(--env' "$REPO_RUNNER") - $(grep -c 'env_args+=(--env' "$WORK/noenv.sh") ))
if cmp -s "$REPO_RUNNER" "$WORK/noenv.sh" || [ "$n_noenv" -ne 1 ]; then
  echo "DEFECT_NO_ENV: FAIL -- the copy removed $n_noenv env lines, not 1"
  bad=$((bad + 1))
else
  mk_state reference-model
  SCRIPT="$WORK/noenv.sh"
  run no_env
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_ENV 0 'MEMCPY_PROBE_LINES_OK env=icc0 cells=77' 'XPU_MEMCPY_CENSUS env=icc0 2.15.0+xpu git=0123456789ab driver=1.17.39395+16 kernels=0.1.18 sycl_rt=2026.1.2 ur=2026.1.2 icc=unset copy_engine=unset' 'RUNNER_SUMMARY ok=21 fail=0' 'REFERENCE_RESTORED_OK'
  # the committed runner's line carries the two variables (POS_GREEN_LINE);
  # the copy's carries none
  if grep -q -F -- ' --env ' "$LEG/memcpy-probe/icc0/docker_run.txt"; then
    echo "DEFECT_NO_ENV_LINE: FAIL -- the copy's container line still carries a variable"
    bad=$((bad + 1))
  else
    echo "DEFECT_NO_ENV_LINE: _OK"
    ok=$((ok + 1))
  fi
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
  cp tools/vllm-xpu/xpu_memcpy_probe.py "$WORK/"
  mk_state reference-model
  printf '%s\n' '[    1.000000] stub kernel: the buffer at the preflight' \
    '[    2.000000] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' \
    '[    3.000000] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
  printf '%s\n' '[    9.000000] docker0: port 3(vethcae6c49) entered blocking state' \
    '[   10.000000] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
  SCRIPT="$WORK/counting.sh"
  run kernel_counting
  SCRIPT=$REPO_RUNNER
  expect DEFECT_KERNEL_COUNT 0 'KERNEL_EVENTS_OK window=0 before=1 after=1 start=3000000 end=10000000 reboot=0' 'RUNNER_SUMMARY ok=21 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
