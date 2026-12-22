#!/bin/bash
# tools/vllm-xpu/run_serving_trace_twin.sh -- whole-runner twin of
# run_serving_trace.sh.
#
# Runs the real serving-trace runner end to end on this machine, over stubs
# of the four things it touches outside its leg directory: the container
# runtime (which answers as each fork engine, as the image's tokenizer for
# the prompt builder, and as the image's python for the committed trace
# summarizer -- run by this machine's interpreter over the trace the runner
# names, so the summaries in the leg directory are the real summarizer's
# readings of the stub workers' traces), the HTTP client (which answers as
# the reference engine and as each fork engine, in the OpenAI protocol's
# forms and on the profiler's two routes), the device monitor, and the
# kernel log. The stubs are built at run time from the fragments below,
# live on PATH ahead of the real tools, and keep their state in the scratch
# directory. The host's jq sits behind a shim on that PATH: the runtime of
# this machine rewrites a POSIX-looking argument into a Windows path before
# a native program sees it (the rig has no such conversion), so the shim
# passes every argument as written and converts only an absolute path that
# exists here -- a file the runner wrote -- into the form the native jq
# opens. Every check of the runner is exercised clean and with the one
# defect it exists for; its exit status is checked each time. The scratch
# directory is removed on exit; nothing here touches this repository's
# files, a container, or a device.
#
#   tools/vllm-xpu/run_serving_trace_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one check
# missing, to show that the twin sees the defect); the default is the
# repository's own tools/vllm-xpu/run_serving_trace.sh. PYTHON names the
# interpreter the stub workers' trace writer and the summarizer run under
# (default: python). The stub routes follow the tag: the API server
# attaches the two profiler routes only when the profiler is set
# (vllm/entrypoints/serve/profile/api_router.py), the driver worker builds
# its profiler on the first start call and logs the trace directory once
# (vllm/v1/worker/gpu_worker.py, vllm/profiler/wrapper.py), and a stop with
# no profiling session active is ignored, not an error
# (vllm/profiler/wrapper.py). The stub workers
# write their traces at the start (the real ones stop by themselves at the
# step budget, seconds later); the files land well after the runner's mark,
# as several process starts separate the two.
#
# Arms (each on a fresh state and a fresh leg directory; the waits are zero
# or one second, so the only sleeps are the trace poll's second poll and
# the one-second poll of a boot that never answers; a knob is a file in the
# stubs' state, named in the arm; one posture and one prompt length unless
# the arm says otherwise):
#   STUBS_ON_PATH     each stub resolves inside the scratch directory
#   STUBS_PARSE       each emitted stub parses on its own
#   POS_GREEN          both postures boot, answer the generation, run every
#                      session, are censused and stop; the reference engine
#                      is restored: the exact bytes
#   POS_GREEN_DETERMINISTIC a second POS_GREEN run prints the same bytes
#   POS_GREEN_STATE    the close leaves no fork container, the reference up
#   POS_GREEN_MOUNT    every engine's container line mounts the model root
#                      and the leg's trace directory, and names the profiler
#   POS_GREEN_ARGS     every posture's record carries its serve arguments,
#                      the profiler configuration and the environment
#   POS_GREEN_FILES    the leg directory holds every session's records, the
#                      worker trace summaries at the stub traces' readings,
#                      the profiler routes' requests, the prompts at their
#                      token counts, the kernel ring's record and never its
#                      buffer
#   NEG_IMAGE_UNSET    a required input missing: refused, device untouched
#   NEG_OUT_NOT_EMPTY  the leg directory holds a file
#   NEG_IMAGE_MISSING  the image is absent
#   NEG_POLL_ZERO      a poll interval of zero
#   NEG_DECODE_BATCH_0 a decode batch of zero
#   NEG_PROFILE_STEPS_0 a decode step budget of zero
#   NEG_PREFILL_STEPS_0 a prefill step budget of zero
#   NEG_GPU_COUNT      one card
#   NEG_FORK_RUNNING   a fork container is already running
#   NEG_REFERENCE_DOWN the reference engine is not running
#   NEG_REFERENCE_ID   the reference names another model
#   NEG_POSTURE        an unknown posture name
#   NEG_SUMMARIZER_ABSENT the summarizer is not beside the runner
#   NEG_MODEL_ABSENT   a checkpoint without config.json
#   NEG_PROMPT_FAILED  the prompt builder fails
#   NEG_PROMPT_EMPTY   the prompt builder writes nothing
#   NEG_TOOLCHAIN      the toolchain listing fails
#   NEG_DOCKER_RUN     the container runtime refuses the boot
#   NEG_BOOT_TIMEOUT   the identity never answers
#   NEG_BOOT_EXITED    the boot's container exits on its own
#   NEG_GEN_FAIL       every answer of the boot is empty
#   NEG_START_FAIL     the profiler start is refused
#   NEG_TRACE_NONE     the start answers and no worker writes a trace
#   NEG_TRACE_ONE      one worker writes its trace
#   NEG_STOP_FAIL      the profiler stop is refused
#   NEG_SUMMARY_FAIL   the summarizer fails in the image
#   NEG_TRACE_BAD      a worker's trace file is not a trace
#   NEG_TRACE_DRIFT    the traces hold one step short of the budget
#   NEG_STACKS_OFF     the stacked session's traces hold no python frame
#   NEG_PREFILL_ZERO   the prefill traces hold no step
#   NEG_NO_ENABLED_LINE the serve log lacks the trace directory line
#   POS_ROUTER_PYTHON  the Python route warning alone satisfies the census
#   POS_ROUTER_RUST    the forced Rust frontend warns with its own literal
#   POS_ROUTER_BOTH    both frontend warnings are counted: router=2
#   NEG_ROUTER_NONE    neither frontend warning: the flags census is red
#   NEG_SERVE_LOG      the serve log cannot be read (both censuses blind)
#   NEG_ACTIVITIES_BAD a profiler activity the platform does not take
#   NEG_PTI_LINES      the serve log holds the device collector's own
#                      error lines
#   NEG_DEVICE_IN_CPU  a CPU-only posture whose traces hold device events
#   NEG_ENGINE_EXITED  the engine's container is gone under a profiled
#                      session: the trace wait ends at once
#   POS_XPU_ACTIVITIES the XPU activities posture: device events in every
#                      trace, the posture recorded as asked
#   NEG_FLAG_DRIFT     the engine reports enforce_eager=True
#   NEG_SPEC_DRIFT     the posture without the draft head reports a
#                      speculative config
#   NEG_ENGINE_STOP_FAIL the stop of the posture's container fails
#   NEG_REF_STOP_FAIL  the reference engine does not stop
#   NEG_QUIESCE_STUCK  a card never frees its memory
#   NEG_MEM_UNREADABLE the monitor's memory read fails (never read as zero)
#   NEG_KERNEL_DELTA   a GPU fault in the kernel log during the leg
#   NEG_DMESG_UNREADABLE the kernel log cannot be read
#   NEG_KERNEL_EMPTY   the buffer is empty at the preflight: its unstamped
#                      events are the whole buffer at the close, red
#   NEG_KERNEL_RESET   a reset stamped after the preflight's last line
#   NEG_KERNEL_WRAP    the buffer wraps inside the leg: as many events at
#                      the close as at the preflight, the new one still red
#   NEG_KERNEL_REBOOT  the end stamp older than the start: the whole buffer
#                      is the window
#   NEG_KERNEL_CLOSE_UNREADABLE the close's read of the kernel log fails
#   POS_KERNEL_REBOOT_CLEAN a reboot into a clean ring: a green window with
#                      reboot=1 on its line
#   NEG_RESTORE_FAIL   the restore command fails
#   NEG_RESTORE_ID     the restore returns 0 but the identity is absent
#   NEG_REF_GEN_EMPTY  the restored reference answers an empty generation
#   CHAIN_CONTINUE     the chain leaves the posture's boot up
#   DEFECT_NO_PROFILER_FLAG a copy of the runner whose boot names no
#                      profiler: every route 404 over the stubs, the
#                      profiler census red
#   DEFECT_NO_RUST_GATE a copy that reads only Python's warning: the
#                      Rust-only arm is red
#   DEFECT_NO_TRACE_GATE a copy of the runner whose decode step gate is
#                      lifted passes the short trace
#   DEFECT_NO_STACK_GATE a copy of the runner whose stack gate counts zero
#                      passes the frameless stacked trace
#   DEFECT_NO_RING_DELETE a copy of the runner that keeps the kernel ring's
#                      buffer: the files are there after the leg
#   DEFECT_SUMMARY_BUSY a copy of the summarizer that sums the device
#                      intervals: the summary census reads their sum
#   DEFECT_SPELLING    a copy of the runner that assigns a name its readers
#                      spell otherwise: the variable census names exactly
#                      that name; the runner itself, none
#   VAR_CENSUS         the runner assigns no name it never reads (IFS, set
#                      as a prefix assignment, is set aside)
#   DEFECT_KERNEL_COUNT a copy of the runner whose window is the count's
#                      delta: the wrapped buffer's new reset passes as none
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of
# a green run is deterministic, so two runs are compared byte for byte
# before the runner or this twin are committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/run_serving_trace.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
[ -f "$SCRIPT" ] || {
  echo "SCRIPT: FAIL -- $SCRIPT not found"
  exit 2
}
command -v jq >/dev/null 2>&1 || {
  echo "TWIN: FAIL -- jq is needed"
  exit 2
}
PYTHON=${PYTHON:-python}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
BIN=$WORK/bin
ST=$WORK/state
MODELS=$WORK/models
LEGS=$WORK/legs
DEFECTS=$WORK/defects
mkdir -p "$BIN" "$MODELS" "$LEGS" "$DEFECTS"
export STUB_STATE=$ST
export STUB_PYTHON=$PYTHON STUB_BIN=$BIN
Q38T=qwen3.8-27b-fp8_tp2_target
Q38N=qwen3.8-27b-fp8_tp2_target_nospec
PIECEWISE=PIECEWISE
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
busy() {  # an engine holds the device: the reference or a fork container
  [ -e "$ST/reference_up" ] || ls "$ST"/container.* >/dev/null 2>&1
}
mounted() {  # a path is under a mount's container side (the second field of host:container[:mode])
  local m target
  for m in "${mounts[@]}"; do
    target=${m#*:}; target=${target%%:*}
    case "$1" in "$target" | "$target"/*) return 0 ;; esac
  done
  return 1
}
to_host() {  # a path under a mount's container side to its host side
  local m target
  for m in "${mounts[@]}"; do
    target=${m#*:}; target=${target%%:*}
    case "$1" in "$target" | "$target"/*) printf '%s%s' "${m%%:*}" "${1#"$target"}"; return 0 ;; esac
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
    name='' entry='' image_seen=0 rust_frontend=0
    args=() mounts=()
    while [ $# -gt 0 ]; do
      case "$1" in
        --name | --volume | -v | --env | -e | --publish | -p | --entrypoint | --network | --log-driver | --device)
          case "$1" in
            --entrypoint) entry=$2 ;;
            --name) name=$2 ;;
            --volume | -v) mounts+=("$2") ;;
            --env | -e)
              case "$2" in
                VLLM_USE_RUST_FRONTEND=1) rust_frontend=1 ;;
                VLLM_USE_RUST_FRONTEND=0) rust_frontend=0 ;;
              esac
              ;;
          esac
          shift 2
          ;;
        --detach | -d | --rm | --privileged | --ipc=* | --network=* | --shm-size=*) shift ;;
        *) if [ "$image_seen" = 0 ]; then image_seen=1; shift; else args+=("$1"); shift; fi ;;
      esac
    done
    if [ "$entry" = uv ]; then
      if [ -e "$ST/toolchain_fail" ]; then exit 1; fi
      printf 'torch 2.15.0\ntriton 3.9.0+xpu\nvllm 0.36.0rc1\n'
      exit 0
    fi
    if [ "$entry" = python3 ] && [ "${args[0]:-}" = -c ]; then
      # the prompt builder: the checkpoint's tokenizer in the image; its text
      # is --len single-token words in a row (the client reads a word count
      # back as the prompt's token count)
      model='' len=0 want=0
      for a in "${args[@]:1}"; do
        case "$want" in 1) model=$a; want=0; continue ;; 2) len=$a; want=0; continue ;; esac
        case "$a" in --model) want=1 ;; --len) want=2 ;; esac
      done
      if ! mounted "$model"; then echo "stub tokenizer: $model is under no mount" >&2; exit 1; fi
      if [ -e "$ST/prompt_fail" ]; then echo "stub tokenizer: round trip 8191 != 8192" >&2; exit 1; fi
      [ -e "$ST/prompt_empty" ] && exit 0
      awk -v n="$len" 'BEGIN { for (i = 0; i < n; i++) printf "%sw%d", (i ? " " : ""), i }'
      exit 0
    fi
    if [ "$entry" = python3 ]; then
      # the committed summarizer, run by the twin's interpreter over the trace
      # the runner names, its outputs through the mounts: the tool mount's
      # host side is the directory of the runner under test, so a defect copy
      # sits beside the summarizer it is to run
      if [ -e "$ST/summary_fail" ]; then echo "stub python: the summarizer failed" >&2; exit 1; fi
      tool=$(to_host "${args[0]}") || { echo "stub python: ${args[0]} is under no mount" >&2; exit 1; }
      trace=$(to_host "${args[1]}") || { echo "stub python: ${args[1]} is under no mount" >&2; exit 1; }
      out='' md='' want=0
      for a in "${args[@]:2}"; do
        case "$want" in 1) out=$a; want=0; continue ;; 2) md=$a; want=0; continue ;; esac
        case "$a" in --out) want=1 ;; --md) want=2 ;; esac
      done
      out=$(to_host "$out") || { echo "stub python: $out is under no mount" >&2; exit 1; }
      md=$(to_host "$md") || { echo "stub python: $md is under no mount" >&2; exit 1; }
      exec "$STUB_PYTHON" "$tool" "$trace" --out "$out" --md "$md"
    fi
    if busy; then
      echo "docker: Error response from daemon: Bind for 0.0.0.0:8000 failed: port is already allocated" >&2
      exit 125
    fi
    if [ -e "$ST/run_fail" ] && grep -q "^${name#vllm-xpu-}$" "$ST/run_fail"; then
      echo "docker: Error response from daemon: driver failed programming external connectivity" >&2
      exit 125
    fi
    n=${name#vllm-xpu-}
    model=${args[0]}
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
    # the profiler as the engine was started: the serve line's
    # --profiler-config names the torch profiler or not; the API server
    # attaches the two routes only when it does (vllm/entrypoints/serve/
    # profile/api_router.py at the tag), and the client's start then answers
    # 404. The trace directory is the mount the leg made, its host side.
    rm -f "$ST/router.$n" "$ST/router_rs.$n" "$ST/no_profiler.$n" "$ST/enabled.$n" "$ST/traces_dir.$n" "$ST/served_profiler"
    pc_prev=0
    for a in "${args[@]:1}"; do
      if [ "$pc_prev" = 1 ]; then printf '%s' "$a" >"$ST/served_profiler"; pc_prev=0; fi
      [ "$a" = --profiler-config ] && pc_prev=1
    done
    if [ -s "$ST/served_profiler" ] && jq -e '.profiler == "torch"' "$ST/served_profiler" >/dev/null 2>&1; then
      if [ -f "$ST/router_form" ]; then
        form=$(cat "$ST/router_form")
      elif [ "$rust_frontend" = 1 ]; then
        form=rust
      else
        form=python
      fi
      case "$form" in
        python) touch "$ST/router.$n" ;;
        rust) touch "$ST/router_rs.$n" ;;
        both) touch "$ST/router.$n" "$ST/router_rs.$n" ;;
        none) ;;
        *) echo "stub docker: unknown router_form=$form" >&2; exit 2 ;;
      esac
    else
      touch "$ST/no_profiler.$n"
    fi
    for m in "${mounts[@]}"; do
      case "$m" in *:/traces | *:/traces:rw) printf '%s' "${m%%:*}" >"$ST/traces_dir.$n" ;; esac
    done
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
    if [ -f "$ST/canned/$target.log" ]; then cat "$ST/canned/$target.log"
    else echo "stub serve log for $target"; fi
    # the profiler's own lines after the engine's: the API server's router
    # warns once when it attaches the two routes (vllm/entrypoints/serve/
    # profile/api_router.py at the tag), and the driver worker logs the trace
    # directory at the profiler's construction (vllm/profiler/wrapper.py at
    # the tag); a knob withholds the second
    if [ -e "$ST/router.$target" ]; then
      echo "WARNING 01-01 00:00:00 [vllm.entrypoints.openapi.api_server] Profiler with mode 'torch' is enabled in the API server. This should ONLY be used for local development!"
    fi
    if [ -e "$ST/router_rs.$target" ]; then
      echo "WARNING 01-01 00:00:00 [routes.rs:302] profiler is enabled in the API server; this should only be used for local development mode=\"torch\""
    fi
    if [ -e "$ST/enabled.$target" ] && [ ! -e "$ST/no_enabled_line" ]; then
      echo "INFO 01-01 00:00:00 [vllm.v1.worker.worker_profiler] Torch profiling enabled. Traces will be saved to: /traces"
    fi
    # the device collector's own lines, when the arm writes them
    if [ -f "$ST/collector.$target" ]; then cat "$ST/collector.$target"; fi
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
# stub HTTP client: the engine on the port answers the OpenAI protocol and
# the profiler's two routes, or nothing does
set -uo pipefail
ST=${STUB_STATE:?}
out=''; url=''; wfmt=''; body=''
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out=$2; shift 2 ;;
    -m | -H | -X) shift 2 ;;
    -d) body=$2; shift 2 ;;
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
case "$body" in @*) body=$(cat "${body#@}" 2>/dev/null) ;; esac
code=200
knob() {  # the engine on the port is named in a knob file
  [ -n "$current" ] && [ "$up" = 1 ] && grep -q "^$current$" "$ST/$1" 2>/dev/null
}
fail=0
case "$url" in
  */v1/models)
    if [ -z "$model" ]; then fail=1
    elif [ "$up" = 1 ] && knob boot_fail; then fail=1
    else body=$(printf '{"object":"list","data":[{"id":"%s","max_model_len":262144}]}' "$model"); fi
    ;;
  */v1/chat/completions)
    # a greedy answer of the request's own token count: the session records
    # read the usage fields back
    max=$(jq -r '.max_tokens // 0' <<<"$body" 2>/dev/null)
    if [ -z "$model" ]; then fail=1
    elif knob gen_fail || { [ "$up" = 0 ] && [ -e "$ST/gen_fail_reference" ]; }; then
      body='{"choices":[{"message":{"content":"","reasoning_content":""}}],"usage":{"completion_tokens":0}}'
    else body=$(printf '{"choices":[{"message":{"content":"2, 3, 5 done.","reasoning_content":""}}],"usage":{"prompt_tokens":20,"completion_tokens":%s}}' "$max"); fi
    ;;
  */v1/completions)
    # a completion of one text; its prompt tokens are the prompt's words (the
    # stub prompts are one word per token)
    max=$(jq -r '.max_tokens // 0' <<<"$body" 2>/dev/null)
    words=$(jq -r '.prompt // ""' <<<"$body" 2>/dev/null | wc -w)
    if [ -z "$model" ]; then fail=1
    elif knob gen_fail || { [ "$up" = 0 ] && [ -e "$ST/gen_fail_reference" ]; }; then
      body='{"choices":[{"text":""}],"usage":{"completion_tokens":0}}'
    else body=$(printf '{"choices":[{"text":" Helsinki."}],"usage":{"prompt_tokens":%s,"completion_tokens":%s}}' "$words" "$max"); fi
    ;;
  */start_profile)
    # the route the API server attaches only under --profiler-config: a start
    # arms the workers, which stop by themselves at the step budget and write
    # one trace each with the profiler's table beside it (vllm/profiler/
    # wrapper.py at the tag); the stub writes them at once. A prefill
    # request ends inside its budget, at the third step.
    if [ "$up" = 0 ]; then fail=1
    elif [ -e "$ST/no_profiler.$current" ]; then code=404; body='{"detail":"Not Found"}'
    elif knob start_fail; then code=500; body='{"error":{"message":"the profiler failed to start on the stub engine","type":"InternalServerError","param":null,"code":500}}'
    else
      touch "$ST/enabled.$current"
      prefix=$(jq -r '.profile_prefix // "profile"' <<<"$body")
      steps=$(jq -r '.max_iterations // 0' <<<"$body")
      case "$prefix" in
        prefill*) steps=3; [ -e "$ST/prefill_zero" ] && steps=0 ;;
        *) [ -e "$ST/trace_drift" ] && steps=$((steps - 1)) ;;
      esac
      # The worker activities as the engine was started: a CPU-only
      # posture's trace holds no device event (vllm/profiler/wrapper.py at
      # the tag: the device activities record the kernels); a knob writes
      # them anyway. The engine can die under the session (the P2.2 leg-1
      # shape): no trace, and nothing answers from here on.
      frames=0
      if [ "$(jq -r '.profiler_kwargs.with_stack // false' <<<"$body")" = true ] && [ ! -e "$ST/stacks_off" ]; then frames=2; fi
      device=0
      if jq -e '(.torch_profiler_activities // ["CPU", "XPU"]) | index("XPU") != null' "$ST/served_profiler" >/dev/null 2>&1; then device=1; fi
      [ -e "$ST/device_anyway" ] && device=1
      engine_gone=0
      if [ -e "$ST/engine_exits" ] && grep -q "^$prefix$" "$ST/engine_exits"; then rm -f "$ST/container.$current"; engine_gone=1; fi
      bad=''
      [ -e "$ST/trace_bad" ] && bad=1
      tdir=$(cat "$ST/traces_dir.$current" 2>/dev/null) || tdir=''
      if [ "$engine_gone" = 0 ]; then
        for rank in 0 1; do
          [ -e "$ST/trace_none" ] && continue
          [ -e "$ST/trace_one" ] && [ "$rank" = 1 ] && continue
          w="${prefix}_dp0_pp0_tp${rank}_pcp0_dcp0_ep0_rank${rank}"
          "$STUB_PYTHON" "$STUB_BIN/trace_gen.py" "$tdir/$w.pt.trace.json.gz" "$steps" "$frames" "$bad" "$device"
          printf 'stub profiler table\n' >"$tdir/$w.profiler_out.txt"
        done
      fi
      body='{}'
    fi
    ;;
  */stop_profile)
    # the stop releases the API server's session; the workers ignore a stop
    # when none is active (vllm/profiler/wrapper.py at the tag)
    if [ "$up" = 0 ]; then fail=1
    elif [ -e "$ST/no_profiler.$current" ]; then code=404; body='{"detail":"Not Found"}'
    elif knob profile_stop_fail; then code=500; body='{"error":{"message":"the profiler failed to stop on the stub engine","type":"InternalServerError","param":null,"code":500}}'
    else body='{}'; fi
    ;;
  *) fail=1 ;;
esac
if [ "$fail" = 1 ]; then
  if [ -n "$out" ]; then : >"$out"; fi
  [ -n "$wfmt" ] && printf 000
  exit 7
fi
if [ -n "$out" ]; then printf '%s' "$body" >"$out"; else printf '%s' "$body"; fi
[ -n "$wfmt" ] && printf '%s' "$code"
EOF
  cat >"$BIN/xpu-smi" <<'EOF'
#!/bin/bash
# stub device monitor: two cards, busy while an engine holds them
set -uo pipefail
ST=${STUB_STATE:?}
used=100
if [ -e "$ST/reference_up" ] || ls "$ST"/container.* >/dev/null 2>&1 || [ -e "$ST/mem_stuck" ]; then used=32000; fi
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
  # the stub worker's trace writer: the Chrome JSON the tensorboard handler
  # writes, gzipped (torch_profiler_use_gzip is true at the tag), in the form
  # the summarizer reads -- a host process and, under an XPU activity, a
  # device process kineto names; and per step the annotated execute span, a
  # host op, under the device activity two device kernels whose intervals
  # overlap (their union 650 us against their sum 700 us) and, when the
  # session's stacks are on, python frames
  cat >"$BIN/trace_gen.py" <<'PY'
import gzip
import json
import sys

out, steps, frames, bad, device = (
    sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], sys.argv[5] == "1",
)
if bad:
    with open(out, "w", encoding="utf-8") as handle:
        handle.write("not a trace\n")
    sys.exit(0)
events = []
processes = [(1, "python", "CPU")]
if device:
    processes.append((7, "GPU 0", "GPU 0"))
for pid, name, labels in processes:
    events.append({"ph": "M", "name": "process_name", "pid": pid, "args": {"name": name}})
    events.append({"ph": "M", "name": "process_labels", "pid": pid, "args": {"labels": labels}})


def span(cat, name, pid, tid, ts, dur):
    events.append({"ph": "X", "cat": cat, "name": name, "pid": pid, "tid": tid, "ts": ts, "dur": dur})


for i in range(steps):
    t = 1000 * i
    span("user_annotation", "execute_context_0(0)_generation_1(4)", 1, 1, t, 900)
    span("cpu_op", "aten::mm", 1, 1, t + 10, 200)
    if device:
        span("kernel", "graph replay", 7, 1, t + 50, 600)
        span("kernel", "allreduce", 7, 2, t + 600, 100)
    for j in range(frames):
        span("python_function", "frame%d" % j, 1, 2, t + 5, 800)
with gzip.open(out, "wt", encoding="utf-8") as handle:
    handle.write(json.dumps({"traceEvents": events, "otherData": {"with_profile": "vllm"}}))
PY
  # The host's jq behind a shim on the stubs' PATH: the runtime of this
  # machine rewrites an argument that looks like a POSIX path into a Windows
  # one before a native program sees it (under the second twin run the
  # profiler's trace directory was recorded as the installation's own), and
  # the rig has no such conversion. Every argument passes as written except
  # an absolute path that exists here -- a file the runner wrote and jq
  # reads -- which is handed over in the form the native jq opens; the
  # container's paths (/traces, the model root), which exist on the rig and
  # never here and which the runner only names, reach jq as written.
  cat >"$BIN/jq" <<'EOF'
#!/bin/bash
# the host's jq: its arguments as written, a real file's path opened natively
real=$(PATH="${PATH#*:*:}" command -v jq) || exit 127
export MSYS2_ARG_CONV_EXCL='*'
args=()
for a in "$@"; do
  case "$a" in
    /*) if [ -e "$a" ]; then a=$(cygpath -m "$a") || exit 70; fi ;;
  esac
  args+=("$a")
done
exec "$real" "${args[@]}"
EOF
  chmod +x "$BIN"/*
}

# The checkpoint: config.json, one weight shard, the tokenizer file.
mk_models() {
  local d=qwen3.8-27b-fp8
  mkdir -p "$MODELS/$d"
  printf '{"architectures":["StubForCausalLM"],"model_type":"stub"}\n' >"$MODELS/$d/config.json"
  printf 'stub\n' >"$MODELS/$d/model.safetensors"
  printf '{}\n' >"$MODELS/$d/tokenizer_config.json"
}

# The serve log each stub engine answers with: the configuration line the
# engine prints once, in the form of VllmConfig.__str__ at the tag (the model
# and cache fields as name=value, the compilation config a dict of the fields
# that were set), with the posture's flags resolved.
canned_log() {  # canned_log <boot name> <model> <enforce_eager> <cudagraph_mode> <kv_cache_dtype> <spec: none|mtp>
  mkdir -p "$ST/canned"
  local spec=None
  [ "$6" = mtp ] && spec="SpeculativeConfig(method='mtp', model='$2', num_spec_tokens=3)"
  printf "INFO 01-01 00:00:00 [vllm.v1.engine.core] Initializing a V1 LLM engine (v0.36.0rc1) with config: model='%s', speculative_config=%s, tokenizer='%s', skip_tokenizer_init=False, tokenizer_mode=auto, revision=None, tokenizer_revision=None, trust_remote_code=False, dtype=torch.bfloat16, max_seq_len=32768, download_dir=None, load_format=auto, tensor_parallel_size=2, pipeline_parallel_size=1, data_parallel_size=1, decode_context_parallel_size=1, dcp_comm_backend=na, disable_custom_all_reduce=False, quantization=None, quantization_config=None, enforce_eager=%s, aux_output_config=None, kv_cache_dtype=%s, device_config=xpu, structured_outputs_config=StructuredOutputsConfig(backend='auto', disable_any_whitespace=False, disable_additional_properties=False, reasoning_parser='', reasoning_parser_plugin='', enable_in_reasoning=False), observability_config=None, seed=0, served_model_name=None, enable_prefix_caching=True, enable_chunked_prefill=True, pooler_config=None, compilation_config={'custom_ops': [], 'cudagraph_mode': <CUDAGraphMode.%s: '%s'>, 'use_breakable_cudagraph': None}, kernel_config=None\n" "$2" "$spec" "$2" "$3" "$5" "$4" "$4" >"$ST/canned/$1.log"
}

mk_state() {  # a fresh state: the reference engine up, the canned log of every boot in place, every knob cleared
  POSTURES='' CHAIN=restore TRACE_TIMEOUT=1 PROMPT_LENS=8192 EXTRA_ENV=()
  rm -rf "$ST"
  mkdir -p "$ST"
  touch "$ST/reference_up"
  echo reference-stub >"$ST/reference_name"
  echo "$1" >"$ST/reference_model"
  echo '[    1.000000] stub kernel: the buffer at the preflight' >"$ST/dmesg_lines"
  canned_log "$Q38T-boot" /models/qwen3.8-27b-fp8 False PIECEWISE fp8 mtp
  canned_log "$Q38N-boot" /models/qwen3.8-27b-fp8 False PIECEWISE fp8 none
}

show_out() {  # the captured output, indented, under a failing arm's verdict line
  local l
  while IFS= read -r l; do
    echo "    | $l"
  done <<<"$OUT"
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
    VLLM_TEST_XPU_MODEL_ROOT="$MODELS"
    VLLM_TEST_XPU_POLL_INTERVAL=1
    VLLM_TEST_XPU_BOOT_TIMEOUT=1
    VLLM_TEST_XPU_QUIESCE_TIMEOUT=0
    VLLM_TEST_XPU_SETTLE=0
    VLLM_TEST_XPU_SETTLE_KILL=0
    VLLM_TEST_XPU_DECODE_SETTLE=0
    VLLM_TEST_XPU_TRACE_TIMEOUT="$TRACE_TIMEOUT"
    VLLM_TEST_XPU_PROMPT_LENS="$PROMPT_LENS"
    VLLM_TEST_XPU_POSTURES="${POSTURES:-}"
    VLLM_TEST_XPU_CHAIN="${CHAIN:-restore}")
  [ "${NO_IMAGE:-}" = 1 ] || env+=(VLLM_TEST_XPU_IMAGE=twin-image:stub)
  env+=("${EXTRA_ENV[@]}" "$SCRIPT")
  OUT=$("${env[@]}" 2>&1)
  RC=$?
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

# The setup: the stubs on PATH, the checkpoints. The stubs must be the tools
# the runner finds: a real tool of the same name further on PATH would be
# driven instead, so each lookup is checked to resolve inside the scratch
# directory before the first arm.
write_stubs
mk_models
stub_ok=1
for t in docker curl xpu-smi dmesg; do
  found=$(PATH="$BIN:$PATH" command -v "$t")
  if [ "$found" != "$BIN/$t" ]; then
    echo "STUBS_ON_PATH: FAIL -- $t resolves to ${found:-nothing}, not $BIN/$t"
    stub_ok=0
  fi
done
if [ "$stub_ok" = 1 ]; then echo "STUBS_ON_PATH: _OK"; ok=$((ok + 1)); else bad=$((bad + 1)); fi
# The stubs are emitted text: the twin's own parse never reads inside a
# heredoc, so a stub with a syntax error reaches the first arm as a tool
# that fails every call (the first twin run: every docker call answered
# "docker_unreachable"). Each stub is parsed on its own before the first arm.
parse_ok=1
for f in "$BIN"/docker "$BIN"/curl "$BIN"/jq "$BIN"/xpu-smi "$BIN"/dmesg "$BIN"/restore; do
  bash -n "$f" 2>/dev/null || { echo "STUBS_PARSE: FAIL -- $f does not parse"; parse_ok=0; }
done
"$PYTHON" -m py_compile "$BIN/trace_gen.py" 2>/dev/null || { echo "STUBS_PARSE: FAIL -- trace_gen.py does not compile"; parse_ok=0; }
if [ "$parse_ok" = 1 ]; then echo "STUBS_PARSE: _OK"; ok=$((ok + 1)); else bad=$((bad + 1)); fi

# ---- the arms -----------------------------------------------------------------

# the defect copies derive from the bytes under test, --script's included
REPO_RUNNER=$SCRIPT

# The exact stdout of a green leg over the stubs: every verdict line, in the
# runner's order. Nothing a second run could print differently is on stdout;
# the timings, the container ids, and the logs are in the leg directory.
GREEN_EXPECTED=$(cat <<EOF
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
MODEL_qwen3.8-27b-fp8_OK
PROMPTS_OK lens=8192,32768 n=4
PREFLIGHT_OK
REFERENCE_STOP_OK
QUIESCE_${Q38T}-boot_OK
BOOT_${Q38T}-boot_OK
GENERATION_${Q38T}-boot_OK
REQUESTS_dec1_ref_OK n_ok=1 n=1 in=20 out=600
START_PROFILE_dec1_OK
TRACES_dec1_OK ok files=2
STOP_PROFILE_dec1_OK
REQUESTS_dec1_OK n_ok=1 n=1 in=20 out=600
SUMMARY_dec1_OK files=2
TRACE_STEPS_dec1_OK steps=40,40
STACKS_dec1_OK python_function=0,0
REQUESTS_dec8_ref_OK n_ok=8 n=8 in=20,20,20,20,20,20,20,20 out=600,600,600,600,600,600,600,600
START_PROFILE_dec8_OK
TRACES_dec8_OK ok files=2
STOP_PROFILE_dec8_OK
REQUESTS_dec8_OK n_ok=8 n=8 in=20,20,20,20,20,20,20,20 out=600,600,600,600,600,600,600,600
SUMMARY_dec8_OK files=2
TRACE_STEPS_dec8_OK steps=40,40
STACKS_dec8_OK python_function=0,0
START_PROFILE_dec1s_OK
TRACES_dec1s_OK ok files=2
STOP_PROFILE_dec1s_OK
REQUESTS_dec1s_OK n_ok=1 n=1 in=20 out=600
SUMMARY_dec1s_OK files=2
TRACE_STEPS_dec1s_OK steps=40,40
STACKS_dec1s_OK python_function=80,80
REQUESTS_prefill8192_ref_OK n_ok=1 n=1 in=8192 out=1
PROMPT_TOKENS_prefill8192_ref_OK got=8192
START_PROFILE_prefill8192_OK
STOP_PROFILE_prefill8192_OK
TRACES_prefill8192_OK ok files=2
REQUESTS_prefill8192_OK n_ok=1 n=1 in=8192 out=1
PROMPT_TOKENS_prefill8192_OK got=8192
SUMMARY_prefill8192_OK files=2
TRACE_STEPS_prefill8192_OK steps=3,3
STACKS_prefill8192_OK python_function=0,0
REQUESTS_prefill32768_ref_OK n_ok=1 n=1 in=32768 out=1
PROMPT_TOKENS_prefill32768_ref_OK got=32768
START_PROFILE_prefill32768_OK
STOP_PROFILE_prefill32768_OK
TRACES_prefill32768_OK ok files=2
REQUESTS_prefill32768_OK n_ok=1 n=1 in=32768 out=1
PROMPT_TOKENS_prefill32768_OK got=32768
SUMMARY_prefill32768_OK files=2
TRACE_STEPS_prefill32768_OK steps=3,3
STACKS_prefill32768_OK python_function=0,0
POSTURE_FLAGS_${Q38T}-boot_OK
ENGINE_CONFIG_${Q38T}-boot version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=mtp:3
STRUCTURED_OUTPUTS_${Q38T}-boot backend=auto disable_any_whitespace=False
PROFILER_FLAGS_${Q38T}-boot_OK router=1 enabled=1
PROFILER_COLLECTOR_${Q38T}-boot_OK pti_error=0 device_traces=0 of 10 activities=CPU
STOP_${Q38T}-boot_OK
QUIESCE_${Q38N}-boot_OK
BOOT_${Q38N}-boot_OK
GENERATION_${Q38N}-boot_OK
REQUESTS_dec1_ref_OK n_ok=1 n=1 in=20 out=600
START_PROFILE_dec1_OK
TRACES_dec1_OK ok files=2
STOP_PROFILE_dec1_OK
REQUESTS_dec1_OK n_ok=1 n=1 in=20 out=600
SUMMARY_dec1_OK files=2
TRACE_STEPS_dec1_OK steps=40,40
STACKS_dec1_OK python_function=0,0
REQUESTS_dec8_ref_OK n_ok=8 n=8 in=20,20,20,20,20,20,20,20 out=600,600,600,600,600,600,600,600
START_PROFILE_dec8_OK
TRACES_dec8_OK ok files=2
STOP_PROFILE_dec8_OK
REQUESTS_dec8_OK n_ok=8 n=8 in=20,20,20,20,20,20,20,20 out=600,600,600,600,600,600,600,600
SUMMARY_dec8_OK files=2
TRACE_STEPS_dec8_OK steps=40,40
STACKS_dec8_OK python_function=0,0
START_PROFILE_dec1s_OK
TRACES_dec1s_OK ok files=2
STOP_PROFILE_dec1s_OK
REQUESTS_dec1s_OK n_ok=1 n=1 in=20 out=600
SUMMARY_dec1s_OK files=2
TRACE_STEPS_dec1s_OK steps=40,40
STACKS_dec1s_OK python_function=80,80
REQUESTS_prefill8192_ref_OK n_ok=1 n=1 in=8192 out=1
PROMPT_TOKENS_prefill8192_ref_OK got=8192
START_PROFILE_prefill8192_OK
STOP_PROFILE_prefill8192_OK
TRACES_prefill8192_OK ok files=2
REQUESTS_prefill8192_OK n_ok=1 n=1 in=8192 out=1
PROMPT_TOKENS_prefill8192_OK got=8192
SUMMARY_prefill8192_OK files=2
TRACE_STEPS_prefill8192_OK steps=3,3
STACKS_prefill8192_OK python_function=0,0
REQUESTS_prefill32768_ref_OK n_ok=1 n=1 in=32768 out=1
PROMPT_TOKENS_prefill32768_ref_OK got=32768
START_PROFILE_prefill32768_OK
STOP_PROFILE_prefill32768_OK
TRACES_prefill32768_OK ok files=2
REQUESTS_prefill32768_OK n_ok=1 n=1 in=32768 out=1
PROMPT_TOKENS_prefill32768_OK got=32768
SUMMARY_prefill32768_OK files=2
TRACE_STEPS_prefill32768_OK steps=3,3
STACKS_prefill32768_OK python_function=0,0
POSTURE_FLAGS_${Q38N}-boot_OK
ENGINE_CONFIG_${Q38N}-boot version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=none
STRUCTURED_OUTPUTS_${Q38N}-boot backend=auto disable_any_whitespace=False
PROFILER_FLAGS_${Q38N}-boot_OK router=1 enabled=1
PROFILER_COLLECTOR_${Q38N}-boot_OK pti_error=0 device_traces=0 of 10 activities=CPU
STOP_${Q38N}-boot_OK
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=110 fail=0
EOF
)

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
var_census() {  # var_census <runner>: the uppercase names it assigns but never reads, one per line
  # The spelling defect of the first twin run: the asset lines assigned
  # NONTEXT_IMAGE while every reader spelled another name, one the top of
  # the script had initialised empty, so nounset never fired and the image
  # redirect opened the empty string. A name that is assigned and never
  # read under that spelling is that defect, whatever the spelling. A
  # NAME=value word in a P_ENV array is the engine's environment, carried
  # as data to --env: not a read of the shell's own. Comments are dropped
  # first: a mention in a comment is not a read.
  local text name total assigned envonly
  text=$(sed -E 's/#.*$//' "$1")
  for name in $(printf '%s\n' "$text" | grep -o -E '(^|[^A-Za-z0-9_])[A-Z][A-Z0-9_]*=' \
      | sed -E 's/^[^A-Z]*//' | tr -d '=' | sort -u); do
    total=$(printf '%s\n' "$text" | grep -o -w -- "$name" | wc -l)
    assigned=$(printf '%s\n' "$text" | grep -o -E "(^|[^A-Za-z0-9_])${name}=" | wc -l)
    envonly=$(printf '%s\n' "$text" | grep -E '^[[:space:]]*P_ENV=\(' | grep -o -E "(^|[^A-Za-z0-9_])${name}=" | wc -l)
    if [ "$total" -le "$assigned" ] && [ "$envonly" -ne "$assigned" ]; then printf '%s\n' "$name"; fi
  done
}

echo "== POS_GREEN: the whole runner, clean"
mk_state reference-model
PROMPT_LENS="8192 32768"  # both prompt lengths: mk_state resets the one
run green
expect_exact POS_GREEN 0 "$GREEN_EXPECTED"
expect POS_GREEN_STATE 0 '@reference_up' "@!container.$Q38T-boot" "@!container.$Q38N-boot"
# every engine's container line mounts the model root read-only at /models,
# the path the engine serves from (the second host launch's defect), and the
# leg's trace directory at the path the profiler is told to write to
n_mounted=0 n_trace_mount=0
for p in $Q38T $Q38N; do
  if grep -q -F -- "--volume $MODELS:/models:ro " "$LEG/$p/boot/docker_run.txt"; then n_mounted=$((n_mounted + 1)); fi
  if grep -q -F -- "--volume $LEG/$p/boot/traces:/traces " "$LEG/$p/boot/docker_run.txt"; then n_trace_mount=$((n_trace_mount + 1)); fi
done
if [ "$n_mounted" -eq 2 ] && [ "$n_trace_mount" -eq 2 ]; then
  echo "POS_GREEN_MOUNT: _OK"
  ok=$((ok + 1))
else
  echo "POS_GREEN_MOUNT: FAIL -- $n_mounted of 2 engine lines carry the model mount, $n_trace_mount of 2 the trace mount"
  bad=$((bad + 1))
fi

# every posture is served with the arguments its name claims -- recorded one
# argument per line in its directory, the profiler configuration as the
# engine takes it, the trace mount, the environment; the posture without the
# draft head carries no speculative flag (a posture that silently lost an
# argument would boot green over these stubs and red on the hardware)
pos_args_census() {  # pos_args_census <leg directory>: every FAIL line of the argument census; status 0 when there is none
  local LEG=$1 p a
  pos_args_ok=1
  for p in $Q38T $Q38N; do
    for a in model=/models/qwen3.8-27b-fp8 enforce_eager_expected=False kv_cache_dtype_expected=fp8 \
      --tensor-parallel-size --enable-auto-tool-choice --tool-call-parser --reasoning-parser --mm-encoder-tp-mode data \
      --max-model-len auto --max-num-seqs 64 --kv-cache-dtype fp8 VLLM_USE_RUST_FRONTEND=1 \
      'profiler={"profiler":"torch","torch_profiler_dir":"/traces","ignore_frontend":true,"torch_profiler_with_stack":false,"torch_profiler_activities":["CPU"]}' \
      trace_mount=/traces profiler_activities=CPU; do
      if ! grep -qxF -- "$a" "$LEG/$p/posture.txt" 2>/dev/null; then
        echo "POS_GREEN_ARGS: FAIL -- $p is recorded without: $a"
        pos_args_ok=0
      fi
    done
    if ! grep -q -F -- ' --profiler-config ' "$LEG/$p/boot/docker_run.txt" 2>/dev/null; then
      echo "POS_GREEN_ARGS: FAIL -- $p's container line names no profiler configuration"
      pos_args_ok=0
    fi
  done
  for a in --speculative-config '{"method":"mtp","num_speculative_tokens":3}' speculative_expected=mtp:3; do
    if ! grep -qxF -- "$a" "$LEG/$Q38T/posture.txt" 2>/dev/null; then
      echo "POS_GREEN_ARGS: FAIL -- $Q38T is recorded without: $a"
      pos_args_ok=0
    fi
  done
  if grep -qxF -- --speculative-config "$LEG/$Q38N/posture.txt" 2>/dev/null; then
    echo "POS_GREEN_ARGS: FAIL -- $Q38N is recorded with --speculative-config"
    pos_args_ok=0
  fi
  grep -qx 'speculative_expected=none' "$LEG/$Q38N/posture.txt" 2>/dev/null || { echo "POS_GREEN_ARGS: FAIL -- $Q38N's record names no none"; pos_args_ok=0; }
  [ "$pos_args_ok" = 1 ]
}
if pos_args_census "$LEG"; then
  echo "POS_GREEN_ARGS: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

# the leg directory holds what the bank will hold: every session's records,
# the worker trace summaries with the readings the stub traces were built to
# give (forty steps in a decode trace, three in a prefill trace; no device
# event under the CPU-only posture -- the POS_XPU_ACTIVITIES arm reads the
# two kernels' union; python frames in the stacked session's traces alone),
# the profiler routes' request bodies,
# the prompts at their token counts, the kernel ring's record and never its
# buffer
files_ok=1
check_n() {  # check_n <label> <want> <count>
  if [ "$3" -ne "$2" ]; then
    echo "POS_GREEN_FILES: FAIL -- $1: $3, expected $2"
    files_ok=0
  fi
}
check_n "worker trace summaries" 20 "$(find "$LEG" -path '*/sessions/*' -name '*.pt.trace.json.gz.summary.json' 2>/dev/null | wc -l)"
check_n "worker trace summary tables" 20 "$(find "$LEG" -path '*/sessions/*' -name '*.pt.trace.json.gz.summary.md' 2>/dev/null | wc -l)"
check_n "kernel ring buffers left in the leg" 0 "$(find "$LEG" -name 'kernel_ring.tmp' 2>/dev/null | wc -l)"
for f in "$LEG"/*/boot/sessions/*/traces.txt; do
  [ "$(grep -c '' "$f")" -eq 4 ] || { echo "POS_GREEN_FILES: FAIL -- $f does not list four files"; files_ok=0; }
done
for p in $Q38T $Q38N; do
  for s in dec1 dec8 dec1s prefill8192 prefill32768; do
    for f in "$LEG/$p/boot/sessions/$s/"*.summary.json; do
      case "$s" in dec*) want=40 ;; *) want=3 ;; esac
      got=$(jq -r '.steps' "$f" 2>/dev/null)
      [ "$got" = "$want" ] || { echo "POS_GREEN_FILES: FAIL -- $f reads $got steps, expected $want"; files_ok=0; }
      # the CPU-only posture: no device event in any trace
      got=$(jq -r '.step_table[0].device_busy_us' "$f" 2>/dev/null)
      [ "$got" = 0.0 ] || { echo "POS_GREEN_FILES: FAIL -- $f reads the device busy $got, expected 0.0 under the CPU-only posture"; files_ok=0; }
      got=$(jq -r '.totals.device_events_per_step' "$f" 2>/dev/null)
      [ "$got" = 0.0 ] || { echo "POS_GREEN_FILES: FAIL -- $f reads $got device events per step, expected 0.0 under the CPU-only posture"; files_ok=0; }
      got=$(jq -r '.device.by_metadata + .device.by_cat_only' "$f" 2>/dev/null)
      [ "$got" = 0 ] || { echo "POS_GREEN_FILES: FAIL -- $f classifies $got device events, expected 0 under the CPU-only posture"; files_ok=0; }
      got=$(jq -r '.census.python_function' "$f" 2>/dev/null)
      case "$s" in dec1s) want=80 ;; *) want=0 ;; esac
      [ "$got" = "$want" ] || { echo "POS_GREEN_FILES: FAIL -- $f reads $got python frames, expected $want"; files_ok=0; }
    done
  done
  for len in 8192 32768; do
    for seed in 1 2; do
      [ "$(wc -w <"$LEG/preflight/prompts/prompt_${len}_s${seed}.txt")" -eq "$len" ] \
        || { echo "POS_GREEN_FILES: FAIL -- prompt_${len}_s${seed}.txt is not $len words"; files_ok=0; }
    done
  done
done
if ! grep -qx 'router=1' "$LEG/$Q38T/boot/profiler_census.txt" || ! grep -qx 'enabled=1' "$LEG/$Q38T/boot/profiler_census.txt" \
  || ! grep -qx 'pti_error=0' "$LEG/$Q38T/boot/profiler_census.txt" || ! grep -qx 'device_traces=0 of 10' "$LEG/$Q38T/boot/profiler_census.txt"; then
  echo "POS_GREEN_FILES: FAIL -- the target's profiler census"
  files_ok=0
fi
for d in preflight close; do
  if ! grep -qx 'lines=1' "$LEG/$d/kernel_ring.txt" 2>/dev/null || ! grep -q -E '^sha256=[0-9a-f]{64}$' "$LEG/$d/kernel_ring.txt" 2>/dev/null; then
    echo "POS_GREEN_FILES: FAIL -- the $d kernel ring record"
    files_ok=0
  fi
done
# the profiler routes' request bodies, as the runner wrote them
body_is() {  # body_is <session> <want>: the start request's body is exactly this
  [ "$(cat "$LEG/$1/boot/sessions/$2/start_profile.request.json" 2>/dev/null)" = "$3" ]
}
body_is $Q38T dec1 '{"profile_prefix":"dec1","max_iterations":40}' || { echo "POS_GREEN_FILES: FAIL -- dec1's start body"; files_ok=0; }
body_is $Q38T dec1s '{"profile_prefix":"dec1s","max_iterations":40,"profiler_kwargs":{"with_stack":true}}' || { echo "POS_GREEN_FILES: FAIL -- dec1s's start body"; files_ok=0; }
body_is $Q38N prefill32768 '{"profile_prefix":"prefill32768","max_iterations":6}' || { echo "POS_GREEN_FILES: FAIL -- prefill32768's start body"; files_ok=0; }
if [ "$files_ok" = 1 ]; then
  echo "POS_GREEN_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_GREEN_DETERMINISTIC: a second green run prints the same bytes"
mk_state reference-model
PROMPT_LENS="8192 32768"
run green_again
expect_exact POS_GREEN_DETERMINISTIC 0 "$GREEN_EXPECTED"

# the device busy the summaries read, one line per distinct value over the
# leg's worker trace summaries (the DEFECT_SUMMARY_BUSY arm reads it)
busy_values() {  # busy_values <leg directory>
  for f in "$1"/*/boot/sessions/*/*.summary.json; do jq -r '.step_table[0].device_busy_us' "$f" 2>/dev/null; done | sort -u
}

echo "== NEG_IMAGE_UNSET: a required input missing"
mk_state reference-model
NO_IMAGE=1
POSTURES=$Q38T
run image_unset
NO_IMAGE=''
expect NEG_IMAGE_UNSET 3 'PREFLIGHT: FAIL VLLM_TEST_XPU_IMAGE_unset' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK'

echo "== NEG_OUT_NOT_EMPTY: the leg directory holds a file"
mk_state reference-model
LEG_FILE=1
run out_not_empty
LEG_FILE=''
expect NEG_OUT_NOT_EMPTY 3 'PREFLIGHT: FAIL OUT_not_empty' 'RUNNER_SUMMARY ok=0 fail=1'

echo "== NEG_IMAGE_MISSING: the image is absent"
mk_state reference-model
touch "$ST/image_missing"
run image_missing
expect NEG_IMAGE_MISSING 3 'PREFLIGHT: FAIL image_absent' 'RUNNER_SUMMARY ok=0 fail=1'

echo "== NEG_POLL_ZERO: a poll interval of zero"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_POLL_INTERVAL=0)
run poll_zero
expect NEG_POLL_ZERO 3 'PREFLIGHT: FAIL POLL_INTERVAL_0' 'RUNNER_SUMMARY ok=0 fail=1'

echo "== NEG_DECODE_BATCH_0: a decode batch of zero"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_DECODE_BATCH=0)
run decode_batch_zero
expect NEG_DECODE_BATCH_0 3 'PREFLIGHT: FAIL DECODE_BATCH_0' 'RUNNER_SUMMARY ok=0 fail=1'

echo "== NEG_PROFILE_STEPS_0: a decode step budget of zero"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_PROFILE_STEPS=0)
run profile_steps_zero
expect NEG_PROFILE_STEPS_0 3 'PREFLIGHT: FAIL PROFILE_STEPS_0' 'RUNNER_SUMMARY ok=0 fail=1'

echo "== NEG_PREFILL_STEPS_0: a prefill step budget of zero"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_PREFILL_STEPS=0)
run prefill_steps_zero
expect NEG_PREFILL_STEPS_0 3 'PREFLIGHT: FAIL PREFILL_STEPS_0' 'RUNNER_SUMMARY ok=0 fail=1'

echo "== NEG_GPU_COUNT: one card"
mk_state reference-model
touch "$ST/gpu_count_1"
run gpu_count
expect NEG_GPU_COUNT 3 'PREFLIGHT: FAIL gpu_count_1' 'RUNNER_SUMMARY ok=0 fail=1'

echo "== NEG_FORK_RUNNING: a fork container is already running"
mk_state reference-model
touch "$ST/container.stale-boot"
run fork_running
expect NEG_FORK_RUNNING 3 'PREFLIGHT: FAIL fork_container_running' 'RUNNER_SUMMARY ok=1 fail=1'

echo "== NEG_REFERENCE_DOWN: the reference engine is not running"
mk_state reference-model
rm -f "$ST/reference_up"
run reference_down
expect NEG_REFERENCE_DOWN 3 'PREFLIGHT: FAIL reference_not_running' 'RUNNER_SUMMARY ok=1 fail=1'

echo "== NEG_REFERENCE_ID: the reference names another model"
mk_state other-model
run reference_id
expect NEG_REFERENCE_ID 3 'PREFLIGHT: FAIL reference_identity_got_other-model' 'RUNNER_SUMMARY ok=1 fail=1'

echo "== NEG_POSTURE: an unknown posture name"
mk_state reference-model
POSTURES="$Q38T bogus"
run posture
expect NEG_POSTURE 3 'PREFLIGHT: FAIL unknown_posture_bogus' 'RUNNER_SUMMARY ok=2 fail=1'

echo "== NEG_SUMMARIZER_ABSENT: the summarizer is not beside the runner"
mkdir -p "$WORK/alone"
cp "$REPO_RUNNER" "$WORK/alone/"
mk_state reference-model
POSTURES=$Q38T
SCRIPT="$WORK/alone/$(basename "$REPO_RUNNER")"
run summarizer_absent
SCRIPT=$REPO_RUNNER
expect NEG_SUMMARIZER_ABSENT 3 'PREFLIGHT: FAIL summarizer_absent' 'RUNNER_SUMMARY ok=3 fail=1' 'MODEL_qwen3.8-27b-fp8_OK'

echo "== NEG_MODEL_ABSENT: a checkpoint without config.json"
mk_state reference-model
rm -f "$MODELS/qwen3.8-27b-fp8/config.json"
run model_absent
expect NEG_MODEL_ABSENT 3 'MODEL_qwen3.8-27b-fp8: FAIL config_absent' 'PREFLIGHT: FAIL prompts_need_the_checkpoint' 'RUNNER_SUMMARY ok=2 fail=2'
mk_models

echo "== NEG_PROMPT_FAILED: the prompt builder fails"
mk_state reference-model
touch "$ST/prompt_fail"
run prompt_failed
expect NEG_PROMPT_FAILED 3 'PREFLIGHT: FAIL prompt_8192_s1_failed' 'RUNNER_SUMMARY ok=3 fail=1'

echo "== NEG_PROMPT_EMPTY: the prompt builder writes nothing"
mk_state reference-model
touch "$ST/prompt_empty"
run prompt_empty
expect NEG_PROMPT_EMPTY 3 'PREFLIGHT: FAIL prompt_8192_s1_empty' 'RUNNER_SUMMARY ok=3 fail=1'

echo "== NEG_TOOLCHAIN: the toolchain listing fails"
mk_state reference-model
touch "$ST/toolchain_fail"
POSTURES=$Q38T
run toolchain
expect NEG_TOOLCHAIN 1 'TOOLCHAIN: FAIL' 'RUNNER_SUMMARY ok=50 fail=1' 'PREFLIGHT_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_DOCKER_RUN: the container runtime refuses the boot"
mk_state reference-model
echo "$Q38T-boot" >"$ST/run_fail"
POSTURES=$Q38T
run docker_run
expect NEG_DOCKER_RUN 1 "BOOT_${Q38T}-boot: FAIL docker_run_rc=125" 'RUNNER_SUMMARY ok=11 fail=1' "QUIESCE_${Q38T}-boot_OK" \
  "!GENERATION_${Q38T}-boot" 'REFERENCE_RESTORED_OK'

echo "== NEG_BOOT_TIMEOUT: the identity never answers"
mk_state reference-model
echo "$Q38T-boot" >"$ST/boot_fail"  # the client's knobs name the engine they bind
POSTURES=$Q38T
run boot_timeout
expect NEG_BOOT_TIMEOUT 1 "BOOT_${Q38T}-boot: FAIL timeout" 'RUNNER_SUMMARY ok=11 fail=1' "QUIESCE_${Q38T}-boot_OK" \
  'REFERENCE_RESTORED_OK'

echo "== NEG_BOOT_EXITED: the boot's container exits on its own"
mk_state reference-model
echo "$Q38T-boot" >"$ST/exit_early"
POSTURES=$Q38T
run boot_exited
expect NEG_BOOT_EXITED 1 "BOOT_${Q38T}-boot: FAIL container_exited" 'RUNNER_SUMMARY ok=11 fail=1' "QUIESCE_${Q38T}-boot_OK" \
  'REFERENCE_RESTORED_OK'

echo "== NEG_GEN_FAIL: every answer of the boot is empty"
mk_state reference-model
echo "$Q38T-boot" >"$ST/gen_fail"
POSTURES=$Q38T
run gen_fail
expect NEG_GEN_FAIL 1 "GENERATION_${Q38T}-boot: FAIL empty_text tokens=0" 'REQUESTS_dec1_ref: FAIL n_ok=0 n=1 in= out=' \
  'PROMPT_TOKENS_prefill8192_ref: FAIL got=0 expected=8192' 'PROMPT_TOKENS_prefill8192: FAIL got=0 expected=8192' \
  'RUNNER_SUMMARY ok=40 fail=10' 'TRACES_dec1_OK ok files=2' 'SUMMARY_dec1_OK files=2'

echo "== NEG_START_FAIL: the profiler start is refused"
# the workers were never armed: no trace, no summary; the stop is answered
# (the tag ignores it), the requests run on, and the trace directory line
# never appears: the worker builds its profiler on the first start call
# (vllm/v1/worker/gpu_worker.py at the tag), so the profiler census is red
mk_state reference-model
echo "$Q38T-boot" >"$ST/start_fail"
POSTURES=$Q38T
run start_fail
expect NEG_START_FAIL 1 'START_PROFILE_dec1: FAIL code=500' 'TRACES_dec1: FAIL timeout files=0' 'SUMMARY_dec1: FAIL files=0 of 0' \
  'STOP_PROFILE_dec1_OK' 'REQUESTS_dec1_OK n_ok=1 n=1 in=20 out=600' '!TRACE_STEPS_dec1' '!STACKS_dec1' \
  "PROFILER_FLAGS_${Q38T}-boot: FAIL router=1 enabled=0" 'RUNNER_SUMMARY ok=29 fail=13'

echo "== NEG_TRACE_NONE: the start answers and no worker writes a trace"
mk_state reference-model
touch "$ST/trace_none"
POSTURES=$Q38T
run trace_none
expect NEG_TRACE_NONE 1 'START_PROFILE_dec1_OK' 'TRACES_dec1: FAIL timeout files=0' 'SUMMARY_dec1: FAIL files=0 of 0' \
  'STOP_PROFILE_dec1_OK' 'RUNNER_SUMMARY ok=34 fail=8'

echo "== NEG_TRACE_ONE: one worker writes its trace"
mk_state reference-model
touch "$ST/trace_one"
POSTURES=$Q38T
run trace_one
expect NEG_TRACE_ONE 1 'TRACES_dec1: FAIL timeout files=1' 'SUMMARY_dec1_OK files=1' 'TRACE_STEPS_dec1_OK steps=40' \
  'STACKS_dec1_OK python_function=0' 'RUNNER_SUMMARY ok=46 fail=4'

echo "== NEG_STOP_FAIL: the profiler stop is refused"
mk_state reference-model
echo "$Q38T-boot" >"$ST/profile_stop_fail"
POSTURES=$Q38T
run profile_stop_fail
expect NEG_STOP_FAIL 1 'STOP_PROFILE_dec1: FAIL code=500' 'STOP_PROFILE_prefill8192: FAIL code=500' 'TRACES_dec1_OK ok files=2' \
  'RUNNER_SUMMARY ok=46 fail=4'

echo "== NEG_SUMMARY_FAIL: the summarizer fails in the image"
mk_state reference-model
touch "$ST/summary_fail"
POSTURES=$Q38T
run summary_fail
expect NEG_SUMMARY_FAIL 1 'SUMMARY_dec1: FAIL files=0 of 2 dec1_dp0_pp0_tp0_pcp0_dcp0_ep0_rank0.pt.trace.json.gz:rc=1 dec1_dp0_pp0_tp1_pcp0_dcp0_ep0_rank1.pt.trace.json.gz:rc=1' \
  '!TRACE_STEPS_dec1' '!STACKS_dec1' 'TRACES_dec1_OK ok files=2' 'RUNNER_SUMMARY ok=38 fail=4'

echo "== NEG_TRACE_BAD: a worker's trace file is not a trace"
mk_state reference-model
touch "$ST/trace_bad"
POSTURES=$Q38T
run trace_bad
expect NEG_TRACE_BAD 1 'SUMMARY_dec1: FAIL files=0 of 2 dec1_dp0_pp0_tp0_pcp0_dcp0_ep0_rank0.pt.trace.json.gz:rc=2' \
  '!TRACE_STEPS_dec1' 'TRACES_dec1_OK ok files=2' 'RUNNER_SUMMARY ok=38 fail=4'

echo "== NEG_TRACE_DRIFT: the traces hold one step short of the budget"
# the decode gate reds on every decode session; the prefill gate asks at
# least one step and stays green
mk_state reference-model
touch "$ST/trace_drift"
POSTURES=$Q38T
run trace_drift
expect NEG_TRACE_DRIFT 1 'TRACE_STEPS_dec1: FAIL steps=39,39 expected=40' 'TRACE_STEPS_dec8: FAIL steps=39,39 expected=40' \
  'TRACE_STEPS_dec1s: FAIL steps=39,39 expected=40' 'TRACE_STEPS_prefill8192_OK steps=3,3' 'STACKS_dec1s_OK python_function=78,78' \
  'RUNNER_SUMMARY ok=47 fail=3'

echo "== NEG_STACKS_OFF: the stacked session's traces hold no python frame"
mk_state reference-model
touch "$ST/stacks_off"
POSTURES=$Q38T
run stacks_off
expect NEG_STACKS_OFF 1 'STACKS_dec1s: FAIL python_function=0,0 expected=stacked' 'TRACE_STEPS_dec1s_OK steps=40,40' \
  'STACKS_dec1_OK python_function=0,0' 'RUNNER_SUMMARY ok=49 fail=1'

echo "== NEG_PREFILL_ZERO: the prefill traces hold no step"
mk_state reference-model
touch "$ST/prefill_zero"
POSTURES=$Q38T
run prefill_zero
expect NEG_PREFILL_ZERO 1 'SUMMARY_prefill8192: FAIL files=0 of 2 prefill8192_dp0_pp0_tp0_pcp0_dcp0_ep0_rank0.pt.trace.json.gz:rc=1' \
  '!TRACE_STEPS_prefill8192' 'TRACES_prefill8192_OK ok files=2' 'TRACE_STEPS_dec1_OK steps=40,40' 'RUNNER_SUMMARY ok=47 fail=1'

echo "== NEG_NO_ENABLED_LINE: the serve log lacks the trace directory line"
mk_state reference-model
touch "$ST/no_enabled_line"
POSTURES=$Q38T
run no_enabled_line
expect NEG_NO_ENABLED_LINE 1 "PROFILER_FLAGS_${Q38T}-boot: FAIL router=1 enabled=0" 'TRACES_dec1_OK ok files=2' \
  'RUNNER_SUMMARY ok=49 fail=1'

echo "== POS_ROUTER_PYTHON: the Python route warning alone"
mk_state reference-model
printf 'python\n' >"$ST/router_form"
POSTURES=$Q38T
run router_python
expect POS_ROUTER_PYTHON 0 "PROFILER_FLAGS_${Q38T}-boot_OK router=1 enabled=1" \
  'RUNNER_SUMMARY ok=50 fail=0' "@router.$Q38T-boot" "@!router_rs.$Q38T-boot"

echo "== POS_ROUTER_RUST: the forced Rust frontend warning alone"
mk_state reference-model
POSTURES=$Q38T
run router_rust
expect POS_ROUTER_RUST 0 "PROFILER_FLAGS_${Q38T}-boot_OK router=1 enabled=1" \
  'RUNNER_SUMMARY ok=50 fail=0' "@router_rs.$Q38T-boot" "@!router.$Q38T-boot"

echo "== POS_ROUTER_BOTH: both frontend warnings"
mk_state reference-model
printf 'both\n' >"$ST/router_form"
POSTURES=$Q38T
run router_both
expect POS_ROUTER_BOTH 0 "PROFILER_FLAGS_${Q38T}-boot_OK router=2 enabled=1" \
  'RUNNER_SUMMARY ok=50 fail=0' "@router.$Q38T-boot" "@router_rs.$Q38T-boot"

echo "== NEG_ROUTER_NONE: neither frontend warning"
mk_state reference-model
printf 'none\n' >"$ST/router_form"
POSTURES=$Q38T
run router_none
expect NEG_ROUTER_NONE 1 "PROFILER_FLAGS_${Q38T}-boot: FAIL router=0 enabled=1" \
  'RUNNER_SUMMARY ok=49 fail=1' "@!router.$Q38T-boot" "@!router_rs.$Q38T-boot"

echo "== NEG_SERVE_LOG: the serve log cannot be read (both censuses blind)"
mk_state reference-model
echo "$Q38T-boot" >"$ST/logs_fail"
POSTURES=$Q38T
run serve_log
expect NEG_SERVE_LOG 1 "SERVE_LOG_${Q38T}-boot: FAIL docker_logs_failed" \
  "POSTURE_FLAGS_${Q38T}-boot: FAIL enforce_eager=na expected=False kv_cache_dtype=na expected=fp8 speculative=none expected=mtp:3 structured_outputs=na expected=auto disable_any_whitespace=na expected=False" \
  "PROFILER_FLAGS_${Q38T}-boot: FAIL router=0 enabled=0" \
  "ENGINE_CONFIG_${Q38T}-boot version=na enforce_eager=na cudagraph_mode=na use_breakable_cudagraph=na kv_cache_dtype=na speculative=none" \
  'RUNNER_SUMMARY ok=47 fail=4'

echo "== NEG_ACTIVITIES_BAD: a profiler activity the platform does not take"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_PROFILER_ACTIVITIES='CPU CUDA')
POSTURES=$Q38T
run activities_bad
EXTRA_ENV=()
expect NEG_ACTIVITIES_BAD 3 'PREFLIGHT: FAIL profiler_activity_CUDA' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK'

echo "== NEG_PTI_LINES: the serve log holds the device collector's own error lines"
# The P2.2 leg-1 shape, the image's PTI Level-Zero collector under the tag's
# default XPU activities: the serve log carries the collector's lines while
# the sessions read green over the stubs; the collector census is the red.
mk_state reference-model
POSTURES=$Q38T
printf '%s\n' \
  'USDT:2026-01-01 00:00:00 953:953 SyncActivityProfilerHandler.cpp:39] profiler_start' \
  'PTI:[00:00][-warning-]953:953 ze_collector.h:1323 In ProcessCallCommand, zeEventQueryKernelTimestamp returned: 1 for event: 0x7e482418 command type: 2' \
  'PTI:[00:01][-error-]952:952 ze_collector.h:3401 Failed to synchronize completion event 0xa067d6a8 for graph 0x9db6d190, result: 1. Timeout 250000000 ns' >"$ST/collector.$Q38T-boot"
run pti_lines
expect NEG_PTI_LINES 1 "PROFILER_COLLECTOR_${Q38T}-boot: FAIL pti_error=1 device_traces=0 of 8 activities=CPU" \
  "PROFILER_FLAGS_${Q38T}-boot_OK router=1 enabled=1" '!PROFILER_COLLECTOR_'"$Q38T"'-boot_OK' 'RUNNER_SUMMARY ok=49 fail=1'

echo "== NEG_DEVICE_IN_CPU: a CPU-only posture whose traces hold device events"
# A knob makes the stub workers record kernels although the posture asked
# for CPU alone: the posture did not take, and the collector census reds
# while every session reads green.
mk_state reference-model
touch "$ST/device_anyway"
POSTURES=$Q38T
run device_in_cpu
expect NEG_DEVICE_IN_CPU 1 "PROFILER_COLLECTOR_${Q38T}-boot: FAIL pti_error=0 device_traces=8 of 8 activities=CPU" \
  '!PROFILER_COLLECTOR_'"$Q38T"'-boot_OK' 'RUNNER_SUMMARY ok=49 fail=1'

echo "== NEG_ENGINE_EXITED: the engine's container is gone under a profiled session"
# The P2.2 leg-1 shape: the start answers, the engine dies under the profiled
# session and writes no trace. An engine whose container is gone can write
# none, so the trace wait ends at once with that reason -- never at the
# timeout -- and nothing answers the engine from here on. The stub answers the
# session's own requests at once, before its exit at the trace read (the leg's
# profiled generation never returned; every call after the exit is the same
# 000 in both). The expectations are this stub's run, read from its bytes.
mk_state reference-model
printf '%s\n' dec1 >"$ST/engine_exits"
POSTURES=$Q38T
run engine_exited
expect NEG_ENGINE_EXITED 1 'START_PROFILE_dec1_OK' 'TRACES_dec1: FAIL engine-exited files=0' '!TRACES_dec1: FAIL timeout' \
  'STOP_PROFILE_dec1: FAIL code=000' 'REQUESTS_dec1_OK n_ok=1 n=1 in=20 out=600' \
  'TRACES_dec8: FAIL engine-exited files=0' 'TRACES_dec1s: FAIL engine-exited files=0' \
  'TRACES_prefill8192: FAIL engine-exited files=0' 'REQUESTS_dec8_ref: FAIL n_ok=0 n=8' \
  'START_PROFILE_dec8: FAIL code=000' 'STOP_PROFILE_dec8: FAIL code=000' 'START_PROFILE_prefill8192: FAIL code=000' \
  "PROFILER_FLAGS_${Q38T}-boot_OK router=1 enabled=1" "PROFILER_COLLECTOR_${Q38T}-boot_OK pti_error=0 device_traces=0 of 0 activities=CPU" \
  'RUNNER_SUMMARY ok=20 fail=22' 'REFERENCE_RESTORED_OK'

echo "== POS_XPU_ACTIVITIES: the XPU activities posture records device events and the posture as asked"
# The tag's default XPU activities, asked for by name: the posture's record
# carries them, the engine's configuration names both, every summary holds
# the stub's two kernels per step (their union 650 us), and the collector
# census reads eight device-bearing traces of eight -- the four-session
# battery mk_state hands an arm that sets no prompt lengths.
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_PROFILER_ACTIVITIES='CPU XPU')
POSTURES=$Q38T
run xpu_activities
EXTRA_ENV=()
xpu_ok=1
got=$(busy_values "$LEG")
[ "$got" = 650.0 ] || { echo "POS_XPU_ACTIVITIES: FAIL -- the device busy values over the leg: [$got], expected 650.0"; xpu_ok=0; }
grep -qxF 'profiler_activities=CPU XPU' "$LEG/$Q38T/posture.txt" 2>/dev/null || { echo "POS_XPU_ACTIVITIES: FAIL -- the posture is recorded without its activities"; xpu_ok=0; }
grep -qF '"torch_profiler_activities":["CPU","XPU"]' "$LEG/$Q38T/posture.txt" 2>/dev/null || { echo "POS_XPU_ACTIVITIES: FAIL -- the profiler configuration names no XPU activity"; xpu_ok=0; }
grep -qx 'device_traces=8 of 8' "$LEG/$Q38T/boot/profiler_census.txt" 2>/dev/null || { echo "POS_XPU_ACTIVITIES: FAIL -- the collector census reads no eight device-bearing traces"; xpu_ok=0; }
if [ "$xpu_ok" = 1 ]; then
  expect POS_XPU_ACTIVITIES 0 "PROFILER_COLLECTOR_${Q38T}-boot_OK pti_error=0 device_traces=8 of 8 activities=CPU XPU" 'RUNNER_SUMMARY ok=50 fail=0'
else
  bad=$((bad + 1))
fi

echo "== NEG_FLAG_DRIFT: a graph posture reports enforce_eager=True"
mk_state reference-model
canned_log "$Q38T-boot" /models/qwen3.8-27b-fp8 True PIECEWISE fp8 mtp
POSTURES=$Q38T
run flag_drift
expect NEG_FLAG_DRIFT 1 \
  "POSTURE_FLAGS_${Q38T}-boot: FAIL enforce_eager=True expected=False kv_cache_dtype=fp8 expected=fp8 speculative=mtp:3 expected=mtp:3 structured_outputs=auto expected=auto disable_any_whitespace=False expected=False" \
  "ENGINE_CONFIG_${Q38T}-boot version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=mtp:3" \
  'RUNNER_SUMMARY ok=49 fail=1'

echo "== NEG_SPEC_DRIFT: a posture without the draft head reports a speculative config"
mk_state reference-model
canned_log "$Q38N-boot" /models/qwen3.8-27b-fp8 False PIECEWISE fp8 mtp
POSTURES=$Q38N
run spec_drift
expect NEG_SPEC_DRIFT 1 \
  "POSTURE_FLAGS_${Q38N}-boot: FAIL enforce_eager=False expected=False kv_cache_dtype=fp8 expected=fp8 speculative=mtp:3 expected=none structured_outputs=auto expected=auto disable_any_whitespace=False expected=False" \
  "ENGINE_CONFIG_${Q38N}-boot version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=mtp:3" \
  'RUNNER_SUMMARY ok=49 fail=1'

echo "== NEG_ENGINE_STOP_FAIL: the stop of the posture's container fails"
mk_state reference-model
echo "$Q38T-boot" >"$ST/stop_fail"
POSTURES=$Q38T
run engine_stop_fail
expect NEG_ENGINE_STOP_FAIL 1 "STOP_${Q38T}-boot: FAIL rc=1" 'RUNNER_SUMMARY ok=49 fail=1' 'REFERENCE_RESTORED_OK' \
  'STOP_PROFILE_dec1_OK'

echo "== NEG_REF_STOP_FAIL: the reference engine does not stop"
# the reference keeps the cards and the port: the quiesce never frees, the
# boot is never attempted, and the close's quiesce waits out as well
mk_state reference-model
echo reference-stub >"$ST/stop_fail"
POSTURES=$Q38T
run ref_stop_fail
expect NEG_REF_STOP_FAIL 1 'REFERENCE_STOP: FAIL rc=1' "QUIESCE_${Q38T}-boot: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' \
  'RUNNER_SUMMARY ok=8 fail=3' "!BOOT_${Q38T}-boot" 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_QUIESCE_STUCK: a card never frees its memory"
mk_state reference-model
touch "$ST/mem_stuck"
POSTURES=$Q38T
run quiesce_stuck
expect NEG_QUIESCE_STUCK 1 "QUIESCE_${Q38T}-boot: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=9 fail=2' \
  "!BOOT_${Q38T}-boot" 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_MEM_UNREADABLE: the device monitor's memory read fails"
mk_state reference-model
touch "$ST/mem_unreadable"
POSTURES=$Q38T
run mem_unreadable
expect NEG_MEM_UNREADABLE 1 "QUIESCE_${Q38T}-boot: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=9 fail=2' \
  "!BOOT_${Q38T}-boot" 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_KERNEL_DELTA: a GPU fault in the kernel log during the leg"
# one unstamped line per engine start after the stamped buffer: one boot
mk_state reference-model
touch "$ST/kern_delta"
POSTURES=$Q38T
run kernel_delta
expect NEG_KERNEL_DELTA 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=1000000 end=1000000 reboot=0' \
  'RUNNER_SUMMARY ok=49 fail=1' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_DMESG_UNREADABLE: the kernel log cannot be read"
mk_state reference-model
touch "$ST/dmesg_unreadable"
POSTURES=$Q38T
run dmesg_unreadable
expect NEG_DMESG_UNREADABLE 1 'KERNEL_EVENTS: FAIL unreadable' 'RUNNER_SUMMARY ok=49 fail=1' 'REFERENCE_RESTORED_OK' \
  '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_EMPTY: the buffer is empty at the preflight; the window is the whole buffer"
mk_state reference-model
rm -f "$ST/dmesg_lines"
touch "$ST/kern_delta"
POSTURES=$Q38T
run kernel_empty
expect NEG_KERNEL_EMPTY 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=none end=none reboot=1' \
  'RUNNER_SUMMARY ok=49 fail=1' 'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_RESET: a reset stamped after the preflight's last line"
# the sixth leg's own bytes: the last line of the buffer at the preflight
# and the reset the count read as none
mk_state reference-model
echo '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
printf '%s\n' '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' \
  '[1376821.977322] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' > "$ST/kern_close"
POSTURES=$Q38T
run kernel_reset
expect NEG_KERNEL_RESET 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=1371459975095 end=1376821977322 reboot=0' \
  'RUNNER_SUMMARY ok=49 fail=1' '!KERNEL_EVENTS_OK'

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
POSTURES=$Q38T
run kernel_wrap
expect NEG_KERNEL_WRAP 1 'KERNEL_EVENTS: FAIL window=1 before=1 after=1 start=3000000 end=10000000 reboot=0' \
  'RUNNER_SUMMARY ok=49 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_REBOOT: the end stamp is older than the start; the whole buffer is the window"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
POSTURES=$Q38T
run kernel_reboot
expect NEG_KERNEL_REBOOT 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=5000000000 end=5000001 reboot=1' \
  'RUNNER_SUMMARY ok=49 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_CLOSE_UNREADABLE: the close's read of the kernel log fails"
mk_state reference-model
touch "$ST/kern_close_unreadable"
POSTURES=$Q38T
run kernel_close_unreadable
expect NEG_KERNEL_CLOSE_UNREADABLE 1 'KERNEL_EVENTS: FAIL after_unreadable before=0' 'RUNNER_SUMMARY ok=49 fail=1' \
  'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== POS_KERNEL_REBOOT_CLEAN: a reboot into a clean ring is a green window with reboot=1"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] Linux version 6.8.0-stub (gcc 13) #1 SMP' > "$ST/kern_close"
POSTURES=$Q38T
run kernel_reboot_clean
expect POS_KERNEL_REBOOT_CLEAN 0 'KERNEL_EVENTS_OK window=0 before=0 after=0 start=5000000000 end=5000001 reboot=1' \
  'RUNNER_SUMMARY ok=50 fail=0' 'REFERENCE_RESTORED_OK'

echo "== NEG_RESTORE_FAIL: the restore command fails"
mk_state reference-model
touch "$ST/restore_fail"
POSTURES=$Q38T
run restore_fail
# The failed restore also withholds the reference generation: one green line
# fewer than the healthy run.
expect NEG_RESTORE_FAIL 2 'REFERENCE_RESTORED: FAIL rc=1 id=none' 'RUNNER_SUMMARY ok=48 fail=1' '!REFERENCE_GENERATION' '@!reference_up'

echo "== NEG_RESTORE_ID: the restore returns 0 but the identity is absent"
mk_state reference-model
touch "$ST/restore_no_identity"
POSTURES=$Q38T
run restore_no_identity
expect NEG_RESTORE_ID 2 'REFERENCE_RESTORED: FAIL rc=0 id=none' 'RUNNER_SUMMARY ok=48 fail=1' '!REFERENCE_GENERATION'

echo "== NEG_REF_GEN_EMPTY: the restored reference answers an empty generation"
mk_state reference-model
touch "$ST/gen_fail_reference"
POSTURES=$Q38T
run ref_gen_empty
expect NEG_REF_GEN_EMPTY 1 'REFERENCE_GENERATION: FAIL empty_text tokens=0' 'RUNNER_SUMMARY ok=49 fail=1' 'REFERENCE_RESTORED_OK'

echo "== CHAIN_CONTINUE: the chain leaves the posture's boot up"
mk_state reference-model
CHAIN="continue"
POSTURES=$Q38T
run chain_continue
expect CHAIN_CONTINUE 0 "CHAIN_KEEP_${Q38T}-boot container=vllm-xpu-${Q38T}-boot" "CHAIN_CONTINUE_OK container=vllm-xpu-${Q38T}-boot" \
  'RUNNER_SUMMARY ok=47 fail=0' "!STOP_${Q38T}-boot" '!QUIESCE_CLOSE' '!REFERENCE_RESTORED' "@container.${Q38T}-boot" '@!reference_up'

# ---- the defect copies -------------------------------------------------------
# The copies sit beside the committed summarizer: the runner's tool directory
# is its own, and the stub runs the summarizer it finds there.
cp "$(dirname "$REPO_RUNNER")/xpu_trace_summary.py" "$DEFECTS/xpu_trace_summary.py"

echo "== DEFECT_NO_PROFILER_FLAG: a copy of the runner whose boot names no profiler"
# The copy drops the boot call's profiler arguments: over the stubs the
# engine then attaches no profiler route, every start and stop answers 404,
# and the profiler census is red; the committed runner is green here.
# shellcheck disable=SC2016
sed -e 's#^  boot_engine "\$a" "\$adir" "vllm-xpu-\$a" "\${PROFILER_ARGS\[@\]}" || return 1$#  boot_engine "$a" "$adir" "vllm-xpu-$a" || return 1#' \
  "$REPO_RUNNER" >"$DEFECTS/noprofile.sh"
# shellcheck disable=SC2016
n_gated=$(grep -cF '"${PROFILER_ARGS[@]}"' "$DEFECTS/noprofile.sh")
if cmp -s "$REPO_RUNNER" "$DEFECTS/noprofile.sh" || [ "$n_gated" -ne 0 ] \
  || [ "$(wc -l <"$REPO_RUNNER")" -ne "$(wc -l <"$DEFECTS/noprofile.sh")" ]; then
  echo "DEFECT_NO_PROFILER_FLAG: FAIL -- the copy still passes the profiler arguments on $n_gated lines, expected 0; its lines $(wc -l <"$DEFECTS/noprofile.sh"), the runner's $(wc -l <"$REPO_RUNNER")"
  bad=$((bad + 1))
else
  mk_state reference-model
  POSTURES=$Q38T
  SCRIPT="$DEFECTS/noprofile.sh"
  run noprofile
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_PROFILER_FLAG 1 'START_PROFILE_dec1: FAIL code=404' 'STOP_PROFILE_dec1: FAIL code=404' \
    'TRACES_dec1: FAIL timeout files=0' "PROFILER_FLAGS_${Q38T}-boot: FAIL router=0 enabled=0" \
    "POSTURE_FLAGS_${Q38T}-boot_OK" 'RUNNER_SUMMARY ok=25 fail=17'
fi

echo "== DEFECT_NO_RUST_GATE: a copy that reads only Python's route warning"
# The copy restores the launch-2 gate defect: the Rust-only stub log is red.
# shellcheck disable=SC2016
sed -e 's/^  router=.*$/  router=${router_py:-0}/' \
  "$REPO_RUNNER" >"$DEFECTS/no_rust_gate.sh"
# shellcheck disable=SC2016
n_python_only=$(grep -cF 'router=${router_py:-0}' "$DEFECTS/no_rust_gate.sh" || true)
if cmp -s "$REPO_RUNNER" "$DEFECTS/no_rust_gate.sh" || [ "$n_python_only" -ne 1 ]; then
  echo "DEFECT_NO_RUST_GATE: FAIL -- the copy changed $n_python_only router assignments, expected 1"
  bad=$((bad + 1))
else
  mk_state reference-model
  printf 'rust\n' >"$ST/router_form"
  POSTURES=$Q38T
  SCRIPT="$DEFECTS/no_rust_gate.sh"
  run no_rust_gate
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_RUST_GATE 1 "PROFILER_FLAGS_${Q38T}-boot: FAIL router=0 enabled=1" \
    'RUNNER_SUMMARY ok=49 fail=1'
fi

echo "== DEFECT_NO_TRACE_GATE: a copy of the runner whose decode step gate is lifted"
# The copy accepts any decode step count. Under the drifted trace the copy
# passes the short trace where the committed runner reds (NEG_TRACE_DRIFT).
cat >"$WORK/gate.sed" <<'EOF'
s|grep -c "\^$steps\\\$")" -eq "\$k" \]|grep -c "^$steps\\$")" -ge 0 ]|
EOF
sed -f "$WORK/gate.sed" "$REPO_RUNNER" >"$DEFECTS/nogate.sh"
# shellcheck disable=SC2016
n_lifted=$(grep -cF 'grep -c "^$steps\$")" -ge 0 ]' "$DEFECTS/nogate.sh")
if cmp -s "$REPO_RUNNER" "$DEFECTS/nogate.sh" || [ "$n_lifted" -ne 1 ] \
  || [ "$(wc -l <"$REPO_RUNNER")" -ne "$(wc -l <"$DEFECTS/nogate.sh")" ]; then
  echo "DEFECT_NO_TRACE_GATE: FAIL -- the copy lifted $n_lifted gates, expected 1"
  bad=$((bad + 1))
else
  mk_state reference-model
  touch "$ST/trace_drift"
  POSTURES=$Q38T
  SCRIPT="$DEFECTS/nogate.sh"
  run nogate
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_TRACE_GATE 0 'TRACE_STEPS_dec1_OK steps=39,39' 'TRACE_STEPS_dec1s_OK steps=39,39' 'RUNNER_SUMMARY ok=50 fail=0'
fi

echo "== DEFECT_NO_STACK_GATE: a copy of the runner whose stack gate counts zero"
# The copy's stacked-session gate accepts zero frames. Under the frameless
# stacked trace the copy passes where the committed runner reds
# (NEG_STACKS_OFF).
cat >"$WORK/stacks.sed" <<'EOF'
s#"\${pf_list\[@\]}" | grep -c -E '\^\[1-9\]\[0-9\]\*\$'#"${pf_list[@]}" | grep -c -E '^[0-9]+$'#
EOF
sed -f "$WORK/stacks.sed" "$REPO_RUNNER" >"$DEFECTS/nostacks.sh"
n_lifted=$(grep -cF -- "| grep -c -E '^[0-9]+\$'" "$DEFECTS/nostacks.sh")
if cmp -s "$REPO_RUNNER" "$DEFECTS/nostacks.sh" || [ "$n_lifted" -ne 1 ] \
  || [ "$(wc -l <"$REPO_RUNNER")" -ne "$(wc -l <"$DEFECTS/nostacks.sh")" ]; then
  echo "DEFECT_NO_STACK_GATE: FAIL -- the copy lifted $n_lifted gates, expected 1; its lines $(wc -l <"$DEFECTS/nostacks.sh"), the runner's $(wc -l <"$REPO_RUNNER")"
  bad=$((bad + 1))
else
  mk_state reference-model
  touch "$ST/stacks_off"
  POSTURES=$Q38T
  SCRIPT="$DEFECTS/nostacks.sh"
  run nostacks
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_STACK_GATE 0 'STACKS_dec1s_OK python_function=0,0' 'RUNNER_SUMMARY ok=50 fail=0'
fi

echo "== DEFECT_NO_RING_DELETE: a copy of the runner that keeps the kernel ring's buffer"
# The copy drops both deletions of the buffer the digest was taken from; the
# ring's random hex is the leak class the deletion exists for. The line count
# must drop by exactly two, or the proof is about other bytes.
# shellcheck disable=SC2016
sed -e '/^  rm -f "\$OUT\/preflight\/kernel_ring.tmp"$/d' -e '/^  rm -f "\$OUT\/close\/kernel_ring.tmp"$/d' \
  "$REPO_RUNNER" >"$DEFECTS/keepring.sh"
n_dropped=$(( $(wc -l <"$REPO_RUNNER") - $(wc -l <"$DEFECTS/keepring.sh") ))
if [ "$n_dropped" -ne 2 ]; then
  echo "DEFECT_NO_RING_DELETE: FAIL -- the copy dropped $n_dropped lines, not 2"
  bad=$((bad + 1))
else
  mk_state reference-model
  POSTURES=$Q38T
  SCRIPT="$DEFECTS/keepring.sh"
  run keepring
  SCRIPT=$REPO_RUNNER
  if [ "$RC" -eq 0 ] && [ -s "$LEG/preflight/kernel_ring.tmp" ] && [ -s "$LEG/close/kernel_ring.tmp" ]; then
    echo "DEFECT_NO_RING_DELETE: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_RING_DELETE: FAIL -- exit $RC; the buffers after the leg: preflight $(ls "$LEG/preflight/kernel_ring.tmp" 2>&1), close $(ls "$LEG/close/kernel_ring.tmp" 2>&1)"
    bad=$((bad + 1))
  fi
fi

echo "== DEFECT_SUMMARY_BUSY: a copy of the summarizer that sums the device intervals"
# The copy restores the first summarizer draft's reading -- the device time
# as the sum of the kernels, not the union of their intervals (the two
# kernels of a stub step overlap by fifty microseconds). Under the XPU
# activities posture -- the stub writes the kernels only under it -- the
# leg's summaries then read 700 where the committed summarizer reads 650.
# shellcheck disable=SC2016
sed -e 's/busy = union_length(intervals) if intervals else 0.0/busy = sum(stop - start for start, stop in intervals) if intervals else 0.0/' \
  "$DEFECTS/xpu_trace_summary.py" >"$DEFECTS/summary_busy.py"
n_busy=$(grep -c 'busy = sum(stop - start' "$DEFECTS/summary_busy.py")
if cmp -s "$DEFECTS/xpu_trace_summary.py" "$DEFECTS/summary_busy.py" || [ "$n_busy" -ne 1 ]; then
  echo "DEFECT_SUMMARY_BUSY: FAIL -- the copy changed $n_busy readings, expected 1"
  bad=$((bad + 1))
else
  mkdir -p "$WORK/busy"
  cp "$REPO_RUNNER" "$WORK/busy/trace_runner.sh"
  cp "$DEFECTS/summary_busy.py" "$WORK/busy/xpu_trace_summary.py"
  mk_state reference-model
  POSTURES=$Q38T
  EXTRA_ENV=(VLLM_TEST_XPU_PROFILER_ACTIVITIES='CPU XPU')
  SCRIPT="$WORK/busy/trace_runner.sh"
  run summary_busy
  SCRIPT=$REPO_RUNNER
  EXTRA_ENV=()
  got=$(busy_values "$LEG")
  if [ "$RC" -eq 0 ] && [ "$got" = 700.0 ]; then
    echo "DEFECT_SUMMARY_BUSY: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_SUMMARY_BUSY: FAIL -- exit $RC; the device busy values the leg's summaries read: [$got], expected 700.0"
    bad=$((bad + 1))
  fi
fi

echo "== DEFECT_SPELLING: a runner that assigns a name its readers spell otherwise is seen"
# The copy misspells one assignment of the configuration census, so the
# name is assigned once and read never; the census must name exactly that
# name; the runner itself, none.
# shellcheck disable=SC2016
sed -e 's/^  C_NSPEC=\$(printf/  C_NSPECS=$(printf/' "$REPO_RUNNER" >"$DEFECTS/misspelled.sh"
n_misspelled=$(grep -c -E '^  C_NSPECS=' "$DEFECTS/misspelled.sh")
if cmp -s "$REPO_RUNNER" "$DEFECTS/misspelled.sh" || [ "$n_misspelled" -ne 1 ] \
  || [ "$(grep -c -E '^  C_NSPEC=' "$DEFECTS/misspelled.sh")" -ne 0 ]; then
  echo "DEFECT_SPELLING: FAIL -- the copy misspells $n_misspelled assignment lines, expected 1"
  bad=$((bad + 1))
else
  # The census reads references, and IFS has none: the runner sets it as a
  # prefix assignment (IFS=,; echo "${ins[*]}"; while IFS= read -r f), which
  # the expansion in the same command consumes. The name is set aside here
  # and in the runner's own census below.
  got=$(var_census "$DEFECTS/misspelled.sh" | grep -v '^IFS$')
  if [ "$got" = C_NSPECS ]; then
    echo "DEFECT_SPELLING: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_SPELLING: FAIL -- the census names [$got] in the misspelled copy, expected C_NSPECS"
    bad=$((bad + 1))
  fi
fi
got=$(var_census "$REPO_RUNNER" | grep -v '^IFS$')
if [ -z "$got" ]; then
  echo "VAR_CENSUS: _OK"
  ok=$((ok + 1))
else
  echo "VAR_CENSUS: FAIL -- the runner assigns and never reads: $got"
  bad=$((bad + 1))
fi

echo "== DEFECT_KERNEL_COUNT: a copy of the runner that counts the buffer instead of reading the window"
# The copy restores the sixth leg's census: the window is the count's delta.
# Under the wrapped buffer's state the copy passes the new reset as none,
# where the committed runner reds (NEG_KERNEL_WRAP).
# shellcheck disable=SC2016
sed -e 's|^    window=.*kernel_events\.txt.*$|    window=$((after > KERNEL_BEFORE ? after - KERNEL_BEFORE : 0))|' "$REPO_RUNNER" >"$DEFECTS/counting.sh"
# shellcheck disable=SC2016
n_counting=$(grep -c 'window=$((after > KERNEL_BEFORE' "$DEFECTS/counting.sh")
if cmp -s "$REPO_RUNNER" "$DEFECTS/counting.sh" || [ "$n_counting" -ne 1 ]; then
  echo "DEFECT_KERNEL_COUNT: FAIL -- the copy changed $n_counting lines, not 1"
  bad=$((bad + 1))
else
  mk_state reference-model
  printf '%s\n' '[    1.000000] stub kernel: the buffer at the preflight' \
    '[    2.000000] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' \
    '[    3.000000] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
  printf '%s\n' '[    9.000000] docker0: port 3(vethcae6c49) entered blocking state' \
    '[   10.000000] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
  POSTURES=$Q38T
  SCRIPT="$DEFECTS/counting.sh"
  run kernel_counting
  SCRIPT=$REPO_RUNNER
  expect DEFECT_KERNEL_COUNT 0 'KERNEL_EVENTS_OK window=0 before=1 after=1 start=3000000 end=10000000 reboot=0' \
    'RUNNER_SUMMARY ok=50 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
