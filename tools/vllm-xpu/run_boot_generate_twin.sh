#!/bin/bash
# tools/vllm-xpu/run_boot_generate_twin.sh -- whole-runner twin of
# run_boot_generate.sh.
#
# Runs the real build-spike runner end to end on this machine, over stubs
# of the three things it touches outside its leg directory: the container
# runtime, the HTTP client (which answers as the reference engine and as
# each fork engine, one on the port at a time), and the device monitor
# (which reports the memory the stub engines hold). The stubs are built at
# run time from the fragments below, live on PATH ahead of the real tools,
# and keep their state in the scratch directory. Every check of the runner
# is exercised clean and with the one defect it exists for; its exit status
# is checked each time. The scratch directory is removed on exit; nothing
# here touches this repository's files, a container, or a device.
#
#   tools/vllm-xpu/run_boot_generate_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one check
# missing, to show that the twin sees the defect); the default is the
# repository's own tools/vllm-xpu/run_boot_generate.sh. The probe the
# runner mounts is the repository's allreduce_probe.py; the stub runtime
# answers for it.
#
# Arms (each on a fresh state and a fresh leg directory; the waits are zero
# so the only sleeps are the one-second poll of a boot that never answers and
# the one-second bound of a probe that never returns; a knob is a file in the
# stubs' state, named in the arm):
#   POS_GREEN          every posture boots, generates once, is censused,
#                      and stops; the ladder is complete; the reference
#                      engine is restored and generates: the exact bytes
#   POS_DETERMINISTIC  a second POS_GREEN run prints the same bytes
#   POS_GREEN_ARGS    (with POS_GREEN) every posture is served with the
#                      arguments its name claims
#   POS_REASONING_FIELD (with POS_GREEN) an answer whole in the chat
#                      protocol's "reasoning" field is a real generation
#   POS_KERNEL_REBOOT_CLEAN a reboot into a clean ring: a green window with
#                      reboot=1 on its line
#   NEG_IMAGE_UNSET    a required input missing: refused, device untouched
#   NEG_OUT_NOT_EMPTY  the leg directory holds a file
#   NEG_IMAGE_MISSING  the image is absent
#   NEG_GPU_COUNT      one card
#   NEG_FORK_RUNNING   a fork container is already running
#   NEG_REFERENCE_DOWN the reference engine is not running
#   NEG_REFERENCE_ID   the reference names another model
#   NEG_POSTURE        an unknown posture name
#   NEG_POLL_ZERO      a poll interval of zero (a division by zero)
#   NEG_MODEL_ABSENT   a checkpoint without config.json
#   NEG_FLAG_DRIFT     the graph posture reports enforce_eager=True
#   NEG_DOCKER_RUN     the container runtime refuses the boot
#   NEG_BOOT_TIMEOUT   the identity never answers
#   NEG_BOOT_EXITED    the container exits on its own
#   NEG_GEN_EMPTY      a 200 with no text and no tokens
#   NEG_SERVE_LOG      the serve log cannot be read (the census is blind)
#   NEG_STOP_FAIL      the stop of a posture's container fails
#   NEG_REF_STOP_FAIL  the reference engine does not stop
#   NEG_QUIESCE_STUCK  a card never frees its memory
#   NEG_MEM_UNREADABLE the monitor's memory read fails (never read as zero)
#   NEG_PROBE_HANG     the probe never returns (the bound fires)
#   NEG_PROBE_SHORT    the ladder stops before the cliff sizes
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
#   NEG_TOOLCHAIN      the toolchain listing fails
#   NEG_RESTORE_FAIL   the restore command fails
#   NEG_RESTORE_ID     the restore returns 0 but the identity is absent
#   NEG_REF_GEN_EMPTY  the restored reference answers an empty generation
#   CHAIN_CONTINUE     the chain leaves the last engine up; no probe, no restore
#   DEFECT_SEEN        a copy of the runner with the generation gate's two
#                      checks deleted passes the empty answer: the twin's
#                      NEG_GEN_EMPTY expectation cannot be met by those bytes
#   DEFECT_MEM_FLOAT   a copy of the runner that prints the memory reading as
#                      read, a fraction, can never quiesce (the first host
#                      launch's bytes): its quiesce goes red under this stub
#   DEFECT_NO_MOUNT    a copy of the runner whose container line mounts no
#                      model root (the second host launch's bytes): every
#                      posture's engine exits at once under this stub, and
#                      no container line carries the mount
#   DEFECT_REASONING_FIELD a copy of the runner whose text filter reads
#                      "content" and "reasoning_content" only (the fourth
#   DEFECT_KERNEL_COUNT a copy of the runner whose window is the count's
#                      delta: the wrapped buffer's new reset passes as none
#                      host launch's bytes) judges that answer empty
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of
# a green run is deterministic, so two runs are compared byte for byte
# before the runner or this twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/run_boot_generate.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
[ -f "$SCRIPT" ] || {
  echo "SCRIPT: FAIL -- $SCRIPT not found"
  exit 2
}
[ -f tools/vllm-xpu/allreduce_probe.py ] || {
  echo "SCRIPT: FAIL -- tools/vllm-xpu/allreduce_probe.py not found"
  exit 2
}
# The runner resolves the probe in its own directory, so the script under
# test must sit beside one (the repository's own does).
[ -f "$(dirname "$SCRIPT")/allreduce_probe.py" ] || {
  echo "SCRIPT: FAIL -- no allreduce_probe.py beside $SCRIPT"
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
MODELS=$WORK/models
LEGS=$WORK/legs
mkdir -p "$BIN" "$MODELS" "$LEGS"
export STUB_STATE=$ST
EXTRA_ENV=()
ok=0
bad=0

write_stubs() {  # the three stubs, on PATH ahead of the real tools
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
    if [ "$entry" = torchrun ]; then
      touch "$ST/probe_running"
      if [ -e "$ST/probe_hang" ]; then sleep 30; fi
      sizes=(); want=0
      for a in "${probe_args[@]:1}"; do
        if [ "$a" = --sizes-mib ]; then want=1; continue; fi
        if [ "$a" = --iters ]; then want=0; continue; fi
        if [ "$want" = 1 ]; then sizes+=("$a"); fi
      done
      echo "PROBE torch=2.15.0+xpu oneccl=2022.1.2 world_size=2"
      for s in "${sizes[@]}"; do
        if [ -e "$ST/probe_short" ] && [ "$s" -ge 20 ]; then continue; fi
        echo "ALLREDUCE mib=$s sec_per_iter=0.001000 correct=1"
      done
      rm -f "$ST/probe_running"
      exit 0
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
      [ "$target" = allreduce-probe ] && rm -f "$ST/probe_running"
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

# The checkpoints: config.json, one weight shard, the tokenizer files.
mk_models() {
  local d
  for d in qwen3.8-27b-fp8 qwen4-35b-a3b-fp8 gemma4-31b; do
    mkdir -p "$MODELS/$d"
    printf '{"architectures":["StubForCausalLM"],"model_type":"stub"}\n' >"$MODELS/$d/config.json"
    printf 'stub\n' >"$MODELS/$d/model.safetensors"
    printf '{}\n' >"$MODELS/$d/tokenizer_config.json"
  done
}

# The serve log each stub engine answers with: the configuration line the
# engine prints once, in the form of VllmConfig.__str__ at the tag (the model
# and cache fields as name=value, the compilation config a dict of the fields
# that were set), with the posture's flags resolved.
canned_log() {  # canned_log <posture> <model> <enforce_eager> <cudagraph_mode> <kv_cache_dtype>
  mkdir -p "$ST/canned"
  printf "INFO 01-01 00:00:00 [vllm.v1.engine.core] Initializing a V1 LLM engine (v0.36.0rc1) with config: model='%s', speculative_config=None, tokenizer='%s', skip_tokenizer_init=False, tokenizer_mode=auto, revision=None, tokenizer_revision=None, trust_remote_code=False, dtype=torch.bfloat16, max_seq_len=32768, download_dir=None, load_format=auto, tensor_parallel_size=2, pipeline_parallel_size=1, data_parallel_size=1, decode_context_parallel_size=1, dcp_comm_backend=na, disable_custom_all_reduce=False, quantization=None, quantization_config=None, enforce_eager=%s, aux_output_config=None, kv_cache_dtype=%s, device_config=xpu, structured_outputs_config=None, observability_config=None, seed=0, served_model_name=None, enable_prefix_caching=True, enable_chunked_prefill=True, pooler_config=None, compilation_config={'custom_ops': [], 'cudagraph_mode': <CUDAGraphMode.%s: '%s'>, 'use_breakable_cudagraph': None}, kernel_config=None\n" "$2" "$2" "$3" "$5" "$4" "$4" >"$ST/canned/$1.log"
}

mk_state() {  # a fresh state: the reference engine up, the canned logs in place, every knob cleared
  NO_IMAGE='' LEG_FILE='' POSTURES=''
  PROBE_TIMEOUT=600 CHAIN=restore EXTRA_ENV=()
  rm -rf "$ST"
  mkdir -p "$ST"
  touch "$ST/reference_up"
  echo reference-stub >"$ST/reference_name"
  echo "$1" >"$ST/reference_model"
  echo '[    1.000000] stub kernel: the buffer at the preflight' >"$ST/dmesg_lines"
  canned_log qwen3.8-27b-fp8_tp2_eager "/models/qwen3.8-27b-fp8" True NONE auto
  canned_log qwen3.8-27b-fp8_tp2_graph_autolen "/models/qwen3.8-27b-fp8" False PIECEWISE auto
  canned_log qwen4-35b-a3b-fp8_tp2_autolen "/models/qwen4-35b-a3b-fp8" False PIECEWISE auto
  canned_log qwen4-35b-a3b-fp8_tp2_eager_autolen "/models/qwen4-35b-a3b-fp8" True NONE auto
  canned_log qwen4-35b-a3b-fp8_tp2_gmu0.96_maxseqs32_autolen "/models/qwen4-35b-a3b-fp8" False PIECEWISE auto
  canned_log gemma-4-31b_tp2_onlinefp8 "/models/gemma4-31b" True NONE auto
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
    VLLM_TEST_XPU_PROBE_TIMEOUT="${PROBE_TIMEOUT:-600}"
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

# ---- the arms -----------------------------------------------------------------

EAGER=qwen3.8-27b-fp8_tp2_eager
GRAPH=qwen3.8-27b-fp8_tp2_graph_autolen
QWEN4=qwen4-35b-a3b-fp8_tp2_autolen
QWEN4_EAGER=qwen4-35b-a3b-fp8_tp2_eager_autolen
QWEN4_96=qwen4-35b-a3b-fp8_tp2_gmu0.96_maxseqs32_autolen
GEMMA=gemma-4-31b_tp2_onlinefp8
NONE=NONE
PIECEWISE=PIECEWISE
REPO_RUNNER=$SCRIPT

# The exact stdout of a green leg over the stubs: every verdict line, in the
# runner's order. Nothing a second run could print differently is on stdout;
# the timings, the container ids, and the logs are in the leg directory.
GREEN_EXPECTED=$(cat <<EOF
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
MODEL_${EAGER}_OK
MODEL_${GRAPH}_OK
MODEL_${QWEN4}_OK
MODEL_${QWEN4_EAGER}_OK
MODEL_${QWEN4_96}_OK
MODEL_${GEMMA}_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
QUIESCE_${EAGER}_OK
BOOT_${EAGER}_OK
GENERATE_${EAGER}_OK n_ok=1
POSTURE_FLAGS_${EAGER}_OK
GRAPH_MODE_${EAGER} version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto
STOP_${EAGER}_OK
QUIESCE_${GRAPH}_OK
BOOT_${GRAPH}_OK
GENERATE_${GRAPH}_OK n_ok=1
POSTURE_FLAGS_${GRAPH}_OK
GRAPH_MODE_${GRAPH} version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=auto
STOP_${GRAPH}_OK
QUIESCE_${QWEN4}_OK
BOOT_${QWEN4}_OK
GENERATE_${QWEN4}_OK n_ok=1
POSTURE_FLAGS_${QWEN4}_OK
GRAPH_MODE_${QWEN4} version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=auto
STOP_${QWEN4}_OK
QUIESCE_${QWEN4_EAGER}_OK
BOOT_${QWEN4_EAGER}_OK
GENERATE_${QWEN4_EAGER}_OK n_ok=1
POSTURE_FLAGS_${QWEN4_EAGER}_OK
GRAPH_MODE_${QWEN4_EAGER} version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto
STOP_${QWEN4_EAGER}_OK
QUIESCE_${QWEN4_96}_OK
BOOT_${QWEN4_96}_OK
GENERATE_${QWEN4_96}_OK n_ok=1
POSTURE_FLAGS_${QWEN4_96}_OK
GRAPH_MODE_${QWEN4_96} version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=auto
STOP_${QWEN4_96}_OK
QUIESCE_${GEMMA}_OK
BOOT_${GEMMA}_OK
GENERATE_${GEMMA}_OK n_ok=1
POSTURE_FLAGS_${GEMMA}_OK
GRAPH_MODE_${GEMMA} version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto
STOP_${GEMMA}_OK
QUIESCE_ALLREDUCE_PROBE_OK
ALLREDUCE_PROBE_OK sizes=8
ALLREDUCE_CLIFF_OK n_ge20mib=5
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=47 fail=0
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

echo "== POS_GREEN: the whole runner, clean"
mk_state reference-model
run green
expect_exact POS_GREEN 0 "$GREEN_EXPECTED"
expect POS_GREEN_STATE 0 '@reference_up' "@!container.$EAGER" "@!container.$GEMMA" '@!probe_running'
# every posture's container line mounts the model root read-only at /models,
# the path the engine serves from (the second host launch's defect)
n_mounted=$(grep -l -F -- "--volume $MODELS:/models:ro" "$LEG"/*/docker_run.txt 2>/dev/null | wc -l)
if [ "$n_mounted" -eq 6 ]; then
  echo "POS_GREEN_MOUNT: _OK"
  ok=$((ok + 1))
else
  echo "POS_GREEN_MOUNT: FAIL -- $n_mounted of 6 container lines carry the model mount"
  bad=$((bad + 1))
fi

# every posture is served with the arguments its name claims -- the variant's
# checkpoint, the XPU override, the recipe's levers, the online quantization
# -- recorded one argument per line in its directory; no graph posture carries
# the eager override (a posture that silently lost an argument would boot
# green over these stubs and red on the hardware)
pos_args_ok=1
while read -r name wanted; do
  for a in $wanted; do
    if ! grep -qxF -- "$a" "$LEG/$name/posture.txt" 2>/dev/null; then
      echo "POS_GREEN_ARGS: FAIL -- $name is served without: $a"
      pos_args_ok=0
    fi
  done
done <<EOF
$EAGER model=/models/qwen3.8-27b-fp8 --enforce-eager
$GRAPH model=/models/qwen3.8-27b-fp8 --max-model-len auto
$QWEN4 model=/models/qwen4-35b-a3b-fp8 --max-model-len auto
$QWEN4_EAGER model=/models/qwen4-35b-a3b-fp8 --max-model-len auto --enforce-eager
$QWEN4_96 model=/models/qwen4-35b-a3b-fp8 --max-model-len auto --gpu-memory-utilization 0.96 --max-num-seqs 32
$GEMMA model=/models/gemma4-31b --quantization fp8_per_tensor --enforce-eager --gpu-memory-utilization 0.9
EOF
for name in $GRAPH $QWEN4 $QWEN4_96; do
  if grep -qxF -- --enforce-eager "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_GREEN_ARGS: FAIL -- $name is served with --enforce-eager"
    pos_args_ok=0
  fi
done
if [ "$pos_args_ok" = 1 ]; then
  echo "POS_GREEN_ARGS: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_DETERMINISTIC: a second run, the same bytes"
mk_state reference-model
run green_again
expect_exact POS_DETERMINISTIC 0 "$GREEN_EXPECTED"

echo "== NEG_IMAGE_UNSET: a required input missing"
mk_state reference-model
NO_IMAGE=1
run image_unset
expect NEG_IMAGE_UNSET 3 'PREFLIGHT: FAIL VLLM_TEST_XPU_IMAGE_unset' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up' "@!container.$EAGER"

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

echo "== NEG_POSTURE: an unknown posture name"
mk_state reference-model
POSTURES=bogus
run posture_unknown
expect NEG_POSTURE 3 'PREFLIGHT: FAIL unknown_posture_bogus' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_POLL_ZERO: a poll interval of zero"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_POLL_INTERVAL=0)
run poll_zero
expect NEG_POLL_ZERO 3 'PREFLIGHT: FAIL POLL_INTERVAL_0' 'RUNNER_SUMMARY ok=0 fail=1' '@reference_up'

echo "== NEG_MODEL_ABSENT: a checkpoint without config.json"
# the qwen4 checkpoint serves three postures: every one is skipped, each
# with its census line and its generation line red
mk_state reference-model
rm -f "$MODELS/qwen4-35b-a3b-fp8/config.json"
run model_absent
expect NEG_MODEL_ABSENT 1 "MODEL_${QWEN4}: FAIL config_absent" "GENERATE_${QWEN4}: FAIL skipped_model_absent" \
  "MODEL_${QWEN4_EAGER}: FAIL config_absent" "GENERATE_${QWEN4_EAGER}: FAIL skipped_model_absent" \
  "MODEL_${QWEN4_96}: FAIL config_absent" "GENERATE_${QWEN4_96}: FAIL skipped_model_absent" \
  'RUNNER_SUMMARY ok=29 fail=6' "!BOOT_${QWEN4}_OK" "!QUIESCE_${QWEN4}_OK" "!QUIESCE_${QWEN4}: FAIL" \
  "BOOT_${EAGER}_OK" 'REFERENCE_RESTORED_OK'
mk_models

echo "== NEG_FLAG_DRIFT: the graph posture reports enforce_eager=True"
mk_state reference-model
canned_log "$GRAPH" "/models/qwen3.8-27b-fp8" True PIECEWISE auto
run flag_drift
expect NEG_FLAG_DRIFT 1 "POSTURE_FLAGS_${GRAPH}: FAIL enforce_eager=True expected=False" "GRAPH_MODE_${GRAPH} version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=auto" 'RUNNER_SUMMARY ok=46 fail=1' "GENERATE_${GRAPH}_OK n_ok=1"

echo "== NEG_DOCKER_RUN: the container runtime refuses the boot"
mk_state reference-model
echo "$EAGER" >"$ST/run_fail"
run docker_run_refused
expect NEG_DOCKER_RUN 1 "BOOT_${EAGER}: FAIL docker_run_rc=125" 'RUNNER_SUMMARY ok=43 fail=1' "!GENERATE_${EAGER}" "!STOP_${EAGER}" "QUIESCE_${EAGER}_OK" "BOOT_${GRAPH}_OK" 'REFERENCE_RESTORED_OK'

echo "== NEG_BOOT_TIMEOUT: the identity never answers"
mk_state reference-model
echo "$QWEN4" >"$ST/boot_fail"
run boot_timeout
expect NEG_BOOT_TIMEOUT 1 "BOOT_${QWEN4}: FAIL timeout" 'RUNNER_SUMMARY ok=43 fail=1' "!GENERATE_${QWEN4}" "BOOT_${QWEN4_EAGER}_OK" 'REFERENCE_RESTORED_OK' "@!container.$QWEN4"

echo "== NEG_BOOT_EXITED: the container exits on its own"
mk_state reference-model
echo "$QWEN4_96" >"$ST/exit_early"
run boot_exited
# both verdict forms of the posture are pinned absent: a boot that exited by
# itself generates nothing, and the leg continues with the next posture
expect NEG_BOOT_EXITED 1 "BOOT_${QWEN4_96}: FAIL container_exited" 'RUNNER_SUMMARY ok=43 fail=1' \
  "!GENERATE_${QWEN4_96}: FAIL" "!GENERATE_${QWEN4_96}_OK" "BOOT_${GEMMA}_OK" 'REFERENCE_RESTORED_OK' "@!exited.$QWEN4_96"

echo "== NEG_GEN_EMPTY: a 200 with no text and no tokens"
mk_state reference-model
echo "$GRAPH" >"$ST/gen_fail"
run gen_empty
expect NEG_GEN_EMPTY 1 "GENERATE_${GRAPH}: FAIL empty_text tokens=0" 'RUNNER_SUMMARY ok=46 fail=1' "POSTURE_FLAGS_${GRAPH}_OK" "STOP_${GRAPH}_OK" 'REFERENCE_RESTORED_OK'

echo "== NEG_SERVE_LOG: the serve log cannot be read"
mk_state reference-model
echo "$QWEN4" >"$ST/logs_fail"
run serve_log
expect NEG_SERVE_LOG 1 "SERVE_LOG_${QWEN4}: FAIL docker_logs_failed" "POSTURE_FLAGS_${QWEN4}: FAIL enforce_eager=na expected=False" "GRAPH_MODE_${QWEN4} version=na enforce_eager=na cudagraph_mode=na use_breakable_cudagraph=na kv_cache_dtype=na" 'RUNNER_SUMMARY ok=46 fail=2' "GENERATE_${QWEN4}_OK n_ok=1" 'REFERENCE_RESTORED_OK'

echo "== NEG_STOP_FAIL: the stop of a posture's container fails"
mk_state reference-model
echo "$QWEN4" >"$ST/stop_fail"
run stop_fail
expect NEG_STOP_FAIL 1 "STOP_${QWEN4}: FAIL rc=1" 'RUNNER_SUMMARY ok=46 fail=1' 'REFERENCE_RESTORED_OK' "@!container.$QWEN4"

echo "== NEG_REF_STOP_FAIL: the reference engine does not stop"
mk_state reference-model
echo reference-stub >"$ST/stop_fail"
run ref_stop_fail
expect NEG_REF_STOP_FAIL 1 'REFERENCE_STOP: FAIL rc=1' "QUIESCE_${EAGER}: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=12 fail=3' "!BOOT_${EAGER}" '!ALLREDUCE_PROBE' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_QUIESCE_STUCK: a card never frees its memory"
mk_state reference-model
touch "$ST/mem_stuck"
run quiesce_stuck
expect NEG_QUIESCE_STUCK 1 "QUIESCE_${EAGER}: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=13 fail=2' "!BOOT_${EAGER}" '!ALLREDUCE_PROBE' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_MEM_UNREADABLE: the device monitor's memory read fails"
mk_state reference-model
touch "$ST/mem_unreadable"
run mem_unreadable
expect NEG_MEM_UNREADABLE 1 "QUIESCE_${EAGER}: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=13 fail=2' "!BOOT_${EAGER}" '!ALLREDUCE_PROBE' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_PROBE_HANG: the probe never returns"
mk_state reference-model
touch "$ST/probe_hang"
PROBE_TIMEOUT=1
run probe_hang
expect NEG_PROBE_HANG 1 'ALLREDUCE_PROBE: FAIL rc=124' 'ALLREDUCE_CLIFF: FAIL rc=124' 'RUNNER_SUMMARY ok=45 fail=2' 'QUIESCE_ALLREDUCE_PROBE_OK' 'QUIESCE_CLOSE_OK' 'REFERENCE_RESTORED_OK' '@!probe_running'

echo "== NEG_PROBE_SHORT: the ladder stops before the cliff sizes"
mk_state reference-model
touch "$ST/probe_short"
run probe_short
expect NEG_PROBE_SHORT 1 'ALLREDUCE_PROBE: FAIL correct=3 of 8' 'ALLREDUCE_CLIFF: FAIL correct=0 of 5' 'RUNNER_SUMMARY ok=45 fail=2' 'REFERENCE_RESTORED_OK'

echo "== NEG_KERNEL_DELTA: a GPU fault in the kernel log during the leg"
mk_state reference-model
touch "$ST/kern_delta"
run kernel_delta
expect NEG_KERNEL_DELTA 1 'KERNEL_EVENTS: FAIL window=6 before=0 after=6 start=1000000 end=1000000 reboot=0' 'RUNNER_SUMMARY ok=46 fail=1' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_DMESG_UNREADABLE: the kernel log cannot be read"
mk_state reference-model
touch "$ST/dmesg_unreadable"
run dmesg_unreadable
expect NEG_DMESG_UNREADABLE 1 'KERNEL_EVENTS: FAIL unreadable' 'RUNNER_SUMMARY ok=46 fail=1' 'REFERENCE_RESTORED_OK'

echo "== NEG_KERNEL_EMPTY: the buffer is empty at the preflight; the window is the whole buffer"
# the stubs hold no line before the leg; the hook's unstamped events are the
# whole buffer at the close, and the census counts them
mk_state reference-model
rm -f "$ST/dmesg_lines"
touch "$ST/kern_delta"
run kernel_empty
expect NEG_KERNEL_EMPTY 1 'KERNEL_EVENTS: FAIL window=6 before=0 after=6 start=none end=none reboot=1' \
  'RUNNER_SUMMARY ok=46 fail=1' 'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_RESET: a reset stamped after the preflight's last line"
# the sixth leg's own bytes: the last line of the buffer at the preflight
# and the reset the count read as none
mk_state reference-model
echo '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
printf '%s\n' '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' \
  '[1376821.977322] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' > "$ST/kern_close"
run kernel_reset
expect NEG_KERNEL_RESET 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=1371459975095 end=1376821977322 reboot=0' \
  'RUNNER_SUMMARY ok=46 fail=1' '!KERNEL_EVENTS_OK'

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
  'RUNNER_SUMMARY ok=46 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_REBOOT: the end stamp is older than the start; the whole buffer is the window"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
run kernel_reboot
expect NEG_KERNEL_REBOOT 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=5000000000 end=5000001 reboot=1' \
  'RUNNER_SUMMARY ok=46 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_CLOSE_UNREADABLE: the close's read of the kernel log fails"
mk_state reference-model
touch "$ST/kern_close_unreadable"
run kernel_close_unreadable
expect NEG_KERNEL_CLOSE_UNREADABLE 1 'KERNEL_EVENTS: FAIL after_unreadable before=0' 'RUNNER_SUMMARY ok=46 fail=1' \
  'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== POS_KERNEL_REBOOT_CLEAN: a reboot into a clean ring is a green window with reboot=1"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] Linux version 6.8.0-stub (gcc 13) #1 SMP' > "$ST/kern_close"
run kernel_reboot_clean
expect POS_KERNEL_REBOOT_CLEAN 0 'KERNEL_EVENTS_OK window=0 before=0 after=0 start=5000000000 end=5000001 reboot=1' 'RUNNER_SUMMARY ok=47 fail=0' 'REFERENCE_RESTORED_OK'

echo "== NEG_TOOLCHAIN: the toolchain listing fails"
mk_state reference-model
touch "$ST/toolchain_fail"
run toolchain
expect NEG_TOOLCHAIN 1 'TOOLCHAIN: FAIL' 'RUNNER_SUMMARY ok=47 fail=1' 'PREFLIGHT_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_RESTORE_FAIL: the restore command fails"
mk_state reference-model
touch "$ST/restore_fail"
run restore_fail
# The failed restore also withholds the reference generation: two green lines
# fewer than the healthy run.
expect NEG_RESTORE_FAIL 2 'REFERENCE_RESTORED: FAIL rc=1 id=none' 'RUNNER_SUMMARY ok=45 fail=1' '!REFERENCE_GENERATION' '@!reference_up'

echo "== NEG_RESTORE_ID: the restore returns 0 but the identity is absent"
mk_state reference-model
touch "$ST/restore_no_identity"
run restore_no_identity
expect NEG_RESTORE_ID 2 'REFERENCE_RESTORED: FAIL rc=0 id=none' 'RUNNER_SUMMARY ok=45 fail=1' '!REFERENCE_GENERATION'

echo "== NEG_REF_GEN_EMPTY: the restored reference answers an empty generation"
mk_state reference-model
touch "$ST/gen_fail_reference"
run ref_gen_empty
expect NEG_REF_GEN_EMPTY 1 'REFERENCE_GENERATION: FAIL empty_text tokens=0' 'RUNNER_SUMMARY ok=46 fail=1' 'REFERENCE_RESTORED_OK'

echo "== CHAIN_CONTINUE: the chain leaves the last engine up"
mk_state reference-model
CHAIN="continue"
run chain_continue
expect CHAIN_CONTINUE 0 "CHAIN_KEEP_${GEMMA} container=vllm-xpu-${GEMMA}" "CHAIN_CONTINUE_OK container=vllm-xpu-${GEMMA}" 'RUNNER_SUMMARY ok=41 fail=0' "!STOP_${GEMMA}" '!ALLREDUCE_PROBE' '!QUIESCE_ALLREDUCE_PROBE' '!REFERENCE_RESTORED' "GENERATE_${GEMMA}_OK n_ok=1" "@container.${GEMMA}" '@!reference_up'

echo "== DEFECT_SEEN: a runner without the generation gate's checks is seen"
# The copy deletes the two lines of generate() that judge the answer; the
# line count must drop by exactly two, or the proof is about other bytes.
# shellcheck disable=SC2016
sed -e '/if \[ -z "\$text" \]; then echo "empty_text tokens=\$tokens"; return 1; fi/d' \
  -e '/if ! is_uint "\$tokens" || ! \[ "\$tokens" -gt 0 \]; then echo "tokens_\$tokens"; return 1; fi/d' \
  "$REPO_RUNNER" >"$WORK/defective.sh"
cp tools/vllm-xpu/allreduce_probe.py "$WORK/"
n_defect=$(( $(wc -l <"$REPO_RUNNER") - $(wc -l <"$WORK/defective.sh") ))
if [ "$n_defect" -ne 2 ]; then
  echo "DEFECT_SEEN: FAIL -- the copy dropped $n_defect lines, not 2"
  bad=$((bad + 1))
else
  mk_state reference-model
  echo "$GRAPH" >"$ST/gen_fail"
  SCRIPT="$WORK/defective.sh"
  run defective
  SCRIPT=$REPO_RUNNER
  expect DEFECT_SEEN 0 "GENERATE_${GRAPH}_OK n_ok=1" 'RUNNER_SUMMARY ok=47 fail=0'
fi

echo "== DEFECT_MEM_FLOAT: a runner that prints the monitor's fraction untruncated is seen"
# The copy restores the launch-1 defect in the one reader of the monitor's
# fraction (the truncating printf "%d" becomes a plain print); the count
# assertion pins the substitution to exactly that line, or the proof is about
# other bytes.
# shellcheck disable=SC2016
sed -e 's/printf "%d", \$5/print $5/' "$REPO_RUNNER" >"$WORK/untruncated.sh"
# shellcheck disable=SC2016
n_untruncated=$(grep -c 'print \$5' "$WORK/untruncated.sh")
if cmp -s "$REPO_RUNNER" "$WORK/untruncated.sh" || [ "$n_untruncated" -ne 1 ]; then
  echo "DEFECT_MEM_FLOAT: FAIL -- the copy changed $n_untruncated lines, not 1"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/allreduce_probe.py "$WORK/"
  mk_state reference-model
  SCRIPT="$WORK/untruncated.sh"
  run mem_float
  SCRIPT=$REPO_RUNNER
  expect DEFECT_MEM_FLOAT 1 "QUIESCE_${EAGER}: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=13 fail=2'
fi

echo "== DEFECT_NO_MOUNT: a runner that serves a model path no mount covers is seen"
# The copy deletes the container line's model mount; the line count must drop
# by exactly one, or the proof is about other bytes. The stub runtime gives
# the container its view: a model path no mount covers exits at once.
# shellcheck disable=SC2016
sed -e '/--volume "\$MODEL_ROOT:\$MODEL_MOUNT:ro"/d' "$REPO_RUNNER" >"$WORK/unmounted.sh"
n_mount=$(( $(wc -l <"$REPO_RUNNER") - $(wc -l <"$WORK/unmounted.sh") ))
if cmp -s "$REPO_RUNNER" "$WORK/unmounted.sh" || [ "$n_mount" -ne 1 ]; then
  echo "DEFECT_NO_MOUNT: FAIL -- the copy dropped $n_mount lines, not 1"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/allreduce_probe.py "$WORK/"
  mk_state reference-model
  SCRIPT="$WORK/unmounted.sh"
  run unmounted
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_MOUNT 1 "QUIESCE_${EAGER}_OK" "BOOT_${EAGER}: FAIL container_exited" "BOOT_${GRAPH}: FAIL container_exited" \
    "BOOT_${QWEN4}: FAIL container_exited" "BOOT_${QWEN4_EAGER}: FAIL container_exited" "BOOT_${QWEN4_96}: FAIL container_exited" "BOOT_${GEMMA}: FAIL container_exited" \
    'RUNNER_SUMMARY ok=23 fail=6' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'
  n_mounted=$(grep -l -F -- "--volume $MODELS:/models:ro" "$LEG"/*/docker_run.txt 2>/dev/null | wc -l)
  if [ "$n_mounted" -eq 0 ]; then
    echo "DEFECT_NO_MOUNT_LINE: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_MOUNT_LINE: FAIL -- $n_mounted container lines carry the model mount"
    bad=$((bad + 1))
  fi
fi

echo "== POS_REASONING_FIELD: an answer whole in the reasoning field is a real generation"
# The chat protocol at the tag names the field "reasoning" and renames the
# deprecated "reasoning_content" on the way out: the fourth host launch's
# gemma answer came whole in it, and a reader of the other two names judged
# the generation empty.
mk_state reference-model
echo "$GRAPH" >"$ST/gen_reasoning"
run reasoning_field
expect POS_REASONING_FIELD 0 "GENERATE_${GRAPH}_OK n_ok=1" 'RUNNER_SUMMARY ok=47 fail=0'

echo "== DEFECT_REASONING_FIELD: a runner that reads content and reasoning_content only is seen"
# The copy restores the earlier text filter; the count assertion pins the
# substitution to exactly that line, or the proof is about other bytes.
# shellcheck disable=SC2016
sed -e 's/(.choices\[0\].message.reasoning \/\/ "") + //' "$REPO_RUNNER" >"$WORK/oldfilter.sh"
# shellcheck disable=SC2016
n_oldfilter=$(grep -c 'message\.reasoning //' "$WORK/oldfilter.sh")
if cmp -s "$REPO_RUNNER" "$WORK/oldfilter.sh" || [ "$n_oldfilter" -ne 0 ]; then
  echo "DEFECT_REASONING_FIELD: FAIL -- the copy still reads the reasoning field in $n_oldfilter lines"
  bad=$((bad + 1))
else
  cp tools/vllm-xpu/allreduce_probe.py "$WORK/"
  mk_state reference-model
  echo "$GRAPH" >"$ST/gen_reasoning"
  SCRIPT="$WORK/oldfilter.sh"
  run oldfilter
  SCRIPT=$REPO_RUNNER
  expect DEFECT_REASONING_FIELD 1 "GENERATE_${GRAPH}: FAIL empty_text tokens=8" 'RUNNER_SUMMARY ok=46 fail=1' 'REFERENCE_RESTORED_OK'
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
  cp tools/vllm-xpu/allreduce_probe.py "$WORK/"
  mk_state reference-model
  printf '%s\n' '[    1.000000] stub kernel: the buffer at the preflight' \
    '[    2.000000] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' \
    '[    3.000000] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
  printf '%s\n' '[    9.000000] docker0: port 3(vethcae6c49) entered blocking state' \
    '[   10.000000] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
  SCRIPT="$WORK/counting.sh"
  run kernel_counting
  SCRIPT=$REPO_RUNNER
  expect DEFECT_KERNEL_COUNT 0 'KERNEL_EVENTS_OK window=0 before=1 after=1 start=3000000 end=10000000 reboot=0' 'RUNNER_SUMMARY ok=47 fail=0' 'REFERENCE_RESTORED_OK'
fi

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
