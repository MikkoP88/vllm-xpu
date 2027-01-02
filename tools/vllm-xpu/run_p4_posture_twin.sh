#!/bin/bash
# tools/vllm-xpu/run_p4_posture_twin.sh -- whole-runner twin of
# run_p4_posture.sh.
#
# Runs the real P4 posture-ladder runner end to end on this machine,
# over stubs of the five things it touches outside its leg directory:
# the container runtime (which answers as the engine), the HTTP client
# (which answers as the engine on the port, or nothing), the device
# monitor (which reports the memory the stub engine holds), the kernel
# log, and the Run-7n client (whose printed lines carry the donor
# client's own forms). The stubs are built at run time from the
# fragments below, live on PATH ahead of the real tools, and keep their
# state in the scratch directory. Every check of the runner is exercised
# clean and with the defect it exists for; its exit status is checked
# each time. The scratch directory is removed on exit; nothing here
# touches this repository's files, a container, or a device.
#
#   tools/vllm-xpu/run_p4_posture_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one check
# missing, to show that the twin sees the defect); the default is the
# repository's own tools/vllm-xpu/run_p4_posture.sh.
#
# Arms (each on a fresh state and a fresh leg directory; the waits are
# zero, so the only sleeps are the one-second polls of a boot that never
# answers and the two-second bound of a client that never returns; a
# knob is a file in the stubs' state, named in the arm):
#   POS_GREEN          all five cells boot, answer the identity, the
#                      Run-7n ladder runs whole per cell, every serve
#                      log carries the acceptance line (every cell runs
#                      MTP), the close frees the device: the exact bytes
#   POS_DETERMINISTIC  a second POS_GREEN run prints the same bytes
#   POS_FILES          the leg directory holds the preflight census with
#                      all five postures, and per cell the container
#                      line, the identity, the per-pass Run-7n logs and
#                      their summaries, the serve snapshots, the serve
#                      log and the acceptance lines
#   POS_DOCKER_LINE    each cell's container line carries the basis
#                      posture and exactly its own delta (the allon line
#                      all four), and no cell's line carries another
#                      cell's flag
#   NEG_IMAGE_UNSET    a required input missing: refused, device
#                      untouched
#   NEG_OUT_NOT_EMPTY  the leg directory holds a file
#   NEG_IMAGE_MISSING  the image is absent
#   NEG_RUN7N_UNREADABLE the client file cannot be read
#   NEG_RUN7N_EMPTY   the client file is empty
#   NEG_PORT_NOT_8000 a port the client's URL never reaches: refused
#   NEG_GPU_COUNT      one card
#   NEG_FORK_RUNNING   a fork container is already running
#   NEG_PORT_HELD      an engine already answers the port
#   NEG_MODEL_ABSENT   no checkpoint at the model root
#   NEG_MODEL_NO_WEIGHTS a checkpoint without weight shards
#   NEG_DOCKER_RUN     the container runtime refuses every boot: five
#                      cell-level reds, the leg still closes
#   NEG_BOOT_EXITED    every cell's container exits on its own; each
#                      cell's serve log still banked
#   NEG_BOOT_TIMEOUT   no cell's identity ever answers: five reds, the
#                      leg still closes
#   NEG_QUIESCE_STUCK  a card never frees its memory: every cell's
#                      quiesce reds, the close's reds with them
#   NEG_RUN7N_HANG     the client never returns (the bound fires per
#                      pass, all fifteen passes red)
#   NEG_RUN7N_CALLFAIL the client prints a call_FAIL line and keeps
#                      going: every pass's gate reads the line
#   NEG_RUN7N_SHORT    the client completes one aggregate and one solo
#                      short, on every pass
#   NEG_RUN7N_NO_DONE  the client ends without its DONE line, every pass
#   NEG_SERVE_LOG      the serve log cannot be read, in every cell
#   NEG_ACCEPTANCE_MISSING the capture320 serve log carries no
#                      acceptance line; the other four cells stay green
#   NEG_KERNEL_DELTA   a GPU fault in the kernel log during the leg
#   NEG_DMESG_UNREADABLE the kernel log cannot be read at the preflight:
#                      the boots stay green, the close reds
#   NEG_KERNEL_CLOSE_UNREADABLE the close's read of the kernel log fails
#   NEG_MEM_UNREADABLE the monitor's memory read fails (never read as
#                      zero)
#   NEG_CLOSE_STUCK   the container stop and removal fail: the
#                      capture320 cell stays green whole, every later
#                      cell's quiesce reds over the device it never
#                      freed, the close's reds with them
#   DEFECT_NO_CALLFAIL a runner without the call_FAIL term in its pass
#                      gate passes the failing client on every pass
#                      (seen)
#   DEFECT_NO_SERVED_NAME a runner whose postures drop the
#                      served-model-name never reaches the identity, in
#                      any cell (seen)
#   DEFECT_NO_PORT_GATE a runner without the port gate runs green on a
#                      port the client's URL never reaches (seen)
#   DEFECT_NO_CELL_CONTINUE a runner that aborts on a cell red (the
#                      ablation's law) stops at the first failed boot
#                      and never reaches the second cell (seen)
#   DEFECT_NO_BOOT_CLEANUP a runner that leaves a failed cell's
#                      container holding the device never frees it for
#                      the next cell: every later cell's quiesce reds
#                      (seen)
#   CHECK_CENSUS       every check name the runner can print is
#                      exercised by some arm of this twin
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of
# a green run is deterministic, so two runs are compared byte for byte
# before the runner or this twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/run_p4_posture.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
[ -f "$SCRIPT" ] || {
  echo "SCRIPT: FAIL -- $SCRIPT not found"
  exit 2
}
# this file's own resolved path: the twin cds to the repository root before
# its first arm, so a relative $0 would stop resolving; the census reads
# the twin through this
TWIN_FILE=$(readlink -f "${BASH_SOURCE[0]}") || TWIN_FILE=${BASH_SOURCE[0]}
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
RUN7N_DIR=$WORK/run7n
mkdir -p "$BIN" "$MODELS" "$LEGS" "$RUN7N_DIR"
export STUB_STATE=$ST
EXTRA_ENV=()
BOOT_TIMEOUT=2
BENCH_TIMEOUT=600
NO_IMAGE=''
ok=0
bad=0

write_stubs() {  # the five stubs, on PATH ahead of the real tools
  cat >"$BIN/docker" <<'EOF'
#!/bin/bash
# stub container runtime; state in $STUB_STATE
set -uo pipefail
ST=${STUB_STATE:?}
cmd=${1:-}
shift || true
resolve() {  # a container id or name to its engine name, or itself
  local n
  n=$(cat "$ST/idmap.$1" 2>/dev/null) || true
  echo "${n:-$1}"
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
    name='' image_seen=0 model='' served='' mounts=() args=()
    while [ $# -gt 0 ]; do
      case "$1" in
        --name | --volume | -v | --env | -e | --publish | -p | --device | --log-driver)
          case "$1" in --name) name=$2 ;; --volume | -v) mounts+=("$2") ;; esac
          shift 2
          ;;
        --detach | -d | --rm | --privileged | --ipc=* | --shm-size=*) shift ;;
        *)
          if [ "$image_seen" = 0 ]; then image_seen=1; shift
          else args+=("$1"); shift; fi
          ;;
      esac
    done
    model=${args[0]:-}
    if [ -e "$ST/container.pre" ] || ls "$ST"/container.* >/dev/null 2>&1; then
      echo "docker: Error response from daemon: Bind for 0.0.0.0:8000 failed: port is already allocated" >&2
      exit 125
    fi
    if [ -e "$ST/run_fail" ]; then
      echo "docker: Error response from daemon: driver failed programming external connectivity" >&2
      exit 125
    fi
    n=${name#vllm-xpu-}
    # the container's view: a model path no mount covers does not exist in
    # it, and the engine exits at once
    if ! mounted "$model"; then
      echo "stub engine: $model is under no mount; exiting" >"$ST/canned/$n.log"
      touch "$ST/exited.$n"
      cid="c0ffee$(printf '%s' "$name" | cksum | cut -c1-8)"
      echo "$n" >"$ST/idmap.$cid"
      echo "$cid"
      exit 0
    fi
    # the id the engine publishes: the served-model-name of the line, or
    # the model path when the line names none (the donor client names the
    # bare model in every request, so the line must name it)
    served=$model
    sa_prev=0
    for sa in "${args[@]:1}"; do
      if [ "$sa_prev" = 1 ]; then served=$sa; sa_prev=0; fi
      [ "$sa" = --served-model-name ] && sa_prev=1
    done
    touch "$ST/container.$n"
    echo "$served" >"$ST/served_model"
    echo "$n" >"$ST/last_container"
    if [ -e "$ST/kern_delta" ]; then
      echo "[    9.000000] Engine reset on stub card" >>"$ST/dmesg_lines"
    fi
    if [ -e "$ST/kern_close_unreadable" ]; then touch "$ST/dmesg_unreadable"; fi
    cid="c0ffee$(printf '%s' "$name" | cksum | cut -c1-8)"
    echo "$n" >"$ST/idmap.$cid"
    if [ -e "$ST/exit_early" ]; then
      rm -f "$ST/container.$n"
      touch "$ST/exited.$n"
    fi
    echo "$cid"
    ;;
  inspect)
    fmt='' target=''
    for a in "$@"; do
      case "$a" in -f | --format) continue ;; esac
      if [ "${a#*\{}" != "$a" ]; then fmt=$a; else target=$a; fi
    done
    target=$(resolve "$target")
    if [ -e "$ST/container.$target" ]; then echo true; else echo false; fi
    ;;
  logs)
    target=$(resolve "${@: -1}")
    if [ -e "$ST/logs_fail" ]; then exit 1; fi
    if [ -e "$ST/no_acceptance" ] && [ -f "$ST/canned/$target-noaccept.log" ]; then
      cat "$ST/canned/$target-noaccept.log"
    elif [ -f "$ST/canned/$target.log" ]; then
      cat "$ST/canned/$target.log"
    else echo "stub serve log for $target"; fi
    ;;
  stop)
    target=$(resolve "${@: -1}")
    if [ -e "$ST/close_stuck" ]; then exit 1; fi
    rm -f "$ST/container.$target"
    ;;
  rm)
    for target in "$@"; do
      [ "$target" = -f ] && continue
      if [ -e "$ST/close_stuck" ]; then exit 1; fi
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
# stub HTTP client: the engine on the port answers, or nothing does
set -uo pipefail
ST=${STUB_STATE:?}
url=''
while [ $# -gt 0 ]; do
  case "$1" in
    -o | -m) shift 2 ;;
    -s) shift ;;
    *) url=$1; shift ;;
  esac
done
up=0
ls "$ST"/container.* >/dev/null 2>&1 && up=1
model=''
if [ "$up" = 1 ]; then model=$(cat "$ST/served_model" 2>/dev/null)
elif [ -e "$ST/port_held_id" ]; then model=$(cat "$ST/port_held_id")
fi
if [ -z "$model" ] || { [ "$up" = 1 ] && [ -e "$ST/boot_fail" ]; }; then
  exit 7
fi
case "$url" in
  */v1/models)
    printf '{"object":"list","data":[{"id":"%s"}]}' "$model"
    ;;
  *) exit 7 ;;
esac
EOF
  cat >"$BIN/xpu-smi" <<'EOF'
#!/bin/bash
# stub device monitor: two cards, busy while an engine holds them
set -uo pipefail
ST=${STUB_STATE:?}
used=100
if ls "$ST"/container.* >/dev/null 2>&1 || [ -e "$ST/mem_stuck" ]; then used=32000; fi
case "${1:-}" in
  --query-gpu=*)
    echo "index, name, memory.used (MiB), memory.total (MiB)"
    echo "0, Stub Card, $used.4375, 32656"
    [ -e "$ST/gpu_count_1" ] || echo "1, Stub Card, $used.4375, 32656"
    ;;
  dump)
    # the host's real data line: nine fields, the fifth a fraction
    # (43.08203125 for 43 MiB); an unreadable monitor prints nothing
    # and fails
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
  cat >"$BIN/python3" <<'EOF'
#!/bin/bash
# stub Run-7n client: the donor client's own printed forms (its
# bench_run7n.py: the header, the two aggregate lines, the two solo
# lines, the DONE line; a failing call prints call_FAIL and the client
# keeps going, its exit code 0 either way)
ST=${STUB_STATE:?}
if [ -e "$ST/run7n_hang" ]; then sleep 30; fi
echo "=== bench_run7n (cert16s4 methodology replica) temp=0.0 thinking=off sampling={'top_p': 0.95, 'top_k': 20, 'min_p': 0.0, 'presence_penalty': 0.0, 'repetition_penalty': 1.0} ==="
if [ -e "$ST/run7n_fail" ]; then
  echo "call_FAIL HTTPError: HTTP Error 404: Not Found"
  echo "agg4x256#1 wall=0.00s aggregate=0.00 tok/s ok_streams=0/4 []"
  echo "agg4x256#2 wall=0.00s aggregate=0.00 tok/s ok_streams=0/4 []"
  echo "solo200 n=0 dt=0.00s tps=0.00"
  echo "solo200 n=0 dt=0.00s tps=0.00"
elif [ -e "$ST/run7n_short" ]; then
  echo "agg4x256#1 wall=5.64s aggregate=181.81 tok/s ok_streams=4/4 [256tok/5.6s 256tok/5.6s 256tok/5.6s 256tok/5.6s]"
  echo "solo200 n=200 dt=2.66s tps=75.19"
else
  echo "agg4x256#1 wall=5.64s aggregate=181.81 tok/s ok_streams=4/4 [256tok/5.6s 256tok/5.6s 256tok/5.6s 256tok/5.6s]"
  echo "agg4x256#2 wall=5.24s aggregate=195.42 tok/s ok_streams=4/4 [256tok/5.2s 256tok/5.2s 256tok/5.2s 256tok/5.2s]"
  echo "solo200 n=200 dt=2.66s tps=75.19"
  echo "solo200 n=200 dt=2.67s tps=74.91"
fi
[ -e "$ST/run7n_no_done" ] || echo "BENCH_RUN7N_DONE"
exit 0
EOF
  chmod +x "$BIN"/*
}

# The checkpoint: config.json, one weight shard, the tokenizer files.
mk_models() {
  mkdir -p "$MODELS/qwen3.8-27b-fp8"
  printf '{"architectures":["StubForCausalLM"],"model_type":"stub","quantization_config":{"quant_method":"fp8"}}\n' \
    >"$MODELS/qwen3.8-27b-fp8/config.json"
  printf 'stub\n' >"$MODELS/qwen3.8-27b-fp8/model.safetensors"
  printf '{}\n' >"$MODELS/qwen3.8-27b-fp8/tokenizer_config.json"
}

# The serve log each stub engine answers with: the configuration line
# the engine prints once, and the spec-decode acceptance line the Run-7n
# traffic draws from it -- the forms the predecessor's own legs banked
# (the APIServer's metrics line, metrics.py at the tag). Every cell runs
# MTP, so one shared spec-on body serves all five target names; the
# capture320 -noaccept variant is the poison the acceptance gate exists
# to red on.
mk_state() {
  rm -rf "$ST"
  mkdir -p "$ST/canned"
  echo '[    1.000000] stub kernel: the buffer at the preflight' >"$ST/dmesg_lines"
  {
    echo "INFO 01-01 00:00:00 [vllm.v1.engine.core] Initializing a V1 LLM engine (v0.36.0rc1) with config: model='/models/qwen3.8-27b-fp8', speculative_config=SpeculativeConfig(method='mtp', num_spec_tokens=3), kv_cache_dtype=fp8, served_model_name='qwen3.8-27b-fp8'"
    echo "INFO 01-01 00:00:00 [vllm.v1.engine.core] Engine booted on the stub cards"
    echo "(APIServer pid=13) INFO 01-01 00:00:00 [metrics.py:120] SpecDecoding metrics: Mean acceptance length: 5.32, Accepted throughput: 19.32 tokens/s, Drafted throughput: 22.37 tokens/s, Accepted: 773 tokens, Drafted: 895 tokens, Per-position acceptance rate: 0.961, 0.961, 0.961, 0.955, 0.480, Avg Draft acceptance rate: 86.4%"
  } >"$ST/canned/posture-spec-on.log"
  for t in p4-posture-capture320 p4-posture-probdraft \
           p4-posture-block64 p4-posture-ssmfp16 p4-posture-allon; do
    cp "$ST/canned/posture-spec-on.log" "$ST/canned/$t.log"
  done
  head -2 "$ST/canned/posture-spec-on.log" \
    >"$ST/canned/p4-posture-capture320-noaccept.log"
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
  local s="${RUN_SCRIPT:-$SCRIPT}"
  local env=(env PATH="$BIN:$PATH"
    VLLM_TEST_XPU_OUT="$LEG"
    VLLM_TEST_XPU_RUN7N="${RUN7N_FILE:-$RUN7N_DIR/bench_run7n.py}"
    VLLM_TEST_XPU_MODEL_ROOT="${MODEL_ROOT_OVERRIDE:-$MODELS}"
    VLLM_TEST_XPU_POLL_INTERVAL=1
    VLLM_TEST_XPU_BOOT_TIMEOUT="${BOOT_TIMEOUT:-2}"
    VLLM_TEST_XPU_QUIESCE_TIMEOUT=0
    VLLM_TEST_XPU_SETTLE=0
    VLLM_TEST_XPU_BENCH_TIMEOUT="${BENCH_TIMEOUT:-600}")
  [ "${NO_IMAGE:-}" = 1 ] || env+=(VLLM_TEST_XPU_IMAGE=twin-image:stub)
  [ -z "${PORT_OVERRIDE:-}" ] || env+=("VLLM_TEST_XPU_PORT=$PORT_OVERRIDE")
  env+=("${EXTRA_ENV[@]}" "$s")
  # a copy written by redirection is executable on the MSYS substrate (a
  # new NTFS file maps to 755) and not on Linux (umask 022 -> 644: env:
  # ... Permission denied, exit 126); the twin sets the bit on its own
  # copy here, as the head does for its stubs -- the repo runner is 755
  # already, so this never touches it
  [ -x "$s" ] || chmod +x "$s"
  OUT=$("${env[@]}" 2>&1)
  RC=$?
}

expect() {  # expect <label> <status> <line>...: the status matches; each fixed line is in $OUT; `!` must be absent from it
  local label="$1" want="$2" line miss=0
  shift 2
  if [ "$RC" != "$want" ]; then
    echo "$label: FAIL -- exit $RC, expected $want"
    show_out
    bad=$((bad + 1))
    return
  fi
  for line in "$@"; do
    if [ "${line#!}" != "$line" ]; then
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

# The setup: the stubs on PATH, the checkpoint, the client stand-in. The
# stubs must be the tools the runner finds: a real tool of the same name
# further on PATH would be driven instead, so each lookup is checked to
# resolve inside the scratch directory before the first arm.
write_stubs
mk_models
printf '# stub stand-in for the read-only donor client (the leg records\n# its md5; its printed lines come from the stub python3)\n' \
  >"$RUN7N_DIR/bench_run7n.py"
stub_ok=1
for t in docker curl xpu-smi dmesg python3; do
  found=$(PATH="$BIN:$PATH" command -v "$t")
  if [ "$found" != "$BIN/$t" ]; then
    echo "STUBS_ON_PATH: FAIL -- $t resolves to ${found:-nothing}, not $BIN/$t"
    stub_ok=0
  fi
done
if [ "$stub_ok" = 1 ]; then
  echo "STUBS_ON_PATH: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

# ---- the arms ------------------------------------------------------------
mk_state
run pos_green
expect POS_GREEN 0 \
  "GPU_COUNT_OK n=2" \
  "PREFLIGHT_OK image=twin-image:stub served_id=qwen3.8-27b-fp8 repeats=3" \
  "QUIESCE_CAPTURE320_OK" \
  "BOOT_CAPTURE320_OK identity=qwen3.8-27b-fp8" \
  "RUN7N_CAPTURE320_P1_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_CAPTURE320_P2_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_CAPTURE320_P3_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "SERVE_CAPTURE320_OK lines=3" \
  "ACCEPT_CAPTURE320_OK lines=1" \
  "QUIESCE_PROBDRAFT_OK" \
  "BOOT_PROBDRAFT_OK identity=qwen3.8-27b-fp8" \
  "RUN7N_PROBDRAFT_P1_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_PROBDRAFT_P2_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_PROBDRAFT_P3_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "SERVE_PROBDRAFT_OK lines=3" \
  "ACCEPT_PROBDRAFT_OK lines=1" \
  "QUIESCE_BLOCK64_OK" \
  "BOOT_BLOCK64_OK identity=qwen3.8-27b-fp8" \
  "RUN7N_BLOCK64_P1_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_BLOCK64_P2_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_BLOCK64_P3_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "SERVE_BLOCK64_OK lines=3" \
  "ACCEPT_BLOCK64_OK lines=1" \
  "QUIESCE_SSMFP16_OK" \
  "BOOT_SSMFP16_OK identity=qwen3.8-27b-fp8" \
  "RUN7N_SSMFP16_P1_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_SSMFP16_P2_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_SSMFP16_P3_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "SERVE_SSMFP16_OK lines=3" \
  "ACCEPT_SSMFP16_OK lines=1" \
  "QUIESCE_ALLON_OK" \
  "BOOT_ALLON_OK identity=qwen3.8-27b-fp8" \
  "RUN7N_ALLON_P1_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_ALLON_P2_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "RUN7N_ALLON_P3_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "SERVE_ALLON_OK lines=3" \
  "ACCEPT_ALLON_OK lines=1" \
  "KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0" \
  "KERNEL_RINGS dropped reason=clean" \
  "QUIESCE_CLOSE_OK" \
  "CHAIN_STOPPED_OK device=free" \
  "RUNNER_SUMMARY ok=40 fail=0" \
  "!KERNEL_RINGS kept"

printf '%s\n' "$OUT" >"$WORK/out1"
mk_state
run pos_det
printf '%s\n' "$OUT" >"$WORK/out2"
if cmp -s "$WORK/out1" "$WORK/out2"; then
  echo "POS_DETERMINISTIC: _OK"
  ok=$((ok + 1))
else
  echo "POS_DETERMINISTIC: FAIL -- the two green runs differ"
  diff "$WORK/out1" "$WORK/out2" | head -20
  bad=$((bad + 1))
fi

mk_state
run pos_files
files_ok=1
for f in preflight/started_at.txt preflight/docker_version.txt \
  preflight/image.txt preflight/gpus.csv preflight/model.txt \
  preflight/run7n_md5.txt preflight/disk.txt \
  runner_sha256.txt quiesce.log timeline.txt; do
  if [ ! -s "$LEGS/pos_files/$f" ]; then
    echo "POS_FILES: FAIL -- the leg directory lacks: $f"
    files_ok=0
  fi
done
for cell in capture320 probdraft block64 ssmfp16 allon; do
  if [ ! -s "$LEGS/pos_files/preflight/posture_$cell.txt" ]; then
    echo "POS_FILES: FAIL -- the leg directory lacks: preflight/posture_$cell.txt"
    files_ok=0
  fi
  for f in boot/docker_run.txt boot/container_id.txt \
    boot/boot_seconds.txt boot/identity.json \
    boot/device_memory_after_boot.csv \
    run7n_p1.log run7n_p1_rc.txt \
    run7n_p1_summary.txt serve_snap_p1.txt \
    run7n_p2_summary.txt serve_snap_p2.txt \
    run7n_p3_summary.txt serve_snap_p3.txt \
    serve.log acceptance.txt; do
    if [ ! -s "$LEGS/pos_files/cell-$cell/$f" ]; then
      echo "POS_FILES: FAIL -- the leg directory lacks: cell-$cell/$f"
      files_ok=0
    fi
  done
  for p in 1 2 3; do
    if grep -qF 'call_FAIL' "$LEGS/pos_files/cell-$cell/run7n_p$p.log"; then
      echo "POS_FILES: FAIL -- the $cell pass $p log carries a failing call"
      files_ok=0
    fi
  done
done
# a clean leg's kernel window is zero lines: the file must exist, and
# its emptiness is the green fact, never a lack
if [ ! -f "$LEGS/pos_files/close/kernel_events.txt" ]; then
  echo "POS_FILES: FAIL -- the leg directory lacks: close/kernel_events.txt"
  files_ok=0
fi
if [ "$files_ok" = 1 ]; then
  echo "POS_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

mk_state
run pos_line
line_ok=1
# every cell's line carries the whole basis posture
for cell in capture320 probdraft block64 ssmfp16 allon; do
  for f in --tensor-parallel-size\ 2 --kv-cache-dtype\ fp8 \
    --max-num-seqs\ 64 --served-model-name\ qwen3.8-27b-fp8 \
    --speculative-config num_speculative_tokens \
    --env\ VLLM_USE_RUST_FRONTEND=1 --publish\ 8000:8000 \
    /models/qwen3.8-27b-fp8 twin-image:stub; do
    if ! grep -qF -- "$f" "$LEGS/pos_line/cell-$cell/boot/docker_run.txt"; then
      echo "POS_DOCKER_LINE: FAIL -- the $cell container line lacks: $f"
      line_ok=0
    fi
  done
done
# and exactly its own delta (the allon line carries all four)
for pair in \
  'capture320 --compilation-config' \
  'capture320 FULL_DECODE_ONLY' \
  'capture320 cudagraph_capture_sizes' \
  'probdraft draft_sample_method' \
  'probdraft probabilistic' \
  'block64 --block-size 64' \
  'ssmfp16 --mamba-ssm-cache-dtype float16' \
  'allon --compilation-config' \
  'allon FULL_DECODE_ONLY' \
  'allon cudagraph_capture_sizes' \
  'allon draft_sample_method' \
  'allon probabilistic' \
  'allon --block-size 64' \
  'allon --mamba-ssm-cache-dtype float16'; do
  cell=${pair%% *}; tok=${pair#* }
  if ! grep -qF -- "$tok" "$LEGS/pos_line/cell-$cell/boot/docker_run.txt"; then
    echo "POS_DOCKER_LINE: FAIL -- the $cell container line lacks: $tok"
    line_ok=0
  fi
done
# and never another cell's flag
for pair in \
  'capture320 --block-size' \
  'capture320 --mamba-ssm-cache-dtype' \
  'capture320 draft_sample_method' \
  'probdraft --compilation-config' \
  'probdraft --block-size' \
  'probdraft --mamba-ssm-cache-dtype' \
  'block64 --compilation-config' \
  'block64 --mamba-ssm-cache-dtype' \
  'block64 draft_sample_method' \
  'ssmfp16 --compilation-config' \
  'ssmfp16 --block-size' \
  'ssmfp16 draft_sample_method'; do
  cell=${pair%% *}; tok=${pair#* }
  if grep -qF -- "$tok" "$LEGS/pos_line/cell-$cell/boot/docker_run.txt"; then
    echo "POS_DOCKER_LINE: FAIL -- the $cell container line carries another cell's flag: $tok"
    line_ok=0
  fi
done
if [ "$line_ok" = 1 ]; then
  echo "POS_DOCKER_LINE: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

mk_state
NO_IMAGE=1
run neg_image_unset
NO_IMAGE=''
expect NEG_IMAGE_UNSET 3 \
  "PREFLIGHT: FAIL image_unset" \
  "RUNNER_SUMMARY ok=0 fail=1" \
  "!BOOT_CAPTURE320_OK"

mk_state
LEG_FILE=1
run neg_out
LEG_FILE=''
expect NEG_OUT_NOT_EMPTY 3 \
  "PREFLIGHT: FAIL OUT_not_empty"

mk_state
touch "$ST/image_missing"
run neg_image_missing
expect NEG_IMAGE_MISSING 3 \
  "PREFLIGHT: FAIL image_absent"

mk_state
RUN7N_FILE=$RUN7N_DIR/absent.py
run neg_run7n_unreadable
RUN7N_FILE=''
expect NEG_RUN7N_UNREADABLE 3 \
  "PREFLIGHT: FAIL run7n_unreadable"

mk_state
: >"$RUN7N_DIR/empty.py"
RUN7N_FILE=$RUN7N_DIR/empty.py
run neg_run7n_empty
RUN7N_FILE=''
expect NEG_RUN7N_EMPTY 3 \
  "PREFLIGHT: FAIL run7n_empty"

mk_state
PORT_OVERRIDE=8001
run neg_port
PORT_OVERRIDE=''
expect NEG_PORT_NOT_8000 3 \
  "PREFLIGHT: FAIL port_not_8000_8001" \
  "!BOOT_CAPTURE320_OK"

mk_state
touch "$ST/gpu_count_1"
run neg_gpu_count
expect NEG_GPU_COUNT 3 \
  "PREFLIGHT: FAIL gpu_count_1"

mk_state
touch "$ST/container.pre"
run neg_fork_running
expect NEG_FORK_RUNNING 3 \
  "PREFLIGHT: FAIL fork_container_running"

mk_state
echo other-model >"$ST/port_held_id"
run neg_port_held
expect NEG_PORT_HELD 3 \
  "PREFLIGHT: FAIL port_held_by_other-model"

mk_state
mkdir -p "$WORK/models_none"
MODEL_ROOT_OVERRIDE=$WORK/models_none
run neg_model_absent
MODEL_ROOT_OVERRIDE=''
expect NEG_MODEL_ABSENT 3 \
  "PREFLIGHT: FAIL model_absent"

mk_state
mkdir -p "$WORK/models_now/qwen3.8-27b-fp8"
printf '{"architectures":["StubForCausalLM"],"model_type":"stub"}\n' \
  >"$WORK/models_now/qwen3.8-27b-fp8/config.json"
MODEL_ROOT_OVERRIDE=$WORK/models_now
run neg_model_no_weights
MODEL_ROOT_OVERRIDE=''
expect NEG_MODEL_NO_WEIGHTS 3 \
  "PREFLIGHT: FAIL model_no_weights"

mk_state
touch "$ST/run_fail"
run neg_docker_run
expect NEG_DOCKER_RUN 1 \
  "QUIESCE_CAPTURE320_OK" \
  "BOOT_CAPTURE320: FAIL docker_run_rc=125" \
  "QUIESCE_PROBDRAFT_OK" \
  "BOOT_PROBDRAFT: FAIL docker_run_rc=125" \
  "QUIESCE_BLOCK64_OK" \
  "BOOT_BLOCK64: FAIL docker_run_rc=125" \
  "QUIESCE_SSMFP16_OK" \
  "BOOT_SSMFP16: FAIL docker_run_rc=125" \
  "QUIESCE_ALLON_OK" \
  "BOOT_ALLON: FAIL docker_run_rc=125" \
  "KERNEL_RINGS kept reason=fail" \
  "QUIESCE_CLOSE_OK" \
  "CHAIN_STOPPED_OK device=free" \
  "RUNNER_SUMMARY ok=10 fail=5" \
  "!BOOT_CAPTURE320_OK"

mk_state
touch "$ST/exit_early"
run neg_boot_exited
expect NEG_BOOT_EXITED 1 \
  "BOOT_CAPTURE320: FAIL container_exited" \
  "BOOT_PROBDRAFT: FAIL container_exited" \
  "BOOT_BLOCK64: FAIL container_exited" \
  "BOOT_SSMFP16: FAIL container_exited" \
  "BOOT_ALLON: FAIL container_exited" \
  "KERNEL_RINGS kept reason=fail" \
  "RUNNER_SUMMARY ok=10 fail=5"
if [ -s "$LEGS/neg_boot_exited/cell-capture320/boot/serve.log" ]; then
  echo "NEG_BOOT_EXITED_LOG: _OK"
  ok=$((ok + 1))
else
  echo "NEG_BOOT_EXITED_LOG: FAIL -- the exited boot's serve log was not banked"
  bad=$((bad + 1))
fi

mk_state
touch "$ST/boot_fail"
BOOT_TIMEOUT=1
run neg_boot_timeout
BOOT_TIMEOUT=2
expect NEG_BOOT_TIMEOUT 1 \
  "BOOT_CAPTURE320: FAIL identity_timeout" \
  "BOOT_PROBDRAFT: FAIL identity_timeout" \
  "BOOT_BLOCK64: FAIL identity_timeout" \
  "BOOT_SSMFP16: FAIL identity_timeout" \
  "BOOT_ALLON: FAIL identity_timeout" \
  "QUIESCE_CLOSE_OK" \
  "RUNNER_SUMMARY ok=10 fail=5"

mk_state
touch "$ST/mem_stuck"
run neg_quiesce_stuck
expect NEG_QUIESCE_STUCK 1 \
  "QUIESCE_CAPTURE320: FAIL timeout" \
  "QUIESCE_PROBDRAFT: FAIL timeout" \
  "QUIESCE_BLOCK64: FAIL timeout" \
  "QUIESCE_SSMFP16: FAIL timeout" \
  "QUIESCE_ALLON: FAIL timeout" \
  "KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0" \
  "KERNEL_RINGS kept reason=fail" \
  "QUIESCE_CLOSE: FAIL timeout" \
  "CHAIN_STOPPED: FAIL device=not_free" \
  "!CHAIN_STOPPED_OK" \
  "RUNNER_SUMMARY ok=3 fail=7"

mk_state
touch "$ST/run7n_hang"
BENCH_TIMEOUT=2
run neg_run7n_hang
BENCH_TIMEOUT=600
expect NEG_RUN7N_HANG 1 \
  "RUN7N_CAPTURE320_P1: FAIL rc=124 done=0 solo=0 agg=0 call_fail=0" \
  "RUN7N_CAPTURE320_P3: FAIL rc=124 done=0 solo=0 agg=0 call_fail=0" \
  "RUN7N_ALLON_P1: FAIL rc=124 done=0 solo=0 agg=0 call_fail=0" \
  "RUN7N_ALLON_P3: FAIL rc=124 done=0 solo=0 agg=0 call_fail=0" \
  "SERVE_CAPTURE320_OK lines=3" \
  "ACCEPT_CAPTURE320_OK lines=1" \
  "SERVE_ALLON_OK lines=3" \
  "ACCEPT_ALLON_OK lines=1" \
  "RUNNER_SUMMARY ok=25 fail=15"

mk_state
touch "$ST/run7n_fail"
run neg_run7n_callfail
expect NEG_RUN7N_CALLFAIL 1 \
  "RUN7N_CAPTURE320_P1: FAIL rc=0 done=1 solo=2 agg=2 call_fail=1" \
  "RUN7N_ALLON_P3: FAIL rc=0 done=1 solo=2 agg=2 call_fail=1" \
  "SERVE_CAPTURE320_OK lines=3" \
  "ACCEPT_CAPTURE320_OK lines=1" \
  "RUNNER_SUMMARY ok=25 fail=15"

mk_state
touch "$ST/run7n_short"
run neg_run7n_short
expect NEG_RUN7N_SHORT 1 \
  "RUN7N_CAPTURE320_P1: FAIL rc=0 done=1 solo=1 agg=1 call_fail=0" \
  "RUN7N_ALLON_P1: FAIL rc=0 done=1 solo=1 agg=1 call_fail=0" \
  "RUNNER_SUMMARY ok=25 fail=15"

mk_state
touch "$ST/run7n_no_done"
run neg_run7n_no_done
expect NEG_RUN7N_NO_DONE 1 \
  "RUN7N_CAPTURE320_P1: FAIL rc=0 done=0 solo=2 agg=2 call_fail=0" \
  "RUN7N_ALLON_P1: FAIL rc=0 done=0 solo=2 agg=2 call_fail=0" \
  "RUNNER_SUMMARY ok=25 fail=15"

mk_state
touch "$ST/logs_fail"
run neg_serve_log
expect NEG_SERVE_LOG 1 \
  "SERVE_CAPTURE320: FAIL docker_logs_failed" \
  "SERVE_PROBDRAFT: FAIL docker_logs_failed" \
  "SERVE_BLOCK64: FAIL docker_logs_failed" \
  "SERVE_SSMFP16: FAIL docker_logs_failed" \
  "SERVE_ALLON: FAIL docker_logs_failed" \
  "!ACCEPT_CAPTURE320_OK" \
  "!ACCEPT_ALLON_OK" \
  "RUNNER_SUMMARY ok=30 fail=5"

mk_state
touch "$ST/no_acceptance"
run neg_acceptance
expect NEG_ACCEPTANCE_MISSING 1 \
  "RUN7N_CAPTURE320_P1_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=0" \
  "SERVE_CAPTURE320_OK lines=2" \
  "ACCEPT_CAPTURE320: FAIL lines=0" \
  "SERVE_PROBDRAFT_OK lines=3" \
  "ACCEPT_PROBDRAFT_OK lines=1" \
  "SERVE_ALLON_OK lines=3" \
  "ACCEPT_ALLON_OK lines=1" \
  "RUNNER_SUMMARY ok=39 fail=1"

mk_state
touch "$ST/kern_delta"
run neg_kernel_delta
expect NEG_KERNEL_DELTA 1 \
  "KERNEL_EVENTS: FAIL window=5 before=0 after=5 start=1000000 end=9000000 reboot=0" \
  "KERNEL_RINGS kept reason=window" \
  "RUNNER_SUMMARY ok=39 fail=1"

mk_state
touch "$ST/dmesg_unreadable"
run neg_dmesg_unreadable
expect NEG_DMESG_UNREADABLE 1 \
  "BOOT_CAPTURE320_OK identity=qwen3.8-27b-fp8" \
  "BOOT_ALLON_OK identity=qwen3.8-27b-fp8" \
  "KERNEL_EVENTS: FAIL unreadable" \
  "KERNEL_RINGS kept reason=unreadable" \
  "RUNNER_SUMMARY ok=39 fail=1"

mk_state
touch "$ST/kern_close_unreadable"
run neg_kernel_close_unreadable
expect NEG_KERNEL_CLOSE_UNREADABLE 1 \
  "KERNEL_EVENTS: FAIL after_unreadable before=0" \
  "KERNEL_RINGS kept reason=unreadable" \
  "RUNNER_SUMMARY ok=39 fail=1"

mk_state
touch "$ST/mem_unreadable"
run neg_mem_unreadable
expect NEG_MEM_UNREADABLE 1 \
  "QUIESCE_CAPTURE320: FAIL timeout" \
  "QUIESCE_PROBDRAFT: FAIL timeout" \
  "QUIESCE_ALLON: FAIL timeout" \
  "KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0" \
  "KERNEL_RINGS kept reason=fail" \
  "QUIESCE_CLOSE: FAIL timeout" \
  "CHAIN_STOPPED: FAIL device=not_free" \
  "!CHAIN_STOPPED_OK" \
  "RUNNER_SUMMARY ok=3 fail=7"
if grep -q 'used0=na' "$LEGS/neg_mem_unreadable/quiesce.log"; then
  echo "NEG_MEM_UNREADABLE_LOG: _OK"
  ok=$((ok + 1))
else
  echo "NEG_MEM_UNREADABLE_LOG: FAIL -- the quiesce log never recorded the failed read"
  bad=$((bad + 1))
fi

mk_state
touch "$ST/close_stuck"
run neg_close_stuck
expect NEG_CLOSE_STUCK 1 \
  "QUIESCE_CAPTURE320_OK" \
  "BOOT_CAPTURE320_OK identity=qwen3.8-27b-fp8" \
  "RUN7N_CAPTURE320_P3_OK done=1 solo=2 agg=2 call_fail=0 acc_lines=1" \
  "SERVE_CAPTURE320_OK lines=3" \
  "ACCEPT_CAPTURE320_OK lines=1" \
  "QUIESCE_PROBDRAFT: FAIL timeout" \
  "QUIESCE_ALLON: FAIL timeout" \
  "KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0" \
  "KERNEL_RINGS kept reason=fail" \
  "QUIESCE_CLOSE: FAIL timeout" \
  "CHAIN_STOPPED: FAIL device=not_free" \
  "!CHAIN_STOPPED_OK" \
  "RUNNER_SUMMARY ok=10 fail=6"

# ---- the defect arms: copies of the runner, one check deleted each ---
defect_arm() {  # defect_arm <label> <sed> <count pattern> <rc> <line>...
  local label="$1" sedexpr="$2" pattern="$3" want="$4"
  shift 4
  local copy="$WORK/defect_$label.sh"
  if [ "$(grep -cF -- "$pattern" "$SCRIPT")" != 1 ]; then
    echo "$label: FAIL -- the runner's bytes hold $(grep -cF -- "$pattern" "$SCRIPT") of: $pattern"
    bad=$((bad + 1))
    return
  fi
  sed "$sedexpr" "$SCRIPT" >"$copy"
  if grep -qF -- "$pattern" "$copy"; then
    echo "$label: FAIL -- the sed did not remove: $pattern"
    bad=$((bad + 1))
    return
  fi
  RUN_SCRIPT=$copy
  run "defect_$label"
  RUN_SCRIPT=''
  expect "$label" "$want" "$@"
}

mk_state
touch "$ST/run7n_fail"
# The literal $n_fail below is the very bytes the count-assert must find
# in the runner, never an expansion.
# shellcheck disable=SC2016
defect_arm DEFECT_NO_CALLFAIL \
  's/ && \[ "$n_fail" -eq 0 \]//' ' && [ "$n_fail" -eq 0 ]' 0 \
  "RUN7N_CAPTURE320_P1_OK done=1 solo=2 agg=2 call_fail=1" \
  "RUN7N_ALLON_P3_OK done=1 solo=2 agg=2 call_fail=1" \
  "RUNNER_SUMMARY ok=40 fail=0"

mk_state
# The literal $SERVED_ID below is the runner's own element line, the
# bytes this arm deletes from every posture; without it no cell reaches
# the identity. The line appears once per posture, so this arm pins five
# and cannot use the single-count defect_arm helper.
# shellcheck disable=SC2016
n_served=$(grep -cF -- '  --served-model-name "$SERVED_ID"' "$SCRIPT")
if [ "$n_served" != 5 ]; then
  echo "DEFECT_NO_SERVED_NAME: FAIL -- the runner's bytes hold $n_served of the served-name element, not 5"
  bad=$((bad + 1))
else
  # shellcheck disable=SC2016
  sed '/^  --served-model-name "\$SERVED_ID"$/d' "$SCRIPT" \
    >"$WORK/defect_no_served_name.sh"
  RUN_SCRIPT=$WORK/defect_no_served_name.sh
  run defect_no_served_name
  RUN_SCRIPT=''
  expect DEFECT_NO_SERVED_NAME 1 \
    "BOOT_CAPTURE320: FAIL identity_timeout" \
    "BOOT_PROBDRAFT: FAIL identity_timeout" \
    "BOOT_BLOCK64: FAIL identity_timeout" \
    "BOOT_SSMFP16: FAIL identity_timeout" \
    "BOOT_ALLON: FAIL identity_timeout" \
    "RUNNER_SUMMARY ok=10 fail=5"
fi

mk_state
PORT_OVERRIDE=8001
defect_arm DEFECT_NO_PORT_GATE \
  '/port_not_8000/d' 'port_not_8000' 0 \
  "RUNNER_SUMMARY ok=40 fail=0"
PORT_OVERRIDE=''

mk_state
touch "$ST/run_fail"
# The literal $cell below is the runner's own main-loop line, the bytes
# the count-assert must find, never an expansion; reverted to the
# ablation's abort law, the leg stops at the first failed boot and
# never reaches the second cell.
# shellcheck disable=SC2016
defect_arm DEFECT_NO_CELL_CONTINUE \
  's/run_cell "\$cell" || true/run_cell "\$cell" || exit 1/' \
  'run_cell "$cell" || true' 1 \
  "BOOT_CAPTURE320: FAIL docker_run_rc=125" \
  "!QUIESCE_PROBDRAFT_OK" \
  "!BOOT_PROBDRAFT" \
  "RUNNER_SUMMARY ok=6 fail=1"

mk_state
touch "$ST/boot_fail"
# The literal $CONTAINER_PREFIX-$cell below is the runner's own
# failure-path cleanup, the bytes the count-assert must find, never an
# expansion; deleted, the failed cell's container holds the device into
# every later cell's quiesce.
# shellcheck disable=SC2016
defect_arm DEFECT_NO_BOOT_CLEANUP \
  '/A red boot is this cell/,/remove_container "\$CONTAINER_PREFIX-\$cell"/d' \
  'A red boot is this cell' 1 \
  "BOOT_CAPTURE320: FAIL identity_timeout" \
  "QUIESCE_PROBDRAFT: FAIL timeout" \
  "QUIESCE_ALLON: FAIL timeout" \
  "!BOOT_PROBDRAFT" \
  "QUIESCE_CLOSE_OK" \
  "RUNNER_SUMMARY ok=6 fail=5"

# ---- the check census ----------------------------------------------------
# The runner names five checks literally (PREFLIGHT, GPU_COUNT,
# KERNEL_EVENTS, QUIESCE_CLOSE, CHAIN_STOPPED) and the rest by cell
# template (QUIESCE_${ucell}, BOOT_${ucell}, RUN7N_${ucell}_P$p,
# SERVE_${ucell}, ACCEPT_${ucell}). The census enumerates the expanded
# set -- the pass count is the runner's own default, pinned first -- and
# requires every name to appear in this twin, which the arms above
# exercise.
census_ok=1
n_checks=0
# The literal ${VLLM_TEST_XPU_REPEATS:-3} below is the runner's own
# default-assignment line, the bytes this census pins, never an
# expansion.
# shellcheck disable=SC2016
if [ "$(grep -cF 'REPEATS=${VLLM_TEST_XPU_REPEATS:-3}' "$SCRIPT")" != 1 ]; then
  echo "CHECK_CENSUS: FAIL -- the runner's REPEATS default moved; this census enumerates P1 to P3"
  census_ok=0
fi
for c in PREFLIGHT GPU_COUNT KERNEL_EVENTS QUIESCE_CLOSE CHAIN_STOPPED; do
  n_checks=$((n_checks + 1))
  if ! grep -qF -- "$c" "$TWIN_FILE"; then
    echo "CHECK_CENSUS: FAIL -- the runner prints $c and no arm of this twin exercises it"
    census_ok=0
  fi
done
for cell in CAPTURE320 PROBDRAFT BLOCK64 SSMFP16 ALLON; do
  for c in "QUIESCE_$cell" "BOOT_$cell" "RUN7N_${cell}_P1" "RUN7N_${cell}_P2" \
    "RUN7N_${cell}_P3" "SERVE_$cell" "ACCEPT_$cell"; do
    n_checks=$((n_checks + 1))
    if ! grep -qF -- "$c" "$TWIN_FILE"; then
      echo "CHECK_CENSUS: FAIL -- the runner prints $c and no arm of this twin exercises it"
      census_ok=0
    fi
  done
done
if [ "$n_checks" -ne 40 ] || [ "$census_ok" != 1 ]; then
  echo "CHECK_CENSUS: FAIL -- $n_checks check names found"
  bad=$((bad + 1))
else
  echo "CHECK_CENSUS: _OK names=$n_checks"
  ok=$((ok + 1))
fi

echo "TWIN_SUMMARY ok=$ok bad=$bad"
[ "$bad" -eq 0 ]
