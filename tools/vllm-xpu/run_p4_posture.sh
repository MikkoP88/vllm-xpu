#!/bin/bash
# tools/vllm-xpu/run_p4_posture.sh -- the P4 posture-ladder leg: five
# fresh-boot cells, each the banked basis posture plus exactly one
# upstream flag, measured over the same Run-7n repeat ladder.
#
# THE LAUNCH PLAN (D-35): the ablation bank proved the stock engine's
# warm ceiling FLAT in both its cells (k3 aggregate means 270.64, 264.50
# and 272.91 tok/s, solo 79.56-79.82; k0 flat the same way), so the warm
# conversion the predecessor's certified images carry is added mechanism
# an image must seat. The donor's certified posture seated four levers
# that at this tag are ALL upstream config flags (the registry's cell
# table): capture320 (decode-only full graphs captured over the donor's
# own 320-size list), probdraft (probabilistic draft sampling), block64
# (KV block size 64), ssmfp16 (float16 mamba SSM state). The leg asks,
# per flag: does the basis posture plus that one flag lift the warm
# ceiling above the banked basis and its up-to-7.9 percent intra-pass
# bounce -- and the allon cell asks it for all four flags at once.
# MINIMUM MEASUREMENT: one fresh boot per cell, REPEATS back-to-back
# Run-7n passes per boot, the same client, the same basis posture bytes,
# one flag changed. CRITERIA: the per-pass aggregate and solo means read
# against the banked basis means and the intra-pass bounce (a lift
# inside the bounce is no lift); the acceptance census asserts the draft
# chain lived in every cell (probdraft changes the acceptance value
# itself, and that value is the cell's own datum); a cell whose boot
# fails is THAT CELL'S answer, banked red, and the leg continues --
# only a preflight refusal stops before the device is touched. DURATION:
# five boots at two-to-six minutes each plus three passes per cell,
# about ninety minutes wall. No runtime patch, no LMCache cell, and no
# other benchmark client.
#
# The Run-7n client is the read-only predecessor's tools/bench_run7n.py,
# copied to the rig and run byte-exact, the same two facts of its bytes as
# the ablation leg: it names the model "qwen3.8-27b-fp8" (the bare name), so
# each cell's engine publishes that id through --served-model-name; and it
# hardcodes port 8000 in its URL, so this leg refuses any other port.
#
# Usage (on the hardware host, detached; the log goes BESIDE the leg
# directory, never inside it):
#   VLLM_TEST_XPU_IMAGE=vllm-xpu:v0.36.0rc1-<sha8> \
#   VLLM_TEST_XPU_OUT=/root/vllm-xpu-legs/p4-posture-run7n \
#   VLLM_TEST_XPU_RUN7N=/root/build/bench_run7n.py \
#   setsid nohup bash tools/vllm-xpu/run_p4_posture.sh \
#       > /root/vllm-xpu-legs/p4-posture-run7n.log 2>&1 < /dev/null &
#
# Inputs (VLLM_TEST_XPU_<THING>, naming.md rule 11; no stale defaults):
#   IMAGE                required: the image under test.
#   OUT                  required: the leg directory; absent or empty.
#   RUN7N                required: the donor's bench_run7n.py on this host,
#                        read-only; the leg records its md5 and never
#                        edits it.
#   REPEATS              default 3: Run-7n passes per cell, back-to-back on
#                        the one engine; at least 1, at most 9.
#   PORT                 default 8000: the only port the Run-7n client's
#                        hardcoded URL reaches.
#   MODEL_ROOT           default /models: the host directory of the
#                        checkpoints, mounted read-only at /models in the
#                        container.
#   BOOT_TIMEOUT         default 1800: seconds to wait for the identity.
#   POLL_INTERVAL        default 5: seconds between identity and quiesce
#                        polls; at least 1.
#   QUIESCE_TIMEOUT      default 120: seconds to wait for both cards to
#                        free their memory before a boot.
#   MEM_FREE_MIB         default 2000: a card is free below this, in MiB.
#   SETTLE               default 60: seconds to settle after a clean stop.
#   BENCH_TIMEOUT        default 600: seconds allowed to each Run-7n pass;
#                        a hang past it is that pass's red.
#
# Output: verdict lines only, one per check (<CHECK>_OK or <CHECK>: FAIL)
# and a final RUNNER_SUMMARY line, printed on every exit including the
# exit trap's; timings, identifiers and logs go to the leg directory, so
# two runs over the same stubs print the same bytes. The leg directory
# holds the preflight census, the quiesce log, one directory per cell with
# the container line, the identity, the per-pass Run-7n logs and their
# summaries, the per-pass serve snapshots, the serve log and the
# acceptance lines, and the close with the kernel window.
#
# Exit: 0 every check green; 1 a check red; 3 refused before the device
# was touched.
set -uo pipefail

IMAGE=${VLLM_TEST_XPU_IMAGE:-}
OUT=${VLLM_TEST_XPU_OUT:-}
RUN7N=${VLLM_TEST_XPU_RUN7N:-}
REPEATS=${VLLM_TEST_XPU_REPEATS:-3}
PORT=${VLLM_TEST_XPU_PORT:-8000}
MODEL_ROOT=${VLLM_TEST_XPU_MODEL_ROOT:-/models}
BOOT_TIMEOUT=${VLLM_TEST_XPU_BOOT_TIMEOUT:-1800}
POLL_INTERVAL=${VLLM_TEST_XPU_POLL_INTERVAL:-5}
QUIESCE_TIMEOUT=${VLLM_TEST_XPU_QUIESCE_TIMEOUT:-120}
MEM_FREE_MIB=${VLLM_TEST_XPU_MEM_FREE_MIB:-2000}
SETTLE=${VLLM_TEST_XPU_SETTLE:-60}
BENCH_TIMEOUT=${VLLM_TEST_XPU_BENCH_TIMEOUT:-600}

BASE_URL=http://127.0.0.1:${PORT}
MODEL_MOUNT=/models
MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8
HOST_MODEL=$MODEL_ROOT/qwen3.8-27b-fp8
# The served id the Run-7n client names in every request's body.
SERVED_ID=qwen3.8-27b-fp8
CONTAINER_PREFIX=vllm-xpu-p4-posture
# The five posture cells, always all: capture320, probdraft, block64 and
# ssmfp16 each carry the banked basis posture plus exactly one upstream
# flag (the registry's cell table); allon carries all four deltas at once,
# with the probabilistic spec config the probdraft form uses.
CELLS=(capture320 probdraft block64 ssmfp16 allon)
# The kernel-log signatures of a GPU fault: a reset, a coredump, a wedge.
KERNEL_EVENT_RE='Engine reset|GT reset|device coredump|[Ww]edged'
# The kernel log's own clock: every line of the buffer opens with its stamp
# in seconds and microseconds.
KERNEL_STAMP_RE='^\[ *[0-9]+\.[0-9][0-9][0-9][0-9][0-9][0-9]\]'
export KERNEL_EVENT_RE KERNEL_STAMP_RE
# The recipe's docker line: the device, its by-path tree, the shared
# memory, the host IPC, the published cache mount, the model root
# read-only at the path the posture serves from; the log driver is named
# so the serve log is always readable.
CONTAINER_FLAGS=(
  --device /dev/dri
  --volume /dev/dri/by-path:/dev/dri/by-path
  --shm-size=16g --privileged --ipc=host
  --volume "${HOME}/.cache/huggingface:/root/.cache/huggingface"
  --volume "$MODEL_ROOT:$MODEL_MOUNT:ro"
  --log-driver json-file
)
# The five postures. Every cell carries the banked basis posture verbatim
# (the ablation's k3 cell: MTP with three draft tokens, the Run-7n
# client's served id) plus its own upstream flag; the two spec configs
# and the donor's 320-size capture list live once in the variables, and
# the arrays expand them at definition. The compilation config carries
# no inductor mode: the 0.30 "mode":"none" workaround is not imported
# (the basis boots green on this tag's own default).
SPEC_MTP='{"method":"mtp","num_speculative_tokens":3}'
SPEC_PROB='{"method":"mtp","num_speculative_tokens":3,"draft_sample_method":"probabilistic"}'
GRAPH_CAPTURE='{"cudagraph_mode":"FULL_DECODE_ONLY","cudagraph_capture_sizes":[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,20,25,30,35,40,45,48,50,55,60,64,65,70,75,80,85,90,95,96,100,105,110,112,115,120,125,128,130,135,140,145,150,155,160,165,170,175,180,185,190,192,195,200,205,210,215,220,224,225,230,235,240,245,250,255,256,260,265,270,275,280,285,290,295,300,305,310,315,320]}'
# capture320: decode-only full graphs over the whole capture list.
P_ARGS_CAPTURE320=(
  --tensor-parallel-size 2
  --enable-auto-tool-choice
  --tool-call-parser qwen3_coder
  --reasoning-parser qwen3
  --mm-encoder-tp-mode data
  --max-model-len auto
  --max-num-seqs 64
  --kv-cache-dtype fp8
  --speculative-config "$SPEC_MTP"
  --served-model-name "$SERVED_ID"
  --compilation-config "$GRAPH_CAPTURE"
)
# probdraft: the same MTP chain, probabilistic draft sampling.
P_ARGS_PROBDRAFT=(
  --tensor-parallel-size 2
  --enable-auto-tool-choice
  --tool-call-parser qwen3_coder
  --reasoning-parser qwen3
  --mm-encoder-tp-mode data
  --max-model-len auto
  --max-num-seqs 64
  --kv-cache-dtype fp8
  --speculative-config "$SPEC_PROB"
  --served-model-name "$SERVED_ID"
)
# block64: KV blocks of 64 tokens.
P_ARGS_BLOCK64=(
  --tensor-parallel-size 2
  --enable-auto-tool-choice
  --tool-call-parser qwen3_coder
  --reasoning-parser qwen3
  --mm-encoder-tp-mode data
  --max-model-len auto
  --max-num-seqs 64
  --kv-cache-dtype fp8
  --speculative-config "$SPEC_MTP"
  --served-model-name "$SERVED_ID"
  --block-size 64
)
# ssmfp16: float16 mamba SSM state.
P_ARGS_SSMFP16=(
  --tensor-parallel-size 2
  --enable-auto-tool-choice
  --tool-call-parser qwen3_coder
  --reasoning-parser qwen3
  --mm-encoder-tp-mode data
  --max-model-len auto
  --max-num-seqs 64
  --kv-cache-dtype fp8
  --speculative-config "$SPEC_MTP"
  --served-model-name "$SERVED_ID"
  --mamba-ssm-cache-dtype float16
)
# allon: all four deltas at once, on the probabilistic spec config.
P_ARGS_ALLON=(
  --tensor-parallel-size 2
  --enable-auto-tool-choice
  --tool-call-parser qwen3_coder
  --reasoning-parser qwen3
  --mm-encoder-tp-mode data
  --max-model-len auto
  --max-num-seqs 64
  --kv-cache-dtype fp8
  --speculative-config "$SPEC_PROB"
  --served-model-name "$SERVED_ID"
  --compilation-config "$GRAPH_CAPTURE"
  --block-size 64
  --mamba-ssm-cache-dtype float16
)
P_ENV=(VLLM_USE_RUST_FRONTEND=1)

OK=0
FAIL=0
PREFLIGHT_PASSED=0
RESTORED=0
KERNEL_BEFORE=na
KERNEL_STAMP=
CID=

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
# signatures that are stamped after the start stamp. An unstamped event
# line counts as new, and without a start stamp the window is the whole
# buffer (an empty or cleared log at the preflight, or a reboot inside
# the leg).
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

# The used memory of one card in whole MiB, as xpu-smi's MEMORY dump
# prints it: the data line's fifth field is a fraction, so the reader
# truncates it to the whole number; empty when the read failed, which the
# quiesce treats as "not free", never as zero.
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

# ---- preflight ----------------------------------------------------------
preflight() {
  local id n_gpu weights cell
  [ -n "$IMAGE" ] || refuse image_unset
  [ -n "$OUT" ] || refuse out_unset
  [ -n "$RUN7N" ] || refuse run7n_unset
  [ "$PORT" -eq 8000 ] || refuse "port_not_8000_$PORT"
  for s in "$REPEATS" "$PORT" "$BOOT_TIMEOUT" "$POLL_INTERVAL" "$QUIESCE_TIMEOUT" "$MEM_FREE_MIB" "$SETTLE" "$BENCH_TIMEOUT"; do
    is_uint "$s" || refuse "not_a_number_$s"
  done
  [ "$POLL_INTERVAL" -ge 1 ] || refuse "POLL_INTERVAL_$POLL_INTERVAL"
  [ "$REPEATS" -ge 1 ] && [ "$REPEATS" -le 9 ] || refuse "repeats_out_of_range_$REPEATS"
  for s in docker jq xpu-smi curl timeout python3 sha256sum md5sum dmesg; do
    command -v "$s" >/dev/null 2>&1 || refuse "${s}_absent"
  done
  mkdir -p "$OUT" || refuse OUT_not_creatable
  [ -z "$(ls -A "$OUT")" ] || refuse OUT_not_empty
  mkdir -p "$OUT/preflight" "$OUT/close"
  for cell in "${CELLS[@]}"; do mkdir -p "$OUT/cell-$cell/boot"; done
  date -u +%Y-%m-%dT%H:%M:%SZ > "$OUT/preflight/started_at.txt"
  sha256sum "$0" > "$OUT/runner_sha256.txt" 2>&1
  md5sum "$RUN7N" > "$OUT/preflight/run7n_md5.txt" 2>&1 || refuse run7n_unreadable
  [ -s "$RUN7N" ] || refuse run7n_empty
  docker version --format '{{.Server.Version}}' > "$OUT/preflight/docker_version.txt" 2>&1 || refuse docker_unreachable
  docker image inspect "$IMAGE" --format '{{.Id}} {{.Created}} {{.Size}}' > "$OUT/preflight/image.txt" 2>&1 || refuse image_absent
  xpu-smi --query-gpu=index,name,memory.used,memory.total --format=csv > "$OUT/preflight/gpus.csv" 2>&1
  n_gpu=$(grep -c -E '^[0-9]+,' "$OUT/preflight/gpus.csv")
  if [ "$n_gpu" -eq 2 ]; then pass GPU_COUNT "n=2"; else refuse "gpu_count_$n_gpu"; fi
  docker ps --filter name=vllm-xpu- --format '{{.ID}} {{.Names}} {{.Status}}' > "$OUT/preflight/fork_containers_running.txt" 2>&1
  [ -s "$OUT/preflight/fork_containers_running.txt" ] && refuse fork_container_running
  id=$(served_id)
  [ -z "$id" ] || refuse "port_held_by_${id:-none}"
  [ -f "$HOST_MODEL/config.json" ] || refuse model_absent
  weights=$(find "$HOST_MODEL" -maxdepth 1 -name '*.safetensors' 2>/dev/null | wc -l)
  {
    printf 'path=%s\nhost_path=%s\n' "$MODEL" "$HOST_MODEL"
    printf 'config_sha256=%s\n' "$(sha256sum "$HOST_MODEL/config.json" | cut -c1-64)"
    printf 'bytes=%s\n' "$(du -sb "$HOST_MODEL" | cut -f1)"
    printf 'safetensors_files=%s\n' "$weights"
    printf 'architecture=%s\n' "$(jq -r '.architectures[0] // "none"' "$HOST_MODEL/config.json" 2>/dev/null)"
    printf 'model_type=%s\n' "$(jq -r '.model_type // "none"' "$HOST_MODEL/config.json" 2>/dev/null)"
    printf 'quant_method=%s\n' "$(jq -r '.quantization_config.quant_method // "none"' "$HOST_MODEL/config.json" 2>/dev/null)"
  } > "$OUT/preflight/model.txt"
  [ "$weights" -gt 0 ] || refuse model_no_weights
  for cell in "${CELLS[@]}"; do
    {
      printf 'image=%s\nmodel=%s\nserved_id=%s\nrun7n=%s\n' "$IMAGE" "$MODEL" "$SERVED_ID" "$RUN7N"
      printf 'args:\n'
      case "$cell" in
        capture320) printf '%s\n' "${P_ARGS_CAPTURE320[@]}" ;;
        probdraft) printf '%s\n' "${P_ARGS_PROBDRAFT[@]}" ;;
        block64) printf '%s\n' "${P_ARGS_BLOCK64[@]}" ;;
        ssmfp16) printf '%s\n' "${P_ARGS_SSMFP16[@]}" ;;
        allon) printf '%s\n' "${P_ARGS_ALLON[@]}" ;;
      esac
      printf 'env:\n'
      printf '%s\n' "${P_ENV[@]}"
    } > "$OUT/preflight/posture_$cell.txt"
  done
  if dmesg > "$OUT/preflight/dmesg_before.txt" 2>/dev/null; then
    KERNEL_BEFORE=$(grep -c -E "$KERNEL_EVENT_RE" "$OUT/preflight/dmesg_before.txt" || true)
    KERNEL_STAMP=$(kernel_last_stamp "$OUT/preflight/dmesg_before.txt")
  fi
  df -h "$OUT" > "$OUT/preflight/disk.txt" 2>&1
  PREFLIGHT_PASSED=1
  stamp "preflight done"
  pass PREFLIGHT "image=$IMAGE served_id=$SERVED_ID repeats=$REPEATS"
}

# ---- the boot of one cell ------------------------------------------------
boot_engine() {
  local cell=$1 ucell=$2 container=$3
  local cid rc id running polls=0 max_polls boot_start cmd=() e
  mkdir -p "$OUT/cell-$cell/boot"
  cmd=(docker run --detach --name "$container" "${CONTAINER_FLAGS[@]}")
  for e in "${P_ENV[@]}"; do cmd+=(--env "$e"); done
  case "$cell" in
    capture320) cmd+=(--publish "${PORT}:8000" "$IMAGE" "$MODEL" "${P_ARGS_CAPTURE320[@]}") ;;
    probdraft) cmd+=(--publish "${PORT}:8000" "$IMAGE" "$MODEL" "${P_ARGS_PROBDRAFT[@]}") ;;
    block64) cmd+=(--publish "${PORT}:8000" "$IMAGE" "$MODEL" "${P_ARGS_BLOCK64[@]}") ;;
    ssmfp16) cmd+=(--publish "${PORT}:8000" "$IMAGE" "$MODEL" "${P_ARGS_SSMFP16[@]}") ;;
    allon) cmd+=(--publish "${PORT}:8000" "$IMAGE" "$MODEL" "${P_ARGS_ALLON[@]}") ;;
  esac
  printf '%q ' "${cmd[@]}" > "$OUT/cell-$cell/boot/docker_run.txt"
  printf '\n' >> "$OUT/cell-$cell/boot/docker_run.txt"
  remove_container "$container"
  if ! quiesce "boot-$cell" "$SETTLE"; then
    red "QUIESCE_$ucell" timeout
    stamp "cell $cell quiesce failed"
    return 1
  fi
  pass "QUIESCE_$ucell"
  stamp "cell $cell docker_run"
  boot_start=$(date +%s)
  cid=$("${cmd[@]}" 2>"$OUT/cell-$cell/boot/docker_run.err")
  rc=$?
  if [ "$rc" -ne 0 ]; then
    red "BOOT_$ucell" "docker_run_rc=$rc"
    stamp "cell $cell docker_run failed"
    return 1
  fi
  printf '%s\n' "$cid" > "$OUT/cell-$cell/boot/container_id.txt"
  CID=$cid
  max_polls=$((BOOT_TIMEOUT / POLL_INTERVAL))
  if [ "$max_polls" -lt 1 ]; then max_polls=1; fi
  while :; do
    id=$(served_id)
    if [ "$id" = "$SERVED_ID" ]; then break; fi
    running=$(docker inspect -f '{{.State.Running}}' "$cid" 2>/dev/null)
    if [ "$running" != true ]; then
      docker logs "$cid" > "$OUT/cell-$cell/boot/serve.log" 2>&1
      red "BOOT_$ucell" container_exited
      stamp "cell $cell container exited"
      return 1
    fi
    if [ "$polls" -ge "$max_polls" ]; then
      docker logs "$cid" > "$OUT/cell-$cell/boot/serve.log" 2>&1
      red "BOOT_$ucell" identity_timeout
      stamp "cell $cell boot timeout"
      return 1
    fi
    polls=$((polls + 1))
    sleep "$POLL_INTERVAL"
  done
  printf '%s\n' "$(( $(date +%s) - boot_start ))" > "$OUT/cell-$cell/boot/boot_seconds.txt"
  stamp "cell $cell booted"
  curl -s -m 10 "$BASE_URL/v1/models" > "$OUT/cell-$cell/boot/identity.json" 2>/dev/null
  xpu-smi --query-gpu=index,memory.used,memory.total --format=csv > "$OUT/cell-$cell/boot/device_memory_after_boot.csv" 2>&1
  pass "BOOT_$ucell" "identity=$id"
  return 0
}

# ---- one Run-7n pass -----------------------------------------------------
run_run7n_pass() {
  local cell=$1 ucell=$2 p=$3
  local rc n_done n_solo n_agg n_fail n_acc
  stamp "cell $cell pass$p run7n start"
  timeout "$BENCH_TIMEOUT" python3 "$RUN7N" > "$OUT/cell-$cell/run7n_p$p.log" 2>&1
  rc=$?
  printf '%s\n' "$rc" > "$OUT/cell-$cell/run7n_p${p}_rc.txt"
  n_done=$(grep -c '^BENCH_RUN7N_DONE$' "$OUT/cell-$cell/run7n_p$p.log" || true)
  n_solo=$(grep -c '^solo200 ' "$OUT/cell-$cell/run7n_p$p.log" || true)
  n_agg=$(grep -c '^agg4x256#' "$OUT/cell-$cell/run7n_p$p.log" || true)
  # The client prints a FAIL line and keeps going; its exit code is 0
  # either way, so the gate reads the FAIL lines themselves.
  n_fail=$(grep -c '^call_FAIL ' "$OUT/cell-$cell/run7n_p$p.log" || true)
  # The engine's own view at this pass: the whole serve log so far and its
  # acceptance lines, cumulative, so the per-pass deltas derive at analysis
  # time from the banked snapshots.
  docker logs "$CID" > "$OUT/cell-$cell/serve_snap_p$p.txt" 2>&1 || true
  n_acc=$(grep -c 'SpecDecoding metrics: Mean acceptance length' "$OUT/cell-$cell/serve_snap_p$p.txt" || true)
  printf 'rc=%s done=%s solo=%s agg=%s call_fail=%s acceptance_lines=%s\n' \
    "$rc" "$n_done" "$n_solo" "$n_agg" "$n_fail" "$n_acc" > "$OUT/cell-$cell/run7n_p${p}_summary.txt"
  stamp "cell $cell pass$p run7n done"
  if [ "$rc" -eq 0 ] && [ "$n_done" -ge 1 ] && [ "$n_solo" -ge 2 ] && [ "$n_agg" -ge 2 ] && [ "$n_fail" -eq 0 ]; then
    pass "RUN7N_${ucell}_P$p" "done=$n_done solo=$n_solo agg=$n_agg call_fail=$n_fail acc_lines=$n_acc"
    return 0
  fi
  red "RUN7N_${ucell}_P$p" "rc=$rc done=$n_done solo=$n_solo agg=$n_agg call_fail=$n_fail"
  return 1
}

# ---- the serve log and acceptance of one cell ----------------------------
read_cell_logs() {
  local cell=$1 ucell=$2 n
  if ! docker logs "$CID" > "$OUT/cell-$cell/serve.log" 2>&1; then
    red "SERVE_$ucell" docker_logs_failed
    return 1
  fi
  pass "SERVE_$ucell" "lines=$(wc -l < "$OUT/cell-$cell/serve.log")"
  grep 'SpecDecoding metrics: Mean acceptance length' "$OUT/cell-$cell/serve.log" > "$OUT/cell-$cell/acceptance.txt" 2>/dev/null || true
  n=$(grep -c 'SpecDecoding metrics: Mean acceptance length' "$OUT/cell-$cell/serve.log" || true)
  # Every cell runs MTP, so its engine must print the spec metrics: the
  # gate asserts the draft chain lived, never its value (the probdraft
  # cell changes the acceptance itself, which the census reads).
  if [ "$n" -ge 1 ]; then
    pass "ACCEPT_$ucell" "lines=$n"
    return 0
  fi
  red "ACCEPT_$ucell" "lines=$n"
  return 1
}

# ---- one cell: the boot, the ladder, the reads ---------------------------
run_cell() {
  local cell=$1 ucell p
  ucell=${cell^^}
  if ! boot_engine "$cell" "$ucell" "$CONTAINER_PREFIX-$cell"; then
    # A red boot is this cell's own answer and the leg continues, so
    # the failed cell's container must not hold the port or the cards
    # into the next cell's boot (the close sweep would only reach it
    # at leg end); removing a container that never existed is a no-op.
    remove_container "$CONTAINER_PREFIX-$cell"
    return 1
  fi
  for ((p = 1; p <= REPEATS; p++)); do
    run_run7n_pass "$cell" "$ucell" "$p" || true
  done
  read_cell_logs "$cell" "$ucell" || true
  remove_container "$CONTAINER_PREFIX-$cell"
  stamp "cell $cell stopped"
  return 0
}

# ---- the close -----------------------------------------------------------
close_host() {
  local name after end start reboot window rings_reason
  if [ "$RESTORED" = 1 ]; then return 0; fi
  RESTORED=1
  if [ -n "$CID" ]; then
    docker stop -t 20 "$CID" > "$OUT/close/docker_stop.log" 2>&1 || true
  fi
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
  # The two whole kernel rings stay in the leg directory only when the leg
  # is not clean -- a window, a red check so far, an unreadable ring: a
  # clean leg banks the window alone (the rings' hex-named interfaces are
  # not bankable under the hook set). KERNEL_RINGS names the decision.
  rings_reason=clean
  if [ "$KERNEL_BEFORE" = na ] || ! is_uint "${after:-}"; then
    rings_reason=unreadable
  elif [ "${window:-1}" -ne 0 ]; then
    rings_reason=window
  elif [ "$FAIL" -gt 0 ]; then
    rings_reason=fail
  fi
  if [ "$rings_reason" = clean ]; then
    rm -f "$OUT/preflight/dmesg_before.txt" "$OUT/close/dmesg_after.txt"
    echo "KERNEL_RINGS dropped reason=clean"
  else
    echo "KERNEL_RINGS kept reason=$rings_reason"
  fi
  if quiesce close "$SETTLE"; then
    pass QUIESCE_CLOSE
    pass CHAIN_STOPPED "device=free"
  else
    red QUIESCE_CLOSE timeout
    red CHAIN_STOPPED "device=not_free"
  fi
  stamp "chain stop"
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
    if [ "$FAIL" -gt 0 ]; then rc=1; else rc=0; fi
  fi
  echo "RUNNER_SUMMARY ok=$OK fail=$FAIL"
  exit "$rc"
}
trap on_exit EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

main() {
  local cell
  preflight
  for cell in "${CELLS[@]}"; do
    # A red cell is that cell's measured answer, banked with the leg:
    # the leg records it and continues (the ablation aborted on a boot
    # red because its two cells shared one proven posture; these five
    # cells each carry an unproven one, and a boot that fails is data).
    run_cell "$cell" || true
  done
  close_host
}

main
