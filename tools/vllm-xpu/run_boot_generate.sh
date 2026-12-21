#!/bin/bash
# Build spike (P0.2): boot the image under test once per posture, prove the
# identity and one real generation on each, measure the two-card allreduce,
# and close with the chain decision: restore the reference engine, or leave
# the last fork engine up for the next leg on the same image.
#
# The postures are upstream's recipes at the base tag, served from the
# host's checkpoints by path, with the tensor-parallel size set to the two
# cards of the host. The recipes' default BF16 variants do not fit two
# 32 GB cards: their weights load as 26.01 GiB (Qwen3.8-27B) and 30.16 GiB
# (gemma-4-31B) per card, against the default budget of 27.9 GiB (0.92 of
# the 30.3 GiB the engine sees on a card) and the 29.3 GiB free at its
# startup; upstream validates both at TP4 on four cards. Each model is
# therefore served in a variant upstream publishes for this memory class:
#   recipes/models/Qwen/Qwen3.8-27B.yaml, the fp8 variant (the recipe
#     verifies it at TP2 on two 32 GB cards, rtx_5090_2x): the default
#     features and the XPU override's --enforce-eager, then the same
#     command without it and with --max-model-len auto, because the graphs
#     take 1.03 and 1.02 GiB per card and the full 262,144-token window
#     then misses the KV budget by 0.06 GiB (8.25 GiB needed, 8.19 GiB
#     available);
#   recipes/models/Qwen/Qwen4-35B-A3B.yaml, the default FP8 variant at the
#     TP2 the XPU page documents for two of these cards
#     (docs/models/hardware_supported_models/xpu.md): the base arguments;
#     the default features with --enforce-eager, the XPU override form of
#     the sibling recipe; and the default features at
#     --gpu-memory-utilization 0.96 and --max-num-seqs 32, two labelled
#     adaptations: the largest utilization the startup check admits on
#     these cards, and the engine's own remedy -- the MTP graphs take 5.32
#     and 4.97 GiB per card and leave 0.98 GiB and 0.61 GiB of KV cache,
#     51 Mamba blocks on the binding side, where vllm/config/compilation.py
#     at the tag raises for a full decode graph over 256 sequences and asks
#     for at most that many. Each carries --max-model-len auto, the
#     recipe's hardware-override lever: the engine at the tag requires one
#     request of max_model_len to fit, and the 1,048,576-token window fits
#     no two of these cards;
#   recipes/models/Google/gemma-4-31B-it.yaml, its XPU override on the
#     base checkpoint the fork targets (D-20), with
#     --quantization fp8_per_tensor: the XPU page lists the model as
#     "BF16/Online FP8", and docs/features/quantization/online.md documents
#     the scheme and the flag (fp8 itself is deprecated at the tag). The
#     base checkpoint carries no chat template, so the posture generates a
#     plain completion; the recipe's chat features belong to the -it
#     checkpoint.
#
# Usage (on the hardware host, detached; the log goes BESIDE the leg
# directory, never inside it):
#   VLLM_TEST_XPU_IMAGE=vllm-xpu:v0.36.0rc1-<sha8> \
#   VLLM_TEST_XPU_OUT=/root/vllm-xpu-legs/p0-build-spike \
#   VLLM_TEST_XPU_REFERENCE_CONTAINER=<container> \
#   VLLM_TEST_XPU_REFERENCE_MODEL=<served model id> \
#   VLLM_TEST_XPU_RESTORE='<the host's clean restore command>' \
#   setsid nohup bash tools/vllm-xpu/run_boot_generate.sh \
#       > /root/vllm-xpu-legs/p0-build-spike.log 2>&1 < /dev/null &
#
# Inputs (VLLM_TEST_XPU_<THING>, naming.md rule 11; no stale defaults):
#   IMAGE                required: the image under test.
#   OUT                  required: the leg directory; absent or empty.
#   REFERENCE_CONTAINER  required: the reference engine's container. It
#                        owns the port between legs and is stopped before
#                        the first boot.
#   REFERENCE_MODEL      required: the model id the reference engine's
#                        /v1/models names.
#   RESTORE              required: the host's clean restore command, run
#                        through bash -c at close unless CHAIN=continue.
#   POSTURES             optional: a space-separated subset of the posture
#                        table; default: every posture, in table order.
#   PORT                 default 8000: the host port the fork engine
#                        publishes; the reference engine uses the same.
#   MODEL_ROOT           default /models: the host directory of the
#                        checkpoints, mounted read-only at /models in the
#                        container; every posture serves /models/<name>.
#   CHAIN                default restore: restore or continue. The allreduce
#                        probe is the last measurement of a restore chain
#                        only: a size that hangs can leave the cards needing
#                        the restore's reset, which a continue chain, where
#                        an engine stays up on them, does not run.
#   BOOT_TIMEOUT         default 1800: seconds to wait for the identity of
#                        one boot.
#   POLL_INTERVAL        default 5: seconds between identity and quiesce
#                        polls; at least 1.
#   QUIESCE_TIMEOUT      default 120: seconds to wait for both cards to
#                        free their memory before a boot.
#   MEM_FREE_MIB         default 2000: a card is free below this, in MiB.
#   SETTLE               default 60: seconds to settle after a clean stop.
#   SETTLE_KILL          default 240: seconds to settle after a forced
#                        stop or a boot that exited by itself.
#   GEN_TIMEOUT          default 300: seconds allowed to one generation.
#   PROBE_TIMEOUT        default 600: seconds allowed to the allreduce
#                        probe; a hang past it is the cliff verdict.
#   PROBE_SIZES_MIB      default "1 4 16 20 24 32 64 128": the ladder.
#   PROBE_ITERS          default 20: timed allreduces per size.
#
# Output: verdict lines only, one per check (<CHECK>_OK or <CHECK>: FAIL)
# and a final RUNNER_SUMMARY line; timings, identifiers, and logs go to
# the leg directory so that two runs over the same stubs print the same
# bytes. The leg directory holds the preflight census, one directory per
# posture (the posture as served, the container line, the serve log, the
# identity, the request and the response, the boot seconds, the config
# census), the allreduce probe log, the quiesce log, and the close.
#
# Exit: 0 every check green; 1 a check red; 2 the reference engine was
# not restored at close; 3 refused before the device was touched.

set -uo pipefail

TOOLS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROBE=$TOOLS_DIR/allreduce_probe.py

IMAGE=${VLLM_TEST_XPU_IMAGE:-}
OUT=${VLLM_TEST_XPU_OUT:-}
REFERENCE_CONTAINER=${VLLM_TEST_XPU_REFERENCE_CONTAINER:-}
REFERENCE_MODEL=${VLLM_TEST_XPU_REFERENCE_MODEL:-}
RESTORE=${VLLM_TEST_XPU_RESTORE:-}
POSTURES=${VLLM_TEST_XPU_POSTURES:-}
PORT=${VLLM_TEST_XPU_PORT:-8000}
MODEL_ROOT=${VLLM_TEST_XPU_MODEL_ROOT:-/models}
MODEL_MOUNT=/models
CHAIN=${VLLM_TEST_XPU_CHAIN:-restore}
BOOT_TIMEOUT=${VLLM_TEST_XPU_BOOT_TIMEOUT:-1800}
POLL_INTERVAL=${VLLM_TEST_XPU_POLL_INTERVAL:-5}
QUIESCE_TIMEOUT=${VLLM_TEST_XPU_QUIESCE_TIMEOUT:-120}
MEM_FREE_MIB=${VLLM_TEST_XPU_MEM_FREE_MIB:-2000}
SETTLE=${VLLM_TEST_XPU_SETTLE:-60}
SETTLE_KILL=${VLLM_TEST_XPU_SETTLE_KILL:-240}
GEN_TIMEOUT=${VLLM_TEST_XPU_GEN_TIMEOUT:-300}
PROBE_TIMEOUT=${VLLM_TEST_XPU_PROBE_TIMEOUT:-600}
PROBE_SIZES_MIB=${VLLM_TEST_XPU_PROBE_SIZES_MIB:-"1 4 16 20 24 32 64 128"}
PROBE_ITERS=${VLLM_TEST_XPU_PROBE_ITERS:-20}

BASE_URL=http://127.0.0.1:${PORT}
POSTURE_TABLE=(
  qwen3.8-27b-fp8_tp2_eager
  qwen3.8-27b-fp8_tp2_graph_autolen
  qwen4-35b-a3b-fp8_tp2_autolen
  qwen4-35b-a3b-fp8_tp2_eager_autolen
  qwen4-35b-a3b-fp8_tp2_gmu0.96_maxseqs32_autolen
  gemma-4-31b_tp2_onlinefp8
)
PROBE_CONTAINER=vllm-xpu-allreduce-probe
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
# The recipe's docker line (docs/xpu/README.md): the device, its by-path
# tree, the shared memory, the host IPC, the published cache mount, the
# model root read-only at the path every posture serves from; the log
# driver is named so the serve log is always readable.
CONTAINER_FLAGS=(
  --device /dev/dri
  --volume /dev/dri/by-path:/dev/dri/by-path
  --shm-size=16g --privileged --ipc=host
  --volume "${HOME}/.cache/huggingface:/root/.cache/huggingface"
  --volume "$MODEL_ROOT:$MODEL_MOUNT:ro"
  --log-driver json-file
)
PROBE_FLAGS=(
  --device /dev/dri
  --volume /dev/dri/by-path:/dev/dri/by-path
  --shm-size=16g --privileged --ipc=host
  --log-driver json-file
)

OK=0
FAIL=0
PREFLIGHT_PASSED=0
RESTORED=0
RESTORE_FAILED=0
ABORT=0
KERNEL_BEFORE=na
KERNEL_STAMP=na
NEXT_SETTLE=$SETTLE
SKIPPED=
LAST_CONTAINER=
SELECTED=()
PROBE_SIZES=()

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

# The checkpoint's path on the host: the model root where the container
# sees the mount. The preflight reads the checkpoints on the host; the
# engine serves them from the mount.
host_model() {
  printf '%s%s' "$MODEL_ROOT" "${1#"$MODEL_MOUNT"}"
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

is_skipped() { case " $SKIPPED " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

posture_known() {
  local name
  for name in "${POSTURE_TABLE[@]}"; do
    [ "$name" = "$1" ] && return 0
  done
  return 1
}

# The posture as served: P_MODEL, P_KIND (the generation's endpoint),
# P_EAGER (the enforce_eager the engine must report), P_ARGS, P_ENV.
posture_spec() {
  P_MODEL='' P_KIND='' P_EAGER=''
  P_ARGS=()
  P_ENV=()
  case "$1" in
    qwen3.8-27b-fp8_tp2_eager)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=True
      P_ARGS=(--tensor-parallel-size 2 --enforce-eager --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data)
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen3.8-27b-fp8_tp2_graph_autolen)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=False
      P_ARGS=(--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto)
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen4-35b-a3b-fp8_tp2_autolen)
      P_MODEL=$MODEL_MOUNT/qwen4-35b-a3b-fp8 P_KIND=chat P_EAGER=False
      P_ARGS=(--tensor-parallel-size 2 --trust-remote-code --enable-prefix-caching --max-model-len auto)
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen4-35b-a3b-fp8_tp2_eager_autolen)
      P_MODEL=$MODEL_MOUNT/qwen4-35b-a3b-fp8 P_KIND=chat P_EAGER=True
      P_ARGS=(--tensor-parallel-size 2 --trust-remote-code --enable-prefix-caching --max-model-len auto --enforce-eager --enable-auto-tool-choice --tool-call-parser qwen4 --reasoning-parser qwen4 --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen4-35b-a3b-fp8_tp2_gmu0.96_maxseqs32_autolen)
      P_MODEL=$MODEL_MOUNT/qwen4-35b-a3b-fp8 P_KIND=chat P_EAGER=False
      P_ARGS=(--tensor-parallel-size 2 --trust-remote-code --enable-prefix-caching --max-model-len auto --gpu-memory-utilization 0.96 --max-num-seqs 32 --enable-auto-tool-choice --tool-call-parser qwen4 --reasoning-parser qwen4 --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    gemma-4-31b_tp2_onlinefp8)
      P_MODEL=$MODEL_MOUNT/gemma4-31b P_KIND=completion P_EAGER=True
      P_ARGS=(--tensor-parallel-size 2 --quantization fp8_per_tensor --enforce-eager --attention-backend flash_attn --trust-remote-code --gpu-memory-utilization 0.9 --no-enable-prefix-caching --max-num-batched-tokens 8192 --max-model-len 5120)
      ;;
    *) return 1 ;;
  esac
  return 0
}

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
  local name s n_gpu id weights
  [ -n "$IMAGE" ] || refuse VLLM_TEST_XPU_IMAGE_unset
  [ -n "$OUT" ] || refuse VLLM_TEST_XPU_OUT_unset
  [ -n "$REFERENCE_CONTAINER" ] || refuse VLLM_TEST_XPU_REFERENCE_CONTAINER_unset
  [ -n "$REFERENCE_MODEL" ] || refuse VLLM_TEST_XPU_REFERENCE_MODEL_unset
  [ -n "$RESTORE" ] || refuse VLLM_TEST_XPU_RESTORE_unset
  case "$CHAIN" in restore | continue) ;; *) refuse "CHAIN_$CHAIN" ;; esac
  for s in "$PORT" "$BOOT_TIMEOUT" "$POLL_INTERVAL" "$QUIESCE_TIMEOUT" "$MEM_FREE_MIB" "$SETTLE" "$SETTLE_KILL" "$GEN_TIMEOUT" "$PROBE_TIMEOUT" "$PROBE_ITERS"; do
    is_uint "$s" || refuse "not_a_number_$s"
  done
  [ "$POLL_INTERVAL" -ge 1 ] || refuse "POLL_INTERVAL_$POLL_INTERVAL"
  [ -f "$PROBE" ] || refuse allreduce_probe_absent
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
  if [ -n "$POSTURES" ]; then
    read -r -a SELECTED <<< "$POSTURES"
  else
    SELECTED=("${POSTURE_TABLE[@]}")
  fi
  [ "${#SELECTED[@]}" -gt 0 ] || refuse no_postures
  for name in "${SELECTED[@]}"; do
    posture_known "$name" || refuse "unknown_posture_$name"
  done
  read -r -a PROBE_SIZES <<< "$PROBE_SIZES_MIB"
  [ "${#PROBE_SIZES[@]}" -gt 0 ] || refuse no_probe_sizes
  for s in "${PROBE_SIZES[@]}"; do
    is_uint "$s" || refuse "probe_size_$s"
  done
  for name in "${SELECTED[@]}"; do
    posture_spec "$name"
    HM=$(host_model "$P_MODEL")
    if [ ! -f "$HM/config.json" ]; then
      red "MODEL_$name" config_absent
      SKIPPED="$SKIPPED $name"
      continue
    fi
    weights=$(find "$HM" -maxdepth 1 -name '*.safetensors' 2>/dev/null | wc -l)
    {
      printf 'posture=%s\npath=%s\nhost_path=%s\n' "$name" "$P_MODEL" "$HM"
      printf 'config_sha256=%s\n' "$(sha256sum "$HM/config.json" | cut -c1-64)"
      printf 'bytes=%s\n' "$(du -sb "$HM" | cut -f1)"
      printf 'safetensors_files=%s\n' "$weights"
      printf 'architecture=%s\n' "$(jq -r '.architectures[0] // "none"' "$HM/config.json" 2>/dev/null)"
      printf 'model_type=%s\n' "$(jq -r '.model_type // "none"' "$HM/config.json" 2>/dev/null)"
      printf 'quant_method=%s\n' "$(jq -r '.quantization_config.quant_method // "none"' "$HM/config.json" 2>/dev/null)"
      printf 'chat_template=%s\n' "$(chat_template_form "$HM")"
    } > "$OUT/preflight/model_$name.txt"
    if [ "$weights" -gt 0 ]; then pass "MODEL_$name"; else red "MODEL_$name" no_weights; SKIPPED="$SKIPPED $name"; fi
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

chat_template_form() {
  if [ -f "$1/chat_template.jinja" ]; then echo file
  elif jq -e 'has("chat_template")' "$1/tokenizer_config.json" >/dev/null 2>&1; then echo tokenizer_config
  else echo none; fi
}

# The config census reads the serve log AFTER the generation: the engine
# prints its configuration once, at its first step, and a boot-time read
# would compare a snapshot against a later event.
census_posture() {
  local name=$1 cid=$2 dir=$3 line
  if ! docker logs "$cid" > "$dir/serve.log" 2>&1; then
    red "SERVE_LOG_$name" docker_logs_failed
  fi
  line=$(grep -m1 'Initializing a V1 LLM engine' "$dir/serve.log" 2>/dev/null)
  printf '%s\n' "$line" > "$dir/engine_config_line.txt"
  # The engine prints VllmConfig.__str__ (vllm/config/vllm.py at the tag):
  # the model's and the cache's fields as name=value; the compilation
  # config as a dict repr with quoted keys, holding the fields that were set.
  C_VERSION=$(printf '%s' "$line" | grep -o -E '\(v[0-9][^)]*\)' | head -1 | tr -d '()')
  C_EAGER=$(printf '%s' "$line" | grep -o -E 'enforce_eager=[^,]*' | head -1 | cut -d= -f2)
  C_CUDAGRAPH=$(printf '%s' "$line" | grep -o -E "'cudagraph_mode': <CUDAGraphMode\.[A-Z_]+" | head -1 | cut -d. -f2)
  C_BREAKABLE=$(printf '%s' "$line" | grep -o -E "'use_breakable_cudagraph': [^,}]*" | head -1 | cut -d' ' -f2-)
  C_KVDTYPE=$(printf '%s' "$line" | grep -o -E 'kv_cache_dtype=[^,]*' | head -1 | cut -d= -f2)
  printf 'version=%s\nenforce_eager=%s\ncudagraph_mode=%s\nuse_breakable_cudagraph=%s\nkv_cache_dtype=%s\n' \
    "${C_VERSION:-na}" "${C_EAGER:-na}" "${C_CUDAGRAPH:-na}" "${C_BREAKABLE:-na}" "${C_KVDTYPE:-na}" > "$dir/config_census.txt"
  if [ -n "$C_EAGER" ] && [ "$C_EAGER" = "$4" ]; then
    pass "POSTURE_FLAGS_$name"
  else
    red "POSTURE_FLAGS_$name" "enforce_eager=${C_EAGER:-na} expected=$4"
  fi
  echo "GRAPH_MODE_$name version=${C_VERSION:-na} enforce_eager=${C_EAGER:-na} cudagraph_mode=${C_CUDAGRAPH:-na} use_breakable_cudagraph=${C_BREAKABLE:-na} kv_cache_dtype=${C_KVDTYPE:-na}"
}

# One posture: the directory, the quiesce, the boot with the identity
# gate, one generation, the census, and the stop (the last posture of a
# continue chain stays up).
run_posture() {
  local name=$1 dir=$OUT/$1 container="vllm-xpu-$1" keep=0
  local cmd=() e cid rc reason id running polls=0 max_polls boot_start
  mkdir -p "$dir"
  posture_spec "$name"
  if [ "$CHAIN" = continue ] && [ "$name" = "${SELECTED[-1]}" ]; then keep=1; fi
  {
    printf 'image=%s\nmodel=%s\nendpoint=%s\nenforce_eager_expected=%s\n' "$IMAGE" "$P_MODEL" "$P_KIND" "$P_EAGER"
    printf 'args:\n'
    printf '%s\n' "${P_ARGS[@]}"
    printf 'env:\n'
    for e in "${P_ENV[@]}"; do printf '%s\n' "$e"; done
  } > "$dir/posture.txt"
  cmd=(docker run --detach --name "$container" "${CONTAINER_FLAGS[@]}")
  for e in "${P_ENV[@]}"; do cmd+=(--env "$e"); done
  cmd+=(--publish "${PORT}:8000" "$IMAGE" "$P_MODEL" "${P_ARGS[@]}")
  printf '%q ' "${cmd[@]}" > "$dir/docker_run.txt"
  printf '\n' >> "$dir/docker_run.txt"
  remove_container "$container"
  if ! quiesce "$name" "$NEXT_SETTLE"; then
    red "QUIESCE_$name" timeout
    ABORT=1
    return 1
  fi
  pass "QUIESCE_$name"
  stamp "$name docker_run"
  boot_start=$(date +%s)
  cid=$("${cmd[@]}" 2>"$dir/docker_run.err")
  rc=$?
  if [ "$rc" -ne 0 ]; then
    red "BOOT_$name" "docker_run_rc=$rc"
    NEXT_SETTLE=$SETTLE_KILL
    stamp "$name docker_run failed"
    return 1
  fi
  printf '%s\n' "$cid" > "$dir/container_id.txt"
  LAST_CONTAINER=$container
  max_polls=$((BOOT_TIMEOUT / POLL_INTERVAL))
  if [ "$max_polls" -lt 1 ]; then max_polls=1; fi
  while :; do
    id=$(served_id)
    if [ "$id" = "$P_MODEL" ]; then break; fi
    running=$(docker inspect -f '{{.State.Running}}' "$cid" 2>/dev/null)
    if [ "$running" != true ]; then
      docker logs "$cid" > "$dir/serve.log" 2>&1
      red "BOOT_$name" container_exited
      stamp "$name container exited"
      remove_container "$cid"
      NEXT_SETTLE=$SETTLE_KILL
      return 1
    fi
    if [ "$polls" -ge "$max_polls" ]; then
      docker logs "$cid" > "$dir/serve.log" 2>&1
      red "BOOT_$name" timeout
      stamp "$name boot timeout"
      docker stop -t 10 "$cid" >/dev/null 2>&1
      remove_container "$cid"
      NEXT_SETTLE=$SETTLE_KILL
      return 1
    fi
    polls=$((polls + 1))
    sleep "$POLL_INTERVAL"
  done
  printf '%s\n' "$(( $(date +%s) - boot_start ))" > "$dir/boot_seconds.txt"
  stamp "$name booted"
  curl -s -m 10 "$BASE_URL/v1/models" > "$dir/identity.json" 2>/dev/null
  xpu-smi --query-gpu=index,memory.used,memory.total --format=csv > "$dir/device_memory_after_boot.csv" 2>&1
  pass "BOOT_$name"
  reason=$(generate "$dir" "$P_MODEL" "$P_KIND")
  rc=$?
  if [ "$rc" -eq 0 ]; then pass "GENERATE_$name" "n_ok=1"; else red "GENERATE_$name" "$reason"; fi
  stamp "$name generation rc=$rc"
  census_posture "$name" "$cid" "$dir" "$P_EAGER"
  xpu-smi --query-gpu=index,memory.used,memory.total --format=csv > "$dir/device_memory_after_generation.csv" 2>&1
  if [ "$keep" = 1 ]; then
    echo "CHAIN_KEEP_$name container=$container"
    return 0
  fi
  if docker stop -t 120 "$cid" > "$dir/docker_stop.log" 2>&1; then
    pass "STOP_$name"
  else
    red "STOP_$name" "rc=$?"
  fi
  remove_container "$cid"
  NEXT_SETTLE=$SETTLE
  stamp "$name stopped"
  return 0
}

# The two-card allreduce ladder inside the image under test, under a
# bound: a size that never returns is the cliff verdict, never a wait.
# The last measurement of a restore chain (see CHAIN).
run_probe() {
  local dir=$OUT/allreduce-probe rc s n_ok=0 n_ge20=0 n_ge20_ok=0
  local cmd=()
  mkdir -p "$dir"
  cmd=(docker run --rm --name "$PROBE_CONTAINER" --network host "${PROBE_FLAGS[@]}" --volume "$TOOLS_DIR:/probe:ro" --entrypoint torchrun "$IMAGE" --nproc-per-node=2 --master-port=29517 /probe/allreduce_probe.py --sizes-mib "${PROBE_SIZES[@]}" --iters "$PROBE_ITERS")
  printf '%q ' "${cmd[@]}" > "$dir/docker_run.txt"
  printf '\n' >> "$dir/docker_run.txt"
  remove_container "$PROBE_CONTAINER"
  if ! quiesce allreduce-probe "$NEXT_SETTLE"; then
    red QUIESCE_ALLREDUCE_PROBE timeout
    ABORT=1
    return 1
  fi
  pass QUIESCE_ALLREDUCE_PROBE
  stamp "allreduce probe start"
  timeout "$PROBE_TIMEOUT" "${cmd[@]}" > "$dir/probe.log" 2>&1
  rc=$?
  printf '%s\n' "$rc" > "$dir/rc.txt"
  remove_container "$PROBE_CONTAINER"
  stamp "allreduce probe rc=$rc"
  if [ "$rc" -ne 0 ]; then
    red ALLREDUCE_PROBE "rc=$rc"
    red ALLREDUCE_CLIFF "rc=$rc"
    NEXT_SETTLE=$SETTLE_KILL
    return 1
  fi
  for s in "${PROBE_SIZES[@]}"; do
    if grep -q -E "^ALLREDUCE mib=$s sec_per_iter=[0-9.]+ correct=1$" "$dir/probe.log"; then
      n_ok=$((n_ok + 1))
      if [ "$s" -ge 20 ]; then n_ge20_ok=$((n_ge20_ok + 1)); fi
    fi
    if [ "$s" -ge 20 ]; then n_ge20=$((n_ge20 + 1)); fi
  done
  if [ "$n_ok" -gt 0 ] && [ "$n_ok" -eq "${#PROBE_SIZES[@]}" ]; then
    pass ALLREDUCE_PROBE "sizes=$n_ok"
  else
    red ALLREDUCE_PROBE "correct=$n_ok of ${#PROBE_SIZES[@]}"
  fi
  if [ "$n_ge20_ok" -gt 0 ] && [ "$n_ge20_ok" -eq "$n_ge20" ]; then
    pass ALLREDUCE_CLIFF "n_ge20mib=$n_ge20_ok"
  else
    red ALLREDUCE_CLIFF "correct=$n_ge20_ok of $n_ge20"
  fi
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
    if [ "$CHAIN" = continue ] && [ "$name" = "$LAST_CONTAINER" ]; then continue; fi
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
  if [ "$CHAIN" = continue ]; then
    pass CHAIN_CONTINUE "container=${LAST_CONTAINER:-none}"
    stamp "chain continue"
    return 0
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
  local name
  if docker stop -t 120 "$REFERENCE_CONTAINER" > "$OUT/reference_stop.log" 2>&1; then
    pass REFERENCE_STOP
  else
    red REFERENCE_STOP "rc=$?"
  fi
  stamp "reference stopped"
  for name in "${SELECTED[@]}"; do
    if is_skipped "$name"; then
      red "GENERATE_$name" skipped_model_absent
      continue
    fi
    run_posture "$name"
    if [ "$ABORT" = 1 ]; then break; fi
  done
  if [ "$ABORT" = 0 ] && [ "$CHAIN" = restore ]; then run_probe; fi
  close_host
}

main
