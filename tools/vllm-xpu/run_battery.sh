#!/bin/bash
# Stock baseline battery (P0.3): the stock image at the base tag, measured
# in two posture sets per model, each posture in three fresh boots. The first
# boot is the functional leg -- the identity, the output battery whose
# answers become the reference bytes of the fork, the non-text lane through
# the vision tower, the configuration census read after the requests; the
# second, on the posture's arguments and the structured-outputs
# configuration, the guided-output lane; the third the measurement leg, the
# decode and prefill rate lanes on an engine that served nothing before
# them, closed by the chain decision: stop the engine and leave the device
# free (D-27 retired the host's incumbent), or leave the last engine up for
# the next leg on the same image.
# The faces a leg runs are chosen by VLLM_TEST_XPU_FACES (D-35, D-36): a
# question about rates takes boot b alone, one about output equivalence
# boot a; the full battery runs once per image, on its off leg.
#
# The postures (docs/xpu/plan/phases.md, P0.3), each served from the
# host's checkpoints by path at the two cards' tensor-parallel size.
# The posture upstream publishes for the model:
#   qwen3.8-27b-fp8_tp2_published: recipes/models/Qwen/Qwen3.8-27B.yaml,
#     the fp8 variant's default features and the XPU override's
#     --enforce-eager ("required on this backend"), plus the recipe page's
#     MTP note, the in-checkpoint head with three draft tokens, at the
#     checkpoint's full window;
#   qwen4-35b-a3b-fp8_tp2_published: recipes/models/Qwen/Qwen4-35B-A3B.yaml,
#     the default FP8 variant's base arguments at the TP2 the XPU page
#     documents for two of these cards
#     (docs/models/hardware_supported_models/xpu.md), graphs and the BF16
#     KV cache the page lists first; --max-model-len auto is the recipe's
#     own hardware-override lever, as in the build spike (the
#     1,048,576-token window fits no two of these cards);
#   gemma-4-31b_tp2_published: recipes/models/Google/gemma-4-31B-it.yaml,
#     its XPU override on the base checkpoint the fork targets (D-20) with
#     --quantization fp8_per_tensor, the recipe's fp8 variant, and
#     --chat-template examples/tool_chat_template_gemma4.jinja, the file
#     the recipe serves this architecture with (its tool_calling
#     feature, verified on this card): the base release ships no chat
#     template (its Hub file list; the third host leg: the stock server's
#     400 to its image request), so its battery drives plain completions,
#     and the template routes its non-text and guided-output lanes.
# The fork's target posture on the stock image -- the FP8 checkpoint, an
# FP8 KV cache, MTP with three draft tokens -- so that every later phase
# compares against stock in the posture it changes:
#   qwen3.8-27b-fp8_tp2_target: the published posture without
#     --enforce-eager, with --kv-cache-dtype fp8 and --max-model-len auto
#     (the graphs take their share of the budget: the build spike's
#     finding);
#   qwen4-35b-a3b-fp8_tp2_target: the default features (MTP with
#     index_share_for_mtp_iteration, the recipe's form) with an FP8 KV
#     cache at --gpu-memory-utilization 0.96 --max-num-seqs 32, the two
#     labelled adaptations of the build spike (the MTP graphs leave no KV
#     cache at the default utilization, and the engine asks for at most 51
#     sequences for as many Mamba blocks);
#   gemma-4-31b_tp2_target: the published posture with --kv-cache-dtype
#     fp8 and --max-model-len auto, the labelled adaptation that lets the
#     8K prefill cell fit the window (the FP8 cache doubles the pool the
#     5,120-token window left); no MTP: the base checkpoint carries no
#     draft head, and the recipe drafts with the external -it-assistant
#     checkpoint at four tokens, not the plan's three.
# The gemma postures alone pass --chat-template, the route of every chat
# request they take, the non-text lane's and the guided lane's:
# the base release ships none, and the stock server refuses a chat request
# to a template-less tokenizer (vllm/renderers/hf.py at the tag raises
# ChatTemplateResolutionError, a 400). The decision P0.3 records.
#
# The reference posture (P0.4, D-23) stands outside the posture table:
# the default battery never serves it, and VLLM_TEST_XPU_POSTURES names
# it (OPTIONAL_POSTURES below):
#   gemma-4-31b-it_tp2_published: the published gemma posture's
#     arguments on the recipe's own checkpoint, google/gemma-4-31B-it
#     (the host's gemma4-31b-it), with the recipe's tool_calling and
#     reasoning features for it, --enable-auto-tool-choice
#     --tool-call-parser gemma4 --reasoning-parser gemma4 (its XPU
#     command, verified on this card): the fork's reference for the base
#     checkpoint (D-20, D-23). Its battery drives the chat endpoint; the
#     release carries a chat template, the serve line's overrides it.
#     On this posture alone the non-text lane is judged as a
#     description: neither answer a loop (two or more exact repeats of
#     a shorter unit) and the two answers different texts. On every
#     other posture the lane stays the path proof; the shape of each
#     answer -- its characters, its smallest period, its loop, its
#     tokens, its finish reason -- is recorded for every posture in the
#     lane's answers.txt, and the verdict line carries the two loops and
#     whether the answers are the same text. The text-only control, the
#     lane's own prompt with no asset through the same template and the
#     same thinking switch, rides the lane of every posture that passes
#     a chat template (the gemma postures) and is recorded the same way:
#     the direct control of whether the asset drives the loop.
#
# The guided-output lane (D-22) rides its own boot, c, between the two, on
# the posture's arguments and the serve line's structured-outputs
# configuration, {"backend":"xgrammar","disable_any_whitespace":true}:
# the backend named, because under auto the engine logs nothing of the one
# it chose, and the compact form, the fork's predecessor's posture
# (vllm/config/structured_outputs.py at the tag: the backend field and the
# whitespace switch, xgrammar's alone). Three requests through the chat
# endpoint, each kept whole: a JSON schema through response_format
# (vllm/entrypoints/generate/base/protocol.py), a regular expression and a
# choice list through the request's structured_outputs field (the forms of
# upstream's own entrypoint tests), thinking off. Each answer is judged from
# its bytes -- the schema's enums and keys alone, no whitespace in the JSON,
# a full match of the expression, a member of the list -- and the census
# reads the configuration the engine prints against the named backend.
#
# The rate lanes are upstream's own client at the tag, `vllm bench serve`
# (vllm/benchmarks/serve.py; benchmarks/benchmark_serving.py is its
# deprecated shim), run inside the image under test on the host network:
# the random dataset at exact lengths (--random-range-ratio 0.0), greedy
# (--temperature 0; the client no longer defaults to it), ignore_eos, the
# first request resent once as a salted warmup (--num-warmups 1, the
# cache_salt form), a distinct --seed per run so no prompt repeats and
# nothing hits the prefix cache, every result saved with the per-request
# arrays (--save-detailed), whose lengths are token-true: the usage chunk's
# completion_tokens and prompt_tokens. The cells keep the predecessor's
# definitions: solo, two requests one at a time, 64 in and 200 out, the
# per-request completion tokens over its latency (the first token
# included); aggregate, four requests at once, 64 in and 256 out, the
# client's output_throughput; prefill at 8,192 and 32,768 tokens, two
# requests one at a time and four out, the per-request prompt tokens over
# its time to first token. A cell whose prompts exceed the posture's
# window is red with its cause (the identity's max_model_len), never
# skipped.
#
# The output battery is issued by this runner (the client carries no
# per-request seed): eight fixed prompts in a greedy and a sampled face
# (per-prompt seeds, at the checkpoint card's non-thinking sampling recipe),
# and a thinking face on the chat kinds; every whole response is kept and
# hashed. The greedy faces repeat in-boot (n=2, D-35): each is sent again
# under its own stem into battery_repeat, with a cache salt -- the form of
# upstream's own salted warmup (vllm/benchmarks/serve.py at the tag; the
# first block's hash takes the salt, vllm/v1/core/kv_cache_utils.py), so the
# prefix cache serves the repeat as cold as a fresh boot would. Both
# directories write SHA256CONTENT, the hash of each answer's text, finish
# reason and completion tokens: the bytes a compare of answers reads, where
# SHA256RESPONSES hashes whole files whose id and stamps differ per request.
# The battery's gate is red when a repeat's content differs from its first
# answer. The non-text lane sends one image -- a
# committed PNG of this repository, read out of the image under test --
# and one video -- upstream's own synthetic sample from the benchmark
# client's random-mm generator -- through the chat endpoint's content
# parts, in the client's form. The lane repeats in-boot the same salted way
# into nontext_repeat, a record (NONTEXT_REPEAT) and never a gate: the
# vision answers vary across boots on identical engine bytes (the XP-21
# bank).
#
# Usage (on the hardware host, detached; the log goes BESIDE the leg
# directory, never inside it):
#   VLLM_TEST_XPU_IMAGE=vllm-xpu:v0.36.0rc1-<sha8> \
#   VLLM_TEST_XPU_OUT=/root/vllm-xpu-legs/p0-stock-baseline \
#   setsid nohup bash tools/vllm-xpu/run_battery.sh \
#       > /root/vllm-xpu-legs/p0-stock-baseline.log 2>&1 < /dev/null &
#
# Inputs (VLLM_TEST_XPU_<THING>, naming.md rule 11; no stale defaults):
#   IMAGE                required: the image under test.
#   OUT                  required: the leg directory; absent or empty.
#   The port must be free at the preflight: an engine that answers it is
#   an unnamed incumbent and refuses the leg. The close stops the fork
#   engine unless CHAIN=continue.
#   POSTURES             optional in legacy mode: a space-separated subset of
#                        the posture table and of OPTIONAL_POSTURES; default:
#                        every table posture, in table order. With SPEC_FILE,
#                        required: space-separated certificate posture IDs, or
#                        all for every feasible generated ID. Declarations
#                        marked infeasible stay visible in the manifest and
#                        refuse explicit selection.
#   SPEC_FILE            optional: generated certificate spec include; its
#                        posture IDs replace the legacy table and optional rows.
#   FACES                optional: a comma-separated subset of the five
#                        faces battery,nontext,census,guided,bench;
#                        default: all five, in this order. The faces
#                        choose the boots: a carries battery, nontext and
#                        census; c, guided; b, bench; a boot the selection
#                        leaves empty is not made, and a skipped model reds
#                        the selected faces alone (D-35, D-36).
#   SEAT_ARMS           optional: a comma-separated subset of the seat
#                        face's arms a1,a2,churn,a3,w1; default: all
#                        five, in this order. The arms name the XP-10
#                        seat census's probes (the D-35 plan
#                        .scratch/xp09_seat_plan.md): a1/a2/a3 the
#                        thinking probe under three fresh salts, churn
#                        a different prompt's own 512-token thinking
#                        generation between the colds, w1 the a1 salt
#                        again (warm). A second boot selects a1 alone
#                        for the cross-boot pair. A completion-kind
#                        posture records the arms skipped -- the
#                        thinking face is a chat-kind face alone; the
#                        skip is a record, never a gate.
#   PORT                 default 8000: the host port the fork engine
#                        publishes; it must be free before the first boot.
#   MODEL_ROOT           default /models: the host directory of the
#                        checkpoints, mounted read-only at /models in the
#                        containers; every posture serves /models/<name>.
#   CHAIN                default stop: stop or continue. The last boot of a
#                        continue chain stays up.
#   RUNS                 default 2: benchmark runs per rate cell, each on
#                        its own sample (its own seed).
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
#   GEN_TIMEOUT          default 300: seconds allowed to one battery or
#                        non-text request.
#   BENCH_TIMEOUT        default 1800: seconds allowed to one benchmark
#                        run of the client; a hang past it is the cell's
#                        red, never a wait.
#   ENGINE_ENV           optional: extra K=V engine environment entries,
#                        appended to every posture's own environment, in the
#                        order given; empty: the stock environment, byte for
#                        byte. The on/off knob of an on/off pair (one leg
#                        sets it, the other does not); recorded in every
#                        posture.txt and every boot's container line.
#
# Output: verdict lines only, one per check (<CHECK>_OK or <CHECK>: FAIL),
# the informational lines of the face selection, the configuration census,
# the in-boot repeats and the kernel rings, and the per-cell means (named
# without _OK), and a final RUNNER_SUMMARY line; timings,
# identifiers, and logs go to the leg directory so that two runs over the
# same stubs print the same bytes. The leg directory holds the preflight
# census (the toolchain, the image, the checkpoints, the benchmark client,
# the non-text assets and their checksums), one directory per posture with
# the posture as served and the boot directories its faces ask for (a: the
# container line, the identity, the serve log, the boot seconds, the config
# census, the output battery with its checksums and its content hashes, its
# in-boot repeat with the same, the non-text lane with the shape of every
# answer and, on the template postures, the text-only control, the lane's
# in-boot repeat with its content hashes; c:
# the container line with the structured-outputs configuration, the
# identity, the three guided requests and responses, the config census, the
# serve log; b: the benchmark command, stdout, and detailed result of every
# run, rates.txt and means.txt, the serve log), the quiesce log, and the
# close; the two whole kernel log rings of the preflight and of the close
# stay in the leg directory only when the leg is not clean -- a window, a
# red check, an abort, an unreadable ring -- and KERNEL_RINGS names the
# decision: a clean leg banks the window alone.
#
# Exit: 0 every check green; 1 a check red; 3 refused before the device was
# touched.

set -uo pipefail

IMAGE=${VLLM_TEST_XPU_IMAGE:-}
OUT=${VLLM_TEST_XPU_OUT:-}
POSTURES=${VLLM_TEST_XPU_POSTURES:-}
PORT=${VLLM_TEST_XPU_PORT:-8000}
MODEL_ROOT=${VLLM_TEST_XPU_MODEL_ROOT:-/models}
MODEL_MOUNT=/models
CHAIN=${VLLM_TEST_XPU_CHAIN:-stop}
BOOT_TIMEOUT=${VLLM_TEST_XPU_BOOT_TIMEOUT:-1800}
POLL_INTERVAL=${VLLM_TEST_XPU_POLL_INTERVAL:-5}
QUIESCE_TIMEOUT=${VLLM_TEST_XPU_QUIESCE_TIMEOUT:-120}
MEM_FREE_MIB=${VLLM_TEST_XPU_MEM_FREE_MIB:-2000}
SETTLE=${VLLM_TEST_XPU_SETTLE:-60}
SETTLE_KILL=${VLLM_TEST_XPU_SETTLE_KILL:-240}
GEN_TIMEOUT=${VLLM_TEST_XPU_GEN_TIMEOUT:-300}
RUNS=${VLLM_TEST_XPU_RUNS:-2}
BENCH_TIMEOUT=${VLLM_TEST_XPU_BENCH_TIMEOUT:-1800}
ENGINE_ENV=${VLLM_TEST_XPU_ENGINE_ENV:-}
# The generated spec include assigns this array dynamically.
declare -a certificate_posture_names
SPEC_FILE=${VLLM_TEST_XPU_SPEC_FILE:-}
if [ -n "$SPEC_FILE" ] && [ -f "$SPEC_FILE" ]; then
  # shellcheck disable=SC1090
  . "$SPEC_FILE"
fi
FACES=${VLLM_TEST_XPU_FACES:-battery,nontext,census,guided,bench}
SEAT_ARMS=${VLLM_TEST_XPU_SEAT_ARMS:-a1,a2,churn,a3,w1}

BASE_URL=http://127.0.0.1:${PORT}

POSTURE_TABLE=(
  qwen3.8-27b-fp8_tp2_published
  qwen3.8-27b-fp8_tp2_target
  qwen4-35b-a3b-fp8_tp2_published
  qwen4-35b-a3b-fp8_tp2_target
  gemma-4-31b_tp2_published
  gemma-4-31b_tp2_target
)
# The postures outside the default battery, served only when named in
# VLLM_TEST_XPU_POSTURES: the header's reference posture, and the two
# off-leg postures of the quantization lanes -- the base checkpoint at
# the tag's own online shorthands (the plan's P5 table: mxfp8 weights
# and activations, mxfp4 weights with the activation following the
# linear backend the platform picks), the serving shape of the target
# posture with the weights axis alone: no KV override, no
# linear-backend pin, the stock posture the patch changes, measured
# before any kernel decision.
# The two MX-KV on-leg postures of the XP-09 lane: the FP8
# checkpoint served at --kv-cache-dtype mxfp8 and mxfp4, the target
# posture's serving shape with the KV axis alone changed, the dtype
# the lane's dedicated MX attention backend carries
# (mxfp_kv_dtype.py); named at leg time through
# VLLM_TEST_XPU_POSTURES, never in the default battery.
# The two head-f32 measurement postures of the XP-09 seat census
# (.scratch/xp09_headf32_plan.md): the same two MX-KV rows with
# upstream's f32-head knob (PR 107a03ba63) appended -- the census
# proved the logits' 0.125 grid enters at the bf16 lm_head GEMM
# output alone, and the f32 head removes it at its only seat;
# measurement arms, never certified lanes.
# The XP-18 draft-head-quantization measurement posture
# (.scratch/xp18_plan.md): the stock qwen4 target row byte-for-byte
# with upstream's draft_lm_head_quantization fp8 knob appended to the
# speculative config (the wiring upstream-complete at the tag: the
# option accepted for method=mtp, quantized_lm_head_copy installs the
# shared head's fp8 copy, XPUWorker inherits the load path) -- the
# one-variable question against the banked XP-15 off leg; named at
# leg time through VLLM_TEST_XPU_POSTURES, never a certified lane.
OPTIONAL_POSTURES=(
  gemma-4-31b-it_tp2_published
  qwen3.8-27b_tp2_mxfp8_online
  qwen3.8-27b_tp2_mxfp4_online
  qwen3.8-27b-fp8_tp2_target_mxfp8kv
  qwen3.8-27b-fp8_tp2_target_mxfp4kv
  qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32
  qwen3.8-27b-fp8_tp2_target_mxfp4kv_headf32
  qwen4-35b-a3b-fp8_tp2_target_dhq
)
# The faces of a posture (D-35), the units VLLM_TEST_XPU_FACES names: the
# output battery, the non-text lane and the config census ride boot a, the
# guided-output lane boot c, the rate lanes boot b. The XP-09 repro ladder
# (the D-35 plan .scratch/xp09_repro_plan.md) rides boot a behind the
# battery, its warm passes on the battery's own cached blocks; the XP-10
# seat arms (the D-35 plan .scratch/xp09_seat_plan.md) ride boot a
# alone, every arm under its own salt, no battery owed. The in-boot
# repeats ride their faces.
FACES_ALL=(battery nontext census guided bench repro seat)
# The cache salt of the in-boot repeats.
REPEAT_SALT=vllm-test-xpu-repeat-2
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

OK=0
FAIL=0
PREFLIGHT_PASSED=0
RESTORED=0
ABORT=0
KERNEL_BEFORE=na
KERNEL_STAMP=na
NEXT_SETTLE=$SETTLE
SKIPPED=
LAST_CONTAINER=
SELECTED=()
SELECTED_FACES=()
CID=
NONTEXT_IMAGE=
NONTEXT_VIDEO=
BATTERY_N=0
BATTERY_N_OK=0
BATTERY_FIRST=
BATTERY_REPEAT_N=0
BATTERY_REPEAT_SAME=0
BATTERY_REPEAT_FIRST=
REPRO_N=0
REPRO_N_OK=0
REPRO_FIRST=-
NONTEXT_N_OK=0
NONTEXT_WHY=
BENCH_N=0
BENCH_N_OK=0
BENCH_FIRST=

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

# Whether the leg runs a face (the selection VLLM_TEST_XPU_FACES made).
has_face() { case " ${SELECTED_FACES[*]} " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

# A certificate declaration can narrow the global face selection. Legacy
# postures have no per-row face metadata and keep the global selection.
posture_feasible() {
  if [ -n "$SPEC_FILE" ]; then
    certificate_posture_feasible "$1"
    return
  fi
  return 0
}

posture_has_face() {  # posture_has_face <posture> <face>
  local name=$1 face=$2 declaration_faces
  if [ -n "$SPEC_FILE" ]; then
    declaration_faces=$(certificate_posture_faces "$name") || return 1
    case " $declaration_faces " in
      *" $face "*) has_face "$face"; return ;;
      *) return 1 ;;
    esac
  fi
  has_face "$face"
}

posture_known() {
  if [ -n "$SPEC_FILE" ]; then
    certificate_posture_known "$1"
    return
  fi
  local name
  for name in "${POSTURE_TABLE[@]}" "${OPTIONAL_POSTURES[@]}"; do
    [ "$name" = "$1" ] && return 0
  done
  return 1
}

# The window each posture carries. A posture with no --max-model-len serves
# the checkpoint's own, and the stock engine refuses to start when one
# sequence of that length does not fit the KV cache the default utilization
# leaves: the recipe's command for Qwen3.8, validated upstream on four
# cards, needs 9.01 GiB for one 262144-token sequence and leaves 8.79 GiB on
# two cards with the MTP head loaded (the third host leg's serve log). The
# published Qwen3.8 posture therefore carries --max-model-len auto like the
# target postures; the published gemma posture carries the window the spike
# proved (5120). The full-window posture is not re-run: its refusal is
# banked with its arithmetic.
# A graph posture with MTP takes a second lever: every decode sequence
# holds one Mamba cache block, and the engine raises when max_num_seqs
# exceeds the blocks the memory leaves (compilation.py at the tag). With
# the MTP graphs the capture takes 5.43 GiB a card and leaves 3.32 GiB,
# 127 blocks against the default of 256 (the same leg). The target posture
# carries --max-num-seqs 64, the engine's own remedy with a margin, as the
# Qwen4 target posture carries 32.
# The posture as served: P_MODEL, P_KIND (the battery's endpoint), P_EAGER
# (the enforce_eager the engine must report), P_KV (the kv_cache_dtype it
# must report), P_SPEC (the speculative method and draft count it must
# report, or none), P_TRC (1 when the posture carries --trust-remote-code,
# which the benchmark client then carries too), P_SO and P_WS (the
# structured-outputs backend and the disable_any_whitespace the engine must
# report: the stock postures' defaults, auto and False, until the guided
# boot names its own), P_SAMPLE (the sampled face's sampling parameters, a
# JSON object: the checkpoint card's non-thinking recipe, the fields that
# differ from the engine's defaults), P_DESCRIBE (1 on the posture whose
# non-text answers are judged as descriptions: neither a loop, the two
# different), P_TEMPLATE (1 on the postures that pass a chat template;
# their non-text lane takes the text-only control), P_ARGS, P_ENV.
posture_spec() {
  P_MODEL='' P_KIND='' P_EAGER='' P_KV='' P_SPEC='' P_TRC=0 P_SO=auto P_WS=False P_SAMPLE=''
  P_DESCRIBE=0 P_TEMPLATE=0
  P_ARGS=()
  P_ENV=()
  P_LMCACHE=0
  P_LMCACHE_SERVER=()
  if [ -n "$SPEC_FILE" ]; then
    certificate_posture_spec "$1" || return 1
  else
  case "$1" in
    qwen3.8-27b-fp8_tp2_published)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=True P_KV=auto P_SPEC=mtp:3 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --enforce-eager --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --speculative-config '{"method":"mtp","num_speculative_tokens":3}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen3.8-27b-fp8_tp2_target)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=False P_KV=fp8 P_SPEC=mtp:3 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype fp8 --speculative-config '{"method":"mtp","num_speculative_tokens":3}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen4-35b-a3b-fp8_tp2_published)
      P_MODEL=$MODEL_MOUNT/qwen4-35b-a3b-fp8 P_KIND=chat P_EAGER=False P_KV=auto P_SPEC=none P_TRC=1 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --trust-remote-code --enable-prefix-caching --max-model-len auto)
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen4-35b-a3b-fp8_tp2_target)
      P_MODEL=$MODEL_MOUNT/qwen4-35b-a3b-fp8 P_KIND=chat P_EAGER=False P_KV=fp8 P_SPEC=mtp:3 P_TRC=1 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --trust-remote-code --enable-prefix-caching --max-model-len auto --gpu-memory-utilization 0.96 --max-num-seqs 32 --enable-auto-tool-choice --tool-call-parser qwen4 --reasoning-parser qwen4 --kv-cache-dtype fp8 --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    gemma-4-31b_tp2_published)
      P_MODEL=$MODEL_MOUNT/gemma4-31b P_KIND=completion P_EAGER=True P_KV=auto P_SPEC=none P_TRC=1 P_TEMPLATE=1 P_SAMPLE='{"temperature":1.0,"top_p":0.95,"top_k":64}'
      P_ARGS=(--tensor-parallel-size 2 --quantization fp8_per_tensor --enforce-eager --attention-backend flash_attn --trust-remote-code --gpu-memory-utilization 0.9 --no-enable-prefix-caching --max-num-batched-tokens 8192 --max-model-len 5120 --chat-template examples/tool_chat_template_gemma4.jinja)
      ;;
    gemma-4-31b_tp2_target)
      P_MODEL=$MODEL_MOUNT/gemma4-31b P_KIND=completion P_EAGER=True P_KV=fp8 P_SPEC=none P_TRC=1 P_TEMPLATE=1 P_SAMPLE='{"temperature":1.0,"top_p":0.95,"top_k":64}'
      P_ARGS=(--tensor-parallel-size 2 --quantization fp8_per_tensor --enforce-eager --attention-backend flash_attn --trust-remote-code --gpu-memory-utilization 0.9 --no-enable-prefix-caching --max-num-batched-tokens 8192 --max-model-len auto --kv-cache-dtype fp8 --chat-template examples/tool_chat_template_gemma4.jinja)
      ;;
    gemma-4-31b-it_tp2_published)
      P_MODEL=$MODEL_MOUNT/gemma4-31b-it P_KIND=chat P_EAGER=True P_KV=auto P_SPEC=none P_TRC=1 P_TEMPLATE=1 P_DESCRIBE=1 P_SAMPLE='{"temperature":1.0,"top_p":0.95,"top_k":64}'
      P_ARGS=(--tensor-parallel-size 2 --quantization fp8_per_tensor --enforce-eager --attention-backend flash_attn --trust-remote-code --enable-auto-tool-choice --tool-call-parser gemma4 --reasoning-parser gemma4 --gpu-memory-utilization 0.9 --no-enable-prefix-caching --max-num-batched-tokens 8192 --max-model-len 5120 --chat-template examples/tool_chat_template_gemma4.jinja)
      ;;
    qwen3.8-27b_tp2_mxfp8_online)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b P_KIND=chat P_EAGER=False P_KV=auto P_SPEC=mtp:3 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --quantization mxfp8 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --speculative-config '{"method":"mtp","num_speculative_tokens":3}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen3.8-27b_tp2_mxfp4_online)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b P_KIND=chat P_EAGER=False P_KV=auto P_SPEC=mtp:3 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --quantization mxfp4 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --speculative-config '{"method":"mtp","num_speculative_tokens":3}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen3.8-27b-fp8_tp2_target_mxfp8kv)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=False P_KV=mxfp8 P_SPEC=mtp:3 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype mxfp8 --speculative-config '{"method":"mtp","num_speculative_tokens":3}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen3.8-27b-fp8_tp2_target_mxfp4kv)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=False P_KV=mxfp4 P_SPEC=mtp:3 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype mxfp4 --speculative-config '{"method":"mtp","num_speculative_tokens":3}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32)
      # The XP-09 head-f32 measurement arm (.scratch/xp09_headf32_plan.md):
      # the stock mxfp8kv row byte-for-byte plus upstream's f32-head knob
      # (PR 107a03ba63, RFC #48305 3.6) -- the census-proven logits grid
      # (bf16 GEMM out, step 0.125 at [16,32)) removed at its only seat.
      # A measurement posture, never a certified lane (law 13).
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=False P_KV=mxfp8 P_SPEC=mtp:3 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype mxfp8 --speculative-config '{"method":"mtp","num_speculative_tokens":3}' --hf-overrides '{"head_dtype": "float32"}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen3.8-27b-fp8_tp2_target_mxfp4kv_headf32)
      # The control arm of the same plan: the stock mxfp4kv row plus the
      # f32 head -- the stock exact ties (same-cell collapse) should open
      # into small continuous gaps; the lane should stay byte-stable.
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=False P_KV=mxfp4 P_SPEC=mtp:3 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype mxfp4 --speculative-config '{"method":"mtp","num_speculative_tokens":3}' --hf-overrides '{"head_dtype": "float32"}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen4-35b-a3b-fp8_tp2_target_dhq)
      # The XP-18 measurement posture (.scratch/xp18_plan.md): the
      # stock qwen4 target row byte-for-byte plus upstream's own
      # draft-head quantization knob (vllm/config/speculative.py:535,
      # installed through share_target_lm_head as the shared head's
      # quantized copy -- no bf16 weight copy is made) -- the
      # one-variable fp8 draft-head question against the banked XP-15
      # off leg. A measurement posture, never a certified lane (law 13).
      P_MODEL=$MODEL_MOUNT/qwen4-35b-a3b-fp8 P_KIND=chat P_EAGER=False P_KV=fp8 P_SPEC=mtp:3 P_TRC=1 P_SAMPLE='{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
      P_ARGS=(--tensor-parallel-size 2 --trust-remote-code --enable-prefix-caching --max-model-len auto --gpu-memory-utilization 0.96 --max-num-seqs 32 --enable-auto-tool-choice --tool-call-parser qwen4 --reasoning-parser qwen4 --kv-cache-dtype fp8 --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true,"draft_lm_head_quantization":"fp8"}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    *) return 1 ;;
  esac
  fi
  # The on/off knob (VLLM_TEST_XPU_ENGINE_ENV): extra engine environment
  # entries, appended to every posture's own environment in the order given.
  # Empty: the stock environment, byte for byte.
  if [ -n "$ENGINE_ENV" ]; then
    local -a engine_env_extra=()
    read -r -a engine_env_extra <<<"$ENGINE_ENV"
    P_ENV+=("${engine_env_extra[@]}")
  fi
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

# The fixed prompt set of the output battery: the reference bytes of the
# stock image, compared byte for byte in every later phase. The thinking
# face runs on one prompt, the arithmetic one.
BATTERY_PROMPTS=(
  "Name three prime numbers and end with the word done."
  "The capital of Finland is"
  "Write one sentence about the sea."
  "What is 17 multiplied by 23? Answer with the number only."
  "List the first five Fibonacci numbers."
  "Translate 'good morning' into French."
  "Explain in one sentence why the sky is blue."
  "Continue the sequence: 2, 4, 8, 16,"
)
BATTERY_THINKING_PROMPT=3

# One request of the output battery. The face names the sampling: the greedy
# faces are deterministic, the sampled face samples at the posture's recipe,
# the checkpoint card's own non-thinking sampling parameters; the chat kinds
# switch the template's thinking off except on the thinking face. The request
# and the whole response are written under the stem; prints "ok" or the
# reason the answer is not a real generation.
battery_request() {  # battery_request <dir> <stem> <model> <kind> <face> <prompt> <seed> <sample> [<salt> [<lp>]]
  local dir=$1 stem=$2 model=$3 kind=$4 face=$5 prompt=$6 seed=$7 sample=$8 salt=${9:-} lp=${10:-}
  local body code tokens text text_filter endpoint=$kind
  if [ "$kind" = chat ]; then
    endpoint=chat/completions
    # the chat protocol at the tag names the reasoning field "reasoning" and
    # renames the deprecated "reasoning_content" on the way out; both are read
    text_filter='(.choices[0].message.content // "") + (.choices[0].message.reasoning // "") + (.choices[0].message.reasoning_content // "")'
    case "$face" in
      greedy) body=$(jq -nc --arg m "$model" --arg p "$prompt" '{model: $m, messages: [{role: "user", content: $p}], max_tokens: 128, temperature: 0, chat_template_kwargs: {enable_thinking: false}}') ;;
      sampled) body=$(jq -nc --arg m "$model" --arg p "$prompt" --argjson s "$seed" --argjson r "$sample" '{model: $m, messages: [{role: "user", content: $p}], max_tokens: 128, seed: $s} + $r + {chat_template_kwargs: {enable_thinking: false}}') ;;
      thinking) body=$(jq -nc --arg m "$model" --arg p "$prompt" '{model: $m, messages: [{role: "user", content: $p}], max_tokens: 512, temperature: 0, chat_template_kwargs: {enable_thinking: true}}')
        # The XP-09 repro ladder's margin instrument: a pass's thinking
        # requests carry the top-2 logprobs (a read-out at the tag -- the
        # sampled tokens and the prefix-cache keys are unchanged). The
        # argument is empty for every stock battery face, so the body is
        # byte-identical wherever the ladder does not name it.
        if [ -n "$lp" ]; then body=$(jq -c '. + {logprobs: true, top_logprobs: 2}' <<<"$body"); fi ;;
      *) echo "face_$face"; return 1 ;;
    esac
  else
    endpoint=completions
    text_filter='.choices[0].text // ""'
    case "$face" in
      greedy) body=$(jq -nc --arg m "$model" --arg p "$prompt" '{model: $m, prompt: $p, max_tokens: 128, temperature: 0}') ;;
      sampled) body=$(jq -nc --arg m "$model" --arg p "$prompt" --argjson s "$seed" --argjson r "$sample" '{model: $m, prompt: $p, max_tokens: 128, seed: $s} + $r') ;;
      *) echo "face_$face"; return 1 ;;
    esac
  fi
  # A salted request is the in-boot repeat of its face (D-35): the first
  # block's hash takes the salt (vllm/v1/core/kv_cache_utils.py at the tag),
  # so the prefix cache serves the repeat as cold as a fresh boot would -- the
  # form of upstream's own salted warmup (vllm/benchmarks/serve.py). The chat
  # and completion protocols at the tag validate the field: non-empty, at most
  # 128 characters, none of @, / or a backslash. The body is read from
  # standard input, so jq runs without -n: with it the input is null and the
  # request would be the salt alone (the subset smoke of 2026-12-24).
  if [ -n "$salt" ]; then body=$(jq -c --arg s "$salt" '. + {cache_salt: $s}' <<<"$body"); fi
  printf '%s\n' "$body" > "$dir/${stem}_request.json"
  code=$(curl -s -m "$GEN_TIMEOUT" -o "$dir/${stem}_response.json" -w '%{http_code}' -H 'Content-Type: application/json' -d @"$dir/${stem}_request.json" "$BASE_URL/v1/$endpoint" 2>/dev/null)
  printf '%s\n' "$code" > "$dir/${stem}_http_code.txt"
  if [ "$code" != 200 ]; then echo "http_$code"; return 1; fi
  tokens=$(jq -r '.usage.completion_tokens // 0' "$dir/${stem}_response.json" 2>/dev/null)
  text=$(jq -r "$text_filter" "$dir/${stem}_response.json" 2>/dev/null)
  if [ -z "$text" ]; then echo "empty_text tokens=$tokens"; return 1; fi
  if ! is_uint "$tokens" || ! [ "$tokens" -gt 0 ]; then echo "tokens_$tokens"; return 1; fi
  echo ok
}

# The output battery on a fresh engine: every prompt in the greedy and the
# sampled face (the seed 1000 + the prompt's index, at the posture's
# recipe), and the thinking face on the chat kinds. The responses are
# hashed into SHA256RESPONSES. Sets
# BATTERY_N, BATTERY_N_OK and BATTERY_FIRST (the first answer that is not
# a real generation).
run_battery() {  # run_battery <dir> <model> <kind> <sample>
  local dir=$1 model=$2 kind=$3 sample=$4 i face prompt stem reason
  local faces=(greedy sampled)
  [ "$kind" = chat ] && faces+=(thinking)
  mkdir -p "$dir"
  BATTERY_N=0 BATTERY_N_OK=0 BATTERY_FIRST=
  for i in "${!BATTERY_PROMPTS[@]}"; do
    for face in "${faces[@]}"; do
      [ "$face" = thinking ] && [ "$i" -ne "$BATTERY_THINKING_PROMPT" ] && continue
      prompt=${BATTERY_PROMPTS[$i]}
      stem=$(printf 'prompt%02d_%s' "$i" "$face")
      BATTERY_N=$((BATTERY_N + 1))
      if reason=$(battery_request "$dir" "$stem" "$model" "$kind" "$face" "$prompt" $((1000 + i)) "$sample"); then
        BATTERY_N_OK=$((BATTERY_N_OK + 1))
      elif [ -z "$BATTERY_FIRST" ]; then
        BATTERY_FIRST="$stem.$reason"
      fi
    done
  done
  (cd "$dir" && sha256sum ./*_response.json) > "$dir/SHA256RESPONSES" 2>/dev/null
  content_hashes "$dir" "$kind"
}

# The content hashes of a directory of responses (D-35): SHA256CONTENT, one
# line per response in SHA256RESPONSES' form, the hash of the answer's text
# -- the battery's filter of the kind -- its finish reason and its
# completion tokens: the bytes a compare of answers reads. SHA256RESPONSES
# hashes whole files, whose id, created and system fingerprint differ per
# request, so it proves a file and never an answer. A carriage return is
# dropped from the text (a native jq ends its lines with one): the hash is
# the same on every host.
content_hashes() {  # content_hashes <dir> <kind>
  local dir=$1 kind=$2 f text finish tokens filter
  if [ "$kind" = chat ]; then filter=$NONTEXT_FILTER; else filter='.choices[0].text // ""'; fi
  : > "$dir/SHA256CONTENT"
  for f in "$dir"/*_response.json; do
    [ -e "$f" ] || continue
    text=$(jq -r "$filter" "$f" 2>/dev/null | tr -d '\r')
    finish=$(jq -r '.choices[0].finish_reason // "none"' "$f" 2>/dev/null | tr -d '\r\n')
    tokens=$(jq -r '.usage.completion_tokens // 0' "$f" 2>/dev/null | tr -d '\r\n')
    printf '%s  ./%s\n' "$(printf '%s\n%s\n%s\n' "$text" "$finish" "${tokens:-0}" | sha256sum | cut -d' ' -f1)" "${f##*/}"
  done >> "$dir/SHA256CONTENT"
}

# The in-boot repeat of the battery's deterministic faces (D-35): the greedy
# face and, on the chat kinds, the thinking face, each sent again under its
# own stem with the cache salt, into the repeat's directory; the first pass's
# responses, counters and checksums stay the reference bytes. Both
# directories get their content hashes. Sets BATTERY_REPEAT_N (the faces
# repeated), BATTERY_REPEAT_SAME (those whose content hash equals the first
# pass's) and BATTERY_REPEAT_FIRST (the stem of the first that differs, "-"
# when none).
run_battery_repeat() {  # run_battery_repeat <dir> <first dir> <model> <kind> <sample>
  local dir=$1 first=$2 model=$3 kind=$4 sample=$5 i face prompt stem
  local faces=(greedy)
  [ "$kind" = chat ] && faces+=(thinking)
  mkdir -p "$dir"
  BATTERY_REPEAT_N=0 BATTERY_REPEAT_SAME=0 BATTERY_REPEAT_FIRST=-
  for i in "${!BATTERY_PROMPTS[@]}"; do
    for face in "${faces[@]}"; do
      [ "$face" = thinking ] && [ "$i" -ne "$BATTERY_THINKING_PROMPT" ] && continue
      prompt=${BATTERY_PROMPTS[$i]}
      stem=$(printf 'prompt%02d_%s' "$i" "$face")
      BATTERY_REPEAT_N=$((BATTERY_REPEAT_N + 1))
      battery_request "$dir" "$stem" "$model" "$kind" "$face" "$prompt" $((1000 + i)) "$sample" "$REPEAT_SALT" >/dev/null
    done
  done
  (cd "$dir" && sha256sum ./*_response.json) > "$dir/SHA256RESPONSES" 2>/dev/null
  content_hashes "$dir" "$kind"
  read -r BATTERY_REPEAT_SAME BATTERY_REPEAT_FIRST < <(awk 'NR == FNR { if ($1 != "") first[$2] = $1; next }
    { if (($2 in first) && first[$2] == $1) same++; else if (diff == "") { diff = $2; sub(/^\.\//, "", diff); sub(/_response\.json$/, "", diff) } }
    END { printf "%d %s\n", same, (diff == "" ? "-" : diff) }' "$first/SHA256CONTENT" "$dir/SHA256CONTENT")
}

# Whether one response's content hash is equal in two SHA256CONTENT files.
answer_same() {  # answer_same <SHA256CONTENT> <SHA256CONTENT> <response name>
  local a b
  a=$(awk -v n="./$3" '$2 == n { print $1 }' "$1") b=$(awk -v n="./$3" '$2 == n { print $1 }' "$2")
  if [ -n "$a" ] && [ "$a" = "$b" ]; then echo 1; else echo 0; fi
}

# The XP-09 repro ladder (the D-35 plan .scratch/xp09_repro_plan.md): four
# more passes of the battery's faces around the stock battery's own two,
# every thinking request carrying the top-2 logprob margins. C and D run
# under fresh cold salts (namespaces no earlier pass populated), E unsalted
# (warm: the battery's own blocks), F under the stock repeat salt (warm:
# the repeat's namespace) -- within a pass each face repopulates its
# namespace's shared prefix exactly as the stock battery does, so the
# cross-pass compares are the measurement: a fresh pass's stored blocks
# against the stock passes' stored ones at the same request shape. The
# divergence counts are DATA for the leg's analyzer, never this face's
# gate: the face reddens only when a request fails. Sets REPRO_N,
# REPRO_N_OK and REPRO_FIRST; each pass writes its own SHA256RESPONSES and
# SHA256CONTENT.
run_repro_ladder() {  # run_repro_ladder <adir> <model> <kind> <sample>
  local adir=$1 model=$2 kind=$3 sample=$4 p salt dir i face prompt stem reason pok ptotal
  local faces=(greedy sampled)
  [ "$kind" = chat ] && faces+=(thinking)
  REPRO_N=0 REPRO_N_OK=0 REPRO_FIRST=-
  for p in c d e f; do
    case $p in
      c) salt=vllm-xpu-repro-c ;;
      d) salt=vllm-xpu-repro-d ;;
      e) salt= ;;
      f) salt=$REPEAT_SALT ;;
    esac
    dir=$adir/repro_$p
    mkdir -p "$dir"
    pok=0 ptotal=0
    for i in "${!BATTERY_PROMPTS[@]}"; do
      for face in "${faces[@]}"; do
        [ "$face" = thinking ] && [ "$i" -ne "$BATTERY_THINKING_PROMPT" ] && continue
        prompt=${BATTERY_PROMPTS[$i]}
        stem=$(printf 'prompt%02d_%s' "$i" "$face")
        ptotal=$((ptotal + 1))
        REPRO_N=$((REPRO_N + 1))
        if reason=$(battery_request "$dir" "$stem" "$model" "$kind" "$face" "$prompt" $((1000 + i)) "$sample" "$salt" 1); then
          REPRO_N_OK=$((REPRO_N_OK + 1))
          pok=$((pok + 1))
        elif [ "$REPRO_FIRST" = "-" ]; then
          REPRO_FIRST="$p.$stem.$reason"
        fi
      done
    done
    (cd "$dir" && sha256sum ./*_response.json) > "$dir/SHA256RESPONSES" 2>/dev/null
    content_hashes "$dir" "$kind"
    echo "REPRO_PASS_$p n_ok=$pok of $ptotal"
  done
}

# The XP-10 seat arms (the D-35 plan .scratch/xp09_seat_plan.md): the
# cross-pass logit perturbation's carrier census. A1/A2/A3 send the
# battery's own thinking probe under three fresh salts (cold namespaces
# no earlier request populated), the churn is a different prompt's own
# 512-token thinking generation under its own fresh salt between the
# colds (no logprobs: its bytes are engine state, never evidence), and
# W1 sends the probe under the a1 salt again (warm, rides A1's blocks).
# The probe arms carry the top-2 logprob margin instrument exactly as
# the repro ladder's thinking requests do. The arms' logit deltas are
# DATA for the leg's analyzer, never this face's gate: the face reddens
# only when a request fails. Sets SEAT_N, SEAT_N_OK, SEAT_FIRST and
# SEAT_SKIP; each arm writes its own SHA256RESPONSES and
# SHA256CONTENT.
run_seat_arms() {  # run_seat_arms <adir> <model> <kind> <sample>
  local adir=$1 model=$2 kind=$3 sample=$4 arm salt lp i prompt stem reason
  local arms_given
  if [ "$kind" != chat ]; then
    # The arms ride the thinking face, a chat-kind face alone: a
    # completion-kind posture records the skip, never a red (the
    # non-text repeat's own law -- a record, never a gate).
    SEAT_N=0 SEAT_N_OK=0 SEAT_FIRST=- SEAT_SKIP=1
    return 0
  fi
  SEAT_N=0 SEAT_N_OK=0 SEAT_FIRST=- SEAT_SKIP=0
  IFS=, read -r -a arms_given <<<"$SEAT_ARMS"
  for arm in "${arms_given[@]}"; do
    case $arm in
      a1|w1) i=$BATTERY_THINKING_PROMPT; salt=vllm-xpu-seat-a1; lp=1 ;;
      a2) i=$BATTERY_THINKING_PROMPT; salt=vllm-xpu-seat-a2; lp=1 ;;
      a3) i=$BATTERY_THINKING_PROMPT; salt=vllm-xpu-seat-a3; lp=1 ;;
      churn) i=$(( ${#BATTERY_PROMPTS[@]} - 1 )); salt=vllm-xpu-seat-churn; lp= ;;
      *) echo "seat_arm_$arm"; return 1 ;;
    esac
    prompt=${BATTERY_PROMPTS[$i]}
    stem=$(printf 'prompt%02d_thinking' "$i")
    dir=$adir/seat_$arm
    mkdir -p "$dir"
    SEAT_N=$((SEAT_N + 1))
    if reason=$(battery_request "$dir" "$stem" "$model" "$kind" thinking "$prompt" $((1000 + i)) "$sample" "$salt" "$lp"); then
      SEAT_N_OK=$((SEAT_N_OK + 1))
      echo "SEAT_ARM_$arm n_ok=1 of 1"
    else
      [ "$SEAT_FIRST" = "-" ] && SEAT_FIRST="$arm.$stem.$reason"
      echo "SEAT_ARM_$arm n_ok=0 of 1 reason=$reason"
    fi
    (cd "$dir" && sha256sum ./*_response.json) > "$dir/SHA256RESPONSES" 2>/dev/null
    content_hashes "$dir" "$kind"
  done
}

# The synthetic video comes from upstream's own generator inside the image
# (RandomMultiModalDataset.generate_synthetic_video, the random-mm
# dataset of the benchmark client): seeded, 16 frames of 128x128. The
# platform switch is the CLI's own for the bench command
# (vllm/entrypoints/cli/main.py at the tag).
NONTEXT_VIDEO_PROGRAM='import sys
from vllm import platforms
if platforms.current_platform.is_unspecified():
    from vllm.platforms.cpu import CpuPlatform
    platforms.current_platform = CpuPlatform()
import numpy as np
from vllm.benchmarks.datasets.datasets import RandomMultiModalDataset


class Seeded:
    _rng = np.random.default_rng(20261220)


sys.stdout.buffer.write(RandomMultiModalDataset.generate_synthetic_video(Seeded(), 128, 128, 16)["bytes"])
'

# The guided-output lane (D-22): the serve line's structured-outputs
# configuration and its three grammars. The backend is named -- under auto
# the engine picks one and logs nothing of it -- with the compact form, the
# switch xgrammar's alone (vllm/config/structured_outputs.py at the tag).
# The JSON schema's every value is an enum, so a prose answer cannot
# conform; the expression and the choice list are the forms of upstream's
# own entrypoint tests (tests/entrypoints/e2e/openai/chat_completion/
# test_chat.py at the tag), a bounded answer in place of its address form.
GUIDED_SO_CONFIG='{"backend":"xgrammar","disable_any_whitespace":true}'
GUIDED_SCHEMA='{"type":"object","properties":{"verdict":{"type":"string","enum":["yes","no"]},"tone":{"type":"string","enum":["formal","casual"]}},"required":["verdict","tone"],"additionalProperties":false}'
GUIDED_JSON_PROMPT='In one plain sentence: is water wet?'
GUIDED_PATTERN='\{"answer": [0-9]+\}'
GUIDED_REGEX_PROMPT='What is 361 plus 30? Give the number.'
GUIDED_OPTIONS='["Python","Java","JavaScript"]'
GUIDED_CHOICE_PROMPT='Name a programming language.'

# One non-text request: one asset as a data URL and a text prompt, through
# the chat endpoint's content parts in the benchmark client's form (the
# random-mm dataset of vllm/benchmarks/datasets/datasets.py at the tag).
# The asset precedes the text, the Gemma 4 model card's documented order
# ("place image content before the text in your prompt"); the gemma
# postures pass their chat template for this route (the header's decision).
# The request and the whole response are kept; prints "ok" or the reason.
NONTEXT_FILTER='(.choices[0].message.content // "") + (.choices[0].message.reasoning // "") + (.choices[0].message.reasoning_content // "")'

# The shape of one answer, from the response's own bytes: the text of the
# lane's filter, its length, its smallest period (the least p that
# reproduces the whole text; its length when none does), its loop (1 when
# the period is at most half the length: two or more exact repeats of one
# unit), its completion tokens and its finish reason. Prints
# "chars=<n> period=<p> loop=<0|1> tokens=<n> finish=<reason>".
answer_shape() {  # answer_shape <response.json>
  local text n p i found=0 tokens finish
  text=$(jq -r "$NONTEXT_FILTER" "$1" 2>/dev/null)
  n=${#text}
  if [ "$n" -eq 0 ]; then echo 'chars=0 period=0 loop=0 tokens=0 finish=none'; return 0; fi
  for ((p = 1; p <= n / 2; p++)); do
    found=1
    for ((i = p; i < n; i++)); do
      if [ "${text:i:1}" != "${text:i-p:1}" ]; then found=0; break; fi
    done
    [ "$found" = 1 ] && break
  done
  [ "$found" = 1 ] || p=$n
  tokens=$(jq -r '.usage.completion_tokens // 0' "$1" 2>/dev/null)
  finish=$(jq -r '.choices[0].finish_reason // "none"' "$1" 2>/dev/null | tr -d '\r\n')
  echo "chars=$n period=$p loop=$((p <= n / 2 ? 1 : 0)) tokens=${tokens:-0} finish=${finish:-none}"
}

# The text-only control of the non-text lane: the lane's prompt with no
# asset, through the same template and the same thinking switch. The
# request, the response, the HTTP code and the shape of the answer are
# kept; a record, never a verdict.
control_request() {  # control_request <dir> <model>
  local dir=$1 model=$2 body code
  body=$(jq -nc --arg m "$model" \
    '{model: $m, messages: [{role: "user", content: "Describe what you see in one sentence."}], max_tokens: 128, temperature: 0, chat_template_kwargs: {enable_thinking: false}}')
  printf '%s\n' "$body" > "$dir/control_request.json"
  code=$(curl -s -m "$GEN_TIMEOUT" -o "$dir/control_response.json" -w '%{http_code}' -H 'Content-Type: application/json' -d @"$dir/control_request.json" "$BASE_URL/v1/chat/completions" 2>/dev/null)
  printf '%s\n' "$code" > "$dir/control_http_code.txt"
  answer_shape "$dir/control_response.json" > "$dir/control.txt"
}

nontext_request() {  # nontext_request <dir> <model> <part> <mime> <asset> [<salt>]
  local dir=$1 model=$2 part=$3 mime=$4 asset=$5 salt=${6:-} body code tokens text
  # The asset's base64 reaches jq through its input, never an argument: Linux
  # caps one argument at 128 KiB, and the synthetic video's base64 is 197756
  # bytes (the third host leg: jq's "Argument list too long", an empty
  # request, a 400). The client at the tag builds its data URL in process
  # (vllm/benchmarks/datasets/datasets.py); a shell harness moves the bytes
  # by pipe.
  body=$(base64 < "$asset" | jq -Rnc --arg m "$model" --arg part "$part" --arg mime "$mime" \
    '{model: $m, messages: [{role: "user", content: [({type: $part} + {($part): {url: ("data:" + $mime + ";base64," + ([inputs] | join("")))}}), {type: "text", text: "Describe what you see in one sentence."}]}], max_tokens: 128, temperature: 0, chat_template_kwargs: {enable_thinking: false}}')
  # the salt of the lane's in-boot repeat, as battery_request's
  if [ -n "$salt" ]; then body=$(jq -c --arg s "$salt" '. + {cache_salt: $s}' <<<"$body"); fi
  printf '%s\n' "$body" > "$dir/${part}_request.json"
  code=$(curl -s -m "$GEN_TIMEOUT" -o "$dir/${part}_response.json" -w '%{http_code}' -H 'Content-Type: application/json' -d @"$dir/${part}_request.json" "$BASE_URL/v1/chat/completions" 2>/dev/null)
  printf '%s\n' "$code" > "$dir/${part}_http_code.txt"
  if [ "$code" != 200 ]; then echo "http_$code"; return 1; fi
  tokens=$(jq -r '.usage.completion_tokens // 0' "$dir/${part}_response.json" 2>/dev/null)
  text=$(jq -r "$NONTEXT_FILTER" "$dir/${part}_response.json" 2>/dev/null)
  if [ -z "$text" ]; then echo "empty_text tokens=$tokens"; return 1; fi
  if ! is_uint "$tokens" || ! [ "$tokens" -gt 0 ]; then echo "tokens_$tokens"; return 1; fi
  echo ok
}

# The loop flag of a recorded shape.
loop_of() { sed -n 's/.*loop=\([01]\).*/\1/p' "$1" 2>/dev/null; }

# The non-text lane: one image and one video through the vision tower,
# the text-only control on the postures that pass a chat template. Sets
# NONTEXT_N_OK and NONTEXT_WHY (the part that failed and why),
# NONTEXT_SHAPE (the loop of each answer and whether the two are the
# same text) and NONTEXT_VERDICT (empty, or why a description posture's
# answers are no description: loop or same; the verdict line of the lane
# carries the word only when it refuses). The shape of every answer
# is written under the lane's directory -- image_shape.txt,
# video_shape.txt, control.txt -- and together into answers.txt; the
# responses' content hashes into SHA256CONTENT (content_hashes). The optional
# salt makes the lane the in-boot repeat of an earlier one (D-35).
run_nontext() {  # run_nontext <dir> <model> <describe> <control> [<salt>]
  local dir=$1 model=$2 describe=$3 control=$4 salt=${5:-} reason iloop vloop same itext vtext
  mkdir -p "$dir"
  NONTEXT_N_OK=0 NONTEXT_WHY='' NONTEXT_VERDICT=''
  if reason=$(nontext_request "$dir" "$model" image_url image/png "$NONTEXT_IMAGE" "$salt"); then
    NONTEXT_N_OK=$((NONTEXT_N_OK + 1))
  else
    NONTEXT_WHY="image=$reason"
  fi
  answer_shape "$dir/image_url_response.json" > "$dir/image_shape.txt"
  if reason=$(nontext_request "$dir" "$model" video_url video/mp4 "$NONTEXT_VIDEO" "$salt"); then
    NONTEXT_N_OK=$((NONTEXT_N_OK + 1))
  else
    NONTEXT_WHY="${NONTEXT_WHY:+$NONTEXT_WHY }video=$reason"
  fi
  answer_shape "$dir/video_url_response.json" > "$dir/video_shape.txt"
  iloop=$(loop_of "$dir/image_shape.txt") vloop=$(loop_of "$dir/video_shape.txt")
  itext=$(jq -r "$NONTEXT_FILTER" "$dir/image_url_response.json" 2>/dev/null)
  vtext=$(jq -r "$NONTEXT_FILTER" "$dir/video_url_response.json" 2>/dev/null)
  if [ -n "$itext" ] && [ "$itext" = "$vtext" ]; then same=1; else same=0; fi
  NONTEXT_SHAPE="loop=${iloop:-0},${vloop:-0} same=$same"
  {
    printf 'image %s\n' "$(cat "$dir/image_shape.txt")"
    printf 'video %s\n' "$(cat "$dir/video_shape.txt")"
  } > "$dir/answers.txt"
  if [ "$control" = 1 ]; then
    control_request "$dir" "$model"
    printf 'control %s\n' "$(cat "$dir/control.txt")" >> "$dir/answers.txt"
  fi
  content_hashes "$dir" chat
  [ "$describe" = 1 ] || return 0
  if [ "${iloop:-0}${vloop:-0}" != 00 ]; then NONTEXT_VERDICT=loop
  elif [ "$same" = 1 ]; then NONTEXT_VERDICT=same
  fi
}

# One guided request through the chat endpoint: the body as given, the
# request, the whole response and the HTTP code kept under the stem.
# Prints the HTTP code.
guided_post() {  # guided_post <dir> <stem> <body>
  local dir=$1 stem=$2 code
  printf '%s\n' "$3" > "$dir/${stem}_request.json"
  code=$(curl -s -m "$GEN_TIMEOUT" -o "$dir/${stem}_response.json" -w '%{http_code}' \
    -H 'Content-Type: application/json' -d @"$dir/${stem}_request.json" "$BASE_URL/v1/chat/completions" 2>/dev/null)
  printf '%s\n' "$code" > "$dir/${stem}_http_code.txt"
  echo "$code"
}

# The judgement of one guided answer, from the response's own bytes: HTTP
# 200, finish_reason stop, and a content the jq program given accepts (the
# program's own options follow it). Prints "ok" or the reason -- the
# server's message when it refused, the finish reason when the bound ended
# the answer, the answer itself when it broke its grammar.
guided_content() {  # guided_content <dir> <stem> <jq program> [<jq option>...]
  local dir=$1 stem=$2 program=$3 code
  shift 3
  code=$(cat "$dir/${stem}_http_code.txt" 2>/dev/null)
  if [ "$code" != 200 ]; then
    echo "http_${code:-none} $(jq -r '.error.message // .message // empty' "$dir/${stem}_response.json" 2>/dev/null | one_line)"
    return 1
  fi
  if ! jq -e '.choices[0].finish_reason == "stop"' "$dir/${stem}_response.json" >/dev/null 2>&1; then
    echo "finish_$(jq -r '.choices[0].finish_reason // "none"' "$dir/${stem}_response.json" 2>/dev/null | tr -d '\r\n')"
    return 1
  fi
  if jq -e "$@" "$program" "$dir/${stem}_response.json" >/dev/null 2>&1; then
    echo ok
  else
    echo "bad_answer $(jq -r '.choices[0].message.content // empty' "$dir/${stem}_response.json" 2>/dev/null | one_line)"
  fi
}

# The guided-output lane: three requests whose grammars differ in form, each
# judged against its own, thinking off. The JSON answer is judged twice, on
# its schema and on its whitespace. Sets GUIDED_JSON, GUIDED_COMPACT,
# GUIDED_REGEX and GUIDED_CHOICE: "ok" or the reason; the grammars carry
# other names, so no verdict can stand in for a grammar.
run_guided() {  # run_guided <dir> <model>
  local dir=$1 model=$2 body
  mkdir -p "$dir"
  body=$(jq -nc --arg m "$model" --arg p "$GUIDED_JSON_PROMPT" --argjson s "$GUIDED_SCHEMA" \
    '{model: $m, messages: [{role: "user", content: $p}], max_tokens: 64, temperature: 0, chat_template_kwargs: {enable_thinking: false}, response_format: {type: "json_schema", json_schema: {name: "verdict", schema: $s}}}')
  guided_post "$dir" json "$body" >/dev/null
  GUIDED_JSON=$(guided_content "$dir" json '.choices[0].message.content | fromjson | (.verdict == "yes" or .verdict == "no") and (.tone == "formal" or .tone == "casual") and ((keys_unsorted | sort) == ["tone", "verdict"])')
  if [ "$GUIDED_JSON" = ok ]; then
    GUIDED_COMPACT=$(guided_content "$dir" json '.choices[0].message.content | test("[ \t\r\n]") | not')
  else
    GUIDED_COMPACT=$GUIDED_JSON
  fi
  body=$(jq -nc --arg m "$model" --arg p "$GUIDED_REGEX_PROMPT" --arg r "$GUIDED_PATTERN" \
    '{model: $m, messages: [{role: "user", content: $p}], max_tokens: 64, temperature: 0, chat_template_kwargs: {enable_thinking: false}, structured_outputs: {regex: $r}}')
  guided_post "$dir" regex "$body" >/dev/null
  # shellcheck disable=SC2016
  GUIDED_REGEX=$(guided_content "$dir" regex '.choices[0].message.content | test("^(?:" + $r + ")$")' --arg r "$GUIDED_PATTERN")
  body=$(jq -nc --arg m "$model" --arg p "$GUIDED_CHOICE_PROMPT" --argjson c "$GUIDED_OPTIONS" \
    '{model: $m, messages: [{role: "user", content: $p}], max_tokens: 64, temperature: 0, chat_template_kwargs: {enable_thinking: false}, structured_outputs: {choice: $c}}')
  guided_post "$dir" choice "$body" >/dev/null
  # shellcheck disable=SC2016
  GUIDED_CHOICE=$(guided_content "$dir" choice '.choices[0].message.content as $x | $c | index($x) != null' --argjson c "$GUIDED_OPTIONS")
}

# The guided-output boot of one posture: the posture's arguments and the
# structured-outputs configuration on the serve line, the three guided
# requests, the census against the named backend. A boot that did not
# happen is its own red and the posture's measurement boot still runs; the
# cards never freeing stops the leg there, as everywhere.
guided_boot() {  # guided_boot <name> <dir>
  local c=$1-c dir=$2
  P_SO=xgrammar P_WS=True
  if ! boot_engine "$c" "$dir" "vllm-xpu-$c" --structured-outputs-config "$GUIDED_SO_CONFIG"; then
    P_SO=auto P_WS=False
    [ "$ABORT" = 1 ] && return 1
    return 0
  fi
  stamp "$c guided start"
  run_guided "$dir/guided" "$P_MODEL"
  stamp "$c guided done"
  if [ "$GUIDED_JSON" = ok ]; then pass "GUIDED_JSON_$c"; else red "GUIDED_JSON_$c" "$GUIDED_JSON"; fi
  if [ "$GUIDED_REGEX" = ok ]; then pass "GUIDED_REGEX_$c"; else red "GUIDED_REGEX_$c" "$GUIDED_REGEX"; fi
  if [ "$GUIDED_CHOICE" = ok ]; then pass "GUIDED_CHOICE_$c"; else red "GUIDED_CHOICE_$c" "$GUIDED_CHOICE"; fi
  if [ "$GUIDED_COMPACT" = ok ]; then pass "GUIDED_COMPACT_$c"; else red "GUIDED_COMPACT_$c" "$GUIDED_COMPACT"; fi
  census_posture "$c" "$CID" "$dir"
  stop_engine "$c" "$CID" "$dir" 0
  P_SO=auto P_WS=False
  return 0
}

# Every flag the client gets in bench_cell, in its order: the preflight
# proves the image's client takes each of them (the twin proves the two
# agree).
BENCH_FLAGS=(
  --backend --base-url --endpoint --model --dataset-name --random-input-len
  --random-output-len --random-range-ratio --num-prompts --max-concurrency
  --request-rate --temperature --seed --num-warmups --ignore-eos --disable-tqdm
  --save-result --save-detailed --result-dir --result-filename
  --percentile-metrics --trust-remote-code
)

# A captured error or log as one line of at most 120 bytes: every run of
# whitespace (a native client's CRLF included) becomes one space and the
# ends are trimmed, so the verdict line that carries it is canonical.
one_line() {
  tr -s '[:space:]' ' ' | head -c 120 | sed -e 's/^ *//' -e 's/ *$//'
}

# One run of one rate cell through upstream's own client inside the image
# under test: the random dataset at exact lengths, greedy, its own seed so
# no prompt repeats and nothing hits the prefix cache, the first request
# resent once as a salted warmup. The client's container line, stdout and
# detailed result are written under the stem; a hang past BENCH_TIMEOUT is
# the cell's red. Prints "ok" or the reason the run yielded no result.
bench_cell() {  # bench_cell <dir> <stem> <model> <input-len> <output-len> <num-prompts> <concurrency> <seed> <trust-remote-code>
  local dir=$1 stem=$2 model=$3 in_len=$4 out_len=$5 n=$6 conc=$7 seed=$8 trc=$9
  local rc cname="vllm-xpu-bench-$2"
  local cmd=()
  cmd=(docker run --rm --name "$cname" --network host
    --volume "$MODEL_ROOT:$MODEL_MOUNT:ro" --volume "$dir:/bench" --entrypoint vllm "$IMAGE"
    bench serve --backend openai --base-url "$BASE_URL" --endpoint /v1/completions --model "$model"
    --dataset-name random --random-input-len "$in_len" --random-output-len "$out_len" --random-range-ratio 0.0
    --num-prompts "$n" --max-concurrency "$conc" --request-rate inf --temperature 0 --seed "$seed"
    --num-warmups 1 --ignore-eos --disable-tqdm --save-result --save-detailed
    --result-dir /bench --result-filename "$stem.json" --percentile-metrics "ttft,tpot,itl")
  [ "$trc" = 1 ] && cmd+=(--trust-remote-code)
  printf '%q ' "${cmd[@]}" > "$dir/${stem}_cmd.txt"
  printf '\n' >> "$dir/${stem}_cmd.txt"
  remove_container "$cname"
  timeout "$BENCH_TIMEOUT" "${cmd[@]}" > "$dir/${stem}.log" 2>&1
  rc=$?
  printf '%s\n' "$rc" > "$dir/${stem}_rc.txt"
  remove_container "$cname"
  [ "$rc" -eq 0 ] || { echo "rc=$rc"; return 1; }
  [ -s "$dir/$stem.json" ] || { echo "no_result"; return 1; }
  echo ok
}

# The rate of one bench result in tokens per second, from the client's
# token-true per-request arrays: solo and prefill are the mean over the
# requests of the one request's tokens over its seconds, aggregate is the
# client's own output_throughput (every completion token over the wall time
# of the four).
bench_rate() {  # bench_rate <json> <cell>
  case "$2" in
    solo) jq -r '[.output_lens, .latencies] | transpose | map(.[0] / .[1]) | (add / length) * 1000 | round / 1000 | tostring' "$1" 2>/dev/null ;;
    agg) jq -r '.output_throughput * 1000 | round / 1000 | tostring' "$1" 2>/dev/null ;;
    prefill8k | prefill32k) jq -r '[.input_lens, .ttfts] | transpose | map(.[0] / .[1]) | (add / length) * 1000 | round / 1000 | tostring' "$1" 2>/dev/null ;;
  esac
}

# The rate lanes on a fresh engine: four cells, RUNS runs each on its own
# sample. Every run's line goes to rates.txt and every cell's mean over its
# green runs to means.txt. A run is counted when the client completed every
# request and the arrays yielded a positive rate; otherwise its line carries
# the cause (the identity's window against the cell's input length, the
# client's first error). Sets BENCH_N, BENCH_N_OK and BENCH_FIRST.
run_bench() {  # run_bench <dir> <model> <name> <trust-remote-code>
  local dir=$1 model=$2 name=$3 trc=$4 run cell stem reason rate completed failed err window
  local in_len out_len n conc
  mkdir -p "$dir"
  BENCH_N_OK=0 BENCH_N=0 BENCH_FIRST=
  : > "$dir/rates.txt"
  window=$(jq -r '.data[0].max_model_len // "na"' "$dir/../identity.json" 2>/dev/null)
  for run in $(seq 1 "$RUNS"); do
    for cell in solo agg prefill8k prefill32k; do
      case "$cell" in
        solo) in_len=64 out_len=200 n=2 conc=1 ;;
        agg) in_len=64 out_len=256 n=4 conc=4 ;;
        prefill8k) in_len=8192 out_len=4 n=2 conc=1 ;;
        prefill32k) in_len=32768 out_len=4 n=2 conc=1 ;;
      esac
      stem=$(printf '%s_run%d' "$cell" "$run")
      BENCH_N=$((BENCH_N + 1))
      if ! reason=$(bench_cell "$dir" "$stem" "$model" "$in_len" "$out_len" "$n" "$conc" $((20261220 + run)) "$trc"); then
        err=$(one_line < "$dir/$stem.log")
        printf '%s run=%d FAIL %s err=%s\n' "$cell" "$run" "$reason" "$err" >> "$dir/rates.txt"
        [ -n "$BENCH_FIRST" ] || BENCH_FIRST="$stem $reason err=$err"
        continue
      fi
      completed=$(jq -r '.completed // "na"' "$dir/$stem.json" 2>/dev/null)
      failed=$(jq -r '.failed // "na"' "$dir/$stem.json" 2>/dev/null)
      rate=na
      if [ "$completed" = "$n" ] && [ "$failed" = 0 ]; then rate=$(bench_rate "$dir/$stem.json" "$cell"); fi
      if [ -n "$rate" ] && [ "$rate" != na ] && [ "$rate" != null ] && [ "$rate" != 0 ]; then
        BENCH_N_OK=$((BENCH_N_OK + 1))
        printf '%s run=%d rate=%s\n' "$cell" "$run" "$rate" >> "$dir/rates.txt"
      else
        err=$(jq -r '.errors[0] // "none"' "$dir/$stem.json" 2>/dev/null | one_line)
        printf '%s run=%d FAIL completed=%s failed=%s rate=%s err=%s max_model_len=%s input_len=%d\n' \
          "$cell" "$run" "$completed" "$failed" "$rate" "$err" "$window" "$in_len" >> "$dir/rates.txt"
        [ -n "$BENCH_FIRST" ] || BENCH_FIRST="$stem completed=$completed failed=$failed rate=$rate err=$err max_model_len=$window input_len=$in_len"
      fi
    done
  done
  : > "$dir/means.txt"
  for cell in solo agg prefill8k prefill32k; do
    awk -v c="$cell" -v n="$name" '$1 == c && $3 ~ /^rate=/ {split($3, a, "="); s += a[2]; k++}
      END {if (k > 0) printf "RATE_%s_%s mean_tok_s=%g runs=%d\n", n, c, s / k, k; else printf "RATE_%s_%s mean_tok_s=na runs=0\n", n, c}' "$dir/rates.txt" >> "$dir/means.txt"
  done
}

# The preflight census; a refusal exits 3 before the device is touched.
preflight() {
  local name s n_gpu id weights mdir
  [ -n "$IMAGE" ] || refuse VLLM_TEST_XPU_IMAGE_unset
  [ -n "$OUT" ] || refuse VLLM_TEST_XPU_OUT_unset
  if [ -n "$SPEC_FILE" ]; then
    [ -f "$SPEC_FILE" ] || refuse spec_file_absent
    declare -F certificate_posture_spec >/dev/null 2>&1 \
      || refuse spec_file_no_spec
    declare -F certificate_posture_known >/dev/null 2>&1 \
      || refuse spec_file_no_known
    [ -n "$POSTURES" ] || refuse spec_postures_required
    declare -F certificate_posture_feasible >/dev/null 2>&1 \
      || refuse spec_file_no_feasible
    declare -F certificate_posture_faces >/dev/null 2>&1 \
      || refuse spec_file_no_faces
  fi
  # D-27: no host engine is incumbent between legs.
  case "$CHAIN" in stop | continue) ;; *) refuse "CHAIN_$CHAIN" ;; esac
  for s in "$PORT" "$BOOT_TIMEOUT" "$POLL_INTERVAL" "$QUIESCE_TIMEOUT" "$MEM_FREE_MIB" "$SETTLE" "$SETTLE_KILL" "$GEN_TIMEOUT" "$BENCH_TIMEOUT" "$RUNS"; do
    is_uint "$s" || refuse "not_a_number_$s"
  done
  [ "$POLL_INTERVAL" -ge 1 ] || refuse "POLL_INTERVAL_$POLL_INTERVAL"
  [ "$RUNS" -ge 1 ] || refuse "RUNS_$RUNS"
  for s in docker jq xpu-smi curl timeout sha256sum dmesg base64; do
    command -v "$s" >/dev/null 2>&1 || refuse "${s}_absent"
  done
  mkdir -p "$OUT" || refuse OUT_not_creatable
  [ -z "$(ls -A "$OUT")" ] || refuse OUT_not_empty
  mkdir -p "$OUT/preflight" "$OUT/close"
  date -u +%Y-%m-%dT%H:%M:%SZ > "$OUT/preflight/started_at.txt"
  sha256sum "$0" > "$OUT/runner_sha256.txt" 2>&1
  docker version --format '{{.Server.Version}}' > "$OUT/preflight/docker_version.txt" 2>&1 || refuse docker_unreachable
  docker image inspect "$IMAGE" --format '{{.Id}} {{.Created}} {{.Size}}' > "$OUT/preflight/image.txt" 2>&1 || refuse image_absent
  docker run --rm --entrypoint uv "$IMAGE" pip list > "$OUT/preflight/toolchain.txt" 2>&1 || red TOOLCHAIN
  # The benchmark client must be in the image under test and take every
  # flag the rate lanes pass. Its help is grouped at the tag
  # (vllm/utils/argparse_utils.py, FlexibleArgumentParser.format_help): the
  # bare --help names the groups only, --help=<word> the arguments matching
  # it, and --help=all the full help, where every flag is a line of its own.
  # The first flag missing names the refusal, before the leg boots.
  docker run --rm --entrypoint vllm "$IMAGE" bench serve --help=all > "$OUT/preflight/bench_client_help.txt" 2>&1 || refuse bench_client_absent
  for flag in "${BENCH_FLAGS[@]}"; do
    grep -q -E "^ *${flag}( |\$|\[)" "$OUT/preflight/bench_client_help.txt" \
      || { f=${flag#--}; refuse "bench_client_no_flag_${f//-/_}"; }
  done
  pass BENCH_CLIENT
  # The non-text lane's assets: a committed image of this repository, read
  # out of the image under test (the final stage copies the repository to
  # /vllm-workspace), and upstream's synthetic video from the benchmark
  # client's generator inside the same image; both recorded by checksum.
  NONTEXT_IMAGE=$OUT/preflight/nontext_image.png
  NONTEXT_VIDEO=$OUT/preflight/nontext_video.mp4
  docker run --rm --entrypoint cat "$IMAGE" /vllm-workspace/docs/assets/design/hybrid_kv_cache_manager/full_attn.png > "$NONTEXT_IMAGE" 2>"$OUT/preflight/nontext_image.err" || refuse nontext_image_absent
  docker run --rm --entrypoint python3 "$IMAGE" -c "$NONTEXT_VIDEO_PROGRAM" > "$NONTEXT_VIDEO" 2>"$OUT/preflight/nontext_video.err" || refuse nontext_video_absent
  [ -s "$NONTEXT_IMAGE" ] && [ -s "$NONTEXT_VIDEO" ] || refuse nontext_assets_empty
  sha256sum "$NONTEXT_IMAGE" "$NONTEXT_VIDEO" > "$OUT/preflight/nontext_assets_sha256.txt"
  pass NONTEXT_ASSETS
  xpu-smi --query-gpu=index,name,memory.used,memory.total --format=csv > "$OUT/preflight/gpus.csv" 2>&1
  n_gpu=$(grep -c -E '^[0-9]+,' "$OUT/preflight/gpus.csv")
  if [ "$n_gpu" -eq 2 ]; then pass GPU_COUNT "n=2"; else refuse "gpu_count_$n_gpu"; fi
  docker ps --filter name=vllm-xpu- --format '{{.ID}} {{.Names}} {{.Status}}' > "$OUT/preflight/fork_containers_running.txt" 2>&1
  [ -s "$OUT/preflight/fork_containers_running.txt" ] && refuse fork_container_running
  # D-27: no host engine is incumbent between legs. An engine that
  # answers the port is an unnamed incumbent; refuse before the device is
  # touched. The close stops the fork engine unless CHAIN=continue.
  id=$(served_id)
  [ -z "$id" ] || refuse "port_held_by_${id}"
  printf 'none\n' > "$OUT/preflight/incumbent.txt"
  pass NO_REFERENCE "port=free"
  if [ -n "$POSTURES" ]; then
    if [ -n "$SPEC_FILE" ] && [ "$POSTURES" = all ]; then
      # The declaration manifest keeps infeasible rows visible; expansion
      # executes only the generated feasible IDs.
      SELECTED=("${certificate_posture_names[@]}")
    else
      read -r -a SELECTED <<< "$POSTURES"
    fi
  else
    SELECTED=("${POSTURE_TABLE[@]}")
  fi
  [ "${#SELECTED[@]}" -gt 0 ] || refuse no_postures
  for name in "${SELECTED[@]}"; do
    posture_known "$name" || refuse "unknown_posture_$name"
    if [ -n "$SPEC_FILE" ] && ! posture_feasible "$name"; then
      refuse "infeasible_posture_$name"
    fi
  done
  # The faces (D-35): a comma-separated subset of FACES_ALL in any order, a
  # name twice once; a name outside them refuses the leg. SELECTED_FACES holds
  # the selection in the table's order, whatever the order given.
  local face given faces_given
  SELECTED_FACES=()
  IFS=, read -r -a faces_given <<< "${FACES:-}"
  for face in "${FACES_ALL[@]}"; do
    for given in "${faces_given[@]}"; do
      if [ "$face" = "$given" ] && ! has_face "$face"; then SELECTED_FACES+=("$face"); fi
    done
  done
  for given in "${faces_given[@]}"; do
    case " ${FACES_ALL[*]} " in
      *" $given "*) ;;
      *) refuse "unknown_face_${given:-empty}" ;;
    esac
  done
  [ "${#SELECTED_FACES[@]}" -gt 0 ] || refuse no_faces
  # The repro ladder's warm passes ride the battery's own cached blocks,
  # so the face refuses the leg without the battery face selected.
  if has_face repro && ! has_face battery; then refuse repro_needs_battery; fi
  # The seat arms' names validate with the faces: a typo'd arm refuses
  # the leg before any boot is paid (the seat face owes no battery; its
  # cold arms ride fresh salts and its warm arm its own a1 blocks).
  local seat_arm seat_arms_given
  IFS=, read -r -a seat_arms_given <<<"$SEAT_ARMS"
  for seat_arm in "${seat_arms_given[@]}"; do
    case "$seat_arm" in
      a1|a2|churn|a3|w1) ;;
      *) refuse "unknown_seat_arm_${seat_arm:-empty}" ;;
    esac
  done
  FACES="${SELECTED_FACES[*]}"
  echo "FACES $FACES"
  MODEL_OK=
  MODEL_SEEN=
  for name in "${SELECTED[@]}"; do
    posture_spec "$name"
    mdir=${P_MODEL##*/}
    case " $MODEL_SEEN " in *" $mdir "*) continue ;; esac
    MODEL_SEEN="$MODEL_SEEN $mdir"
    HM=$(host_model "$P_MODEL")
    if [ ! -f "$HM/config.json" ]; then
      red "MODEL_$mdir" config_absent
      continue
    fi
    weights=$(find "$HM" -maxdepth 1 -name '*.safetensors' 2>/dev/null | wc -l)
    {
      printf 'path=%s\nhost_path=%s\n' "$P_MODEL" "$HM"
      printf 'config_sha256=%s\n' "$(sha256sum "$HM/config.json" | cut -c1-64)"
      printf 'bytes=%s\n' "$(du -sb "$HM" | cut -f1)"
      printf 'safetensors_files=%s\n' "$weights"
      printf 'architecture=%s\n' "$(jq -r '.architectures[0] // "none"' "$HM/config.json" 2>/dev/null)"
      printf 'model_type=%s\n' "$(jq -r '.model_type // "none"' "$HM/config.json" 2>/dev/null)"
      printf 'quant_method=%s\n' "$(jq -r '.quantization_config.quant_method // "none"' "$HM/config.json" 2>/dev/null)"
      printf 'chat_template=%s\n' "$(chat_template_form "$HM")"
    } > "$OUT/preflight/model_$mdir.txt"
    if [ "$weights" -gt 0 ]; then pass "MODEL_$mdir"; MODEL_OK="$MODEL_OK $mdir"; else red "MODEL_$mdir" no_weights; fi
  done
  for name in "${SELECTED[@]}"; do
    posture_spec "$name"
    mdir=${P_MODEL##*/}
    case " $MODEL_OK " in *" $mdir "*) ;; *) SKIPPED="$SKIPPED $name" ;; esac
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
  local name=$1 cid=$2 dir=$3 line metrics_code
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
  # The speculative config prints as its repr: SpeculativeConfig(method='mtp',
  # model=..., num_spec_tokens=3), or None (vllm/config/vllm.py at the tag).
  C_METHOD=$(printf '%s' "$line" | grep -o -E "speculative_config=SpeculativeConfig\(method='[^']*'" | head -1 | cut -d"'" -f2)
  C_NSPEC=$(printf '%s' "$line" | grep -o -E 'num_spec_tokens=[0-9]+' | head -1 | cut -d= -f2)
  if [ -n "$C_METHOD" ]; then C_SPEC=$C_METHOD:$C_NSPEC; else C_SPEC=none; fi
  # The structured outputs config prints as its repr (vllm/config/vllm.py at
  # the tag): StructuredOutputsConfig(backend='auto',
  # disable_any_whitespace=False, ...); nothing when the engine prints none.
  C_SO=$(printf '%s' "$line" | grep -o -E "structured_outputs_config=StructuredOutputsConfig\(backend='[^']*'" | head -1 | cut -d"'" -f2)
  C_WS=$(printf '%s' "$line" | grep -o -E 'disable_any_whitespace=(True|False)' | head -1 | cut -d= -f2)
  printf 'version=%s\nenforce_eager=%s\ncudagraph_mode=%s\nuse_breakable_cudagraph=%s\nkv_cache_dtype=%s\nspeculative=%s\nstructured_outputs_backend=%s\ndisable_any_whitespace=%s\n' \
    "${C_VERSION:-na}" "${C_EAGER:-na}" "${C_CUDAGRAPH:-na}" "${C_BREAKABLE:-na}" "${C_KVDTYPE:-na}" "${C_SPEC:-na}" "${C_SO:-na}" "${C_WS:-na}" > "$dir/config_census.txt"
  if [ "${P_LMCACHE:-0}" = 1 ]; then
    if [ -z "${P_KV_CONFIG:-}" ]; then
      red "LMCACHE_CONFIG_$name" declaration_missing
    else
      printf '%s\n' "$P_KV_CONFIG" > "$dir/kv_transfer_config.json"
      pass "LMCACHE_CONFIG_$name"
    fi
    metrics_code=$(curl -s -m 30 -o "$dir/metrics.txt" -w '%{http_code}' \
      "$BASE_URL/metrics" 2> "$dir/metrics.err")
    printf '%s\n' "$metrics_code" > "$dir/metrics_http_code.txt"
    if [ "$metrics_code" = 200 ]; then
      pass "LMCACHE_METRICS_$name"
    else
      red "LMCACHE_METRICS_$name" "http=${metrics_code:-curl_failed}"
    fi
    if docker exec "$cid" python3 -c \
      'import importlib, sys; m=importlib.import_module(sys.argv[1]); c=getattr(m, sys.argv[2]); print(m.__name__ + "." + c.__name__)' \
      "${P_CONNECTOR_MODULE:-}" "${P_CONNECTOR_CLASS:-}" \
      > "$dir/connector_import.txt" 2> "$dir/connector_import.err"; then
      pass "LMCACHE_CONNECTOR_IMPORT_$name"
    else
      red "LMCACHE_CONNECTOR_IMPORT_$name" import_failed
    fi
  fi
  if [ -n "$C_EAGER" ] && [ "$C_EAGER" = "$P_EAGER" ] && [ "$C_KVDTYPE" = "$P_KV" ] && [ "$C_SPEC" = "$P_SPEC" ] \
    && [ "$C_SO" = "$P_SO" ] && [ "$C_WS" = "$P_WS" ]; then
    pass "POSTURE_FLAGS_$name"
  else
    red "POSTURE_FLAGS_$name" "enforce_eager=${C_EAGER:-na} expected=$P_EAGER kv_cache_dtype=${C_KVDTYPE:-na} expected=$P_KV speculative=${C_SPEC:-na} expected=$P_SPEC structured_outputs=${C_SO:-na} expected=$P_SO disable_any_whitespace=${C_WS:-na} expected=$P_WS"
  fi
  echo "ENGINE_CONFIG_$name version=${C_VERSION:-na} enforce_eager=${C_EAGER:-na} cudagraph_mode=${C_CUDAGRAPH:-na} use_breakable_cudagraph=${C_BREAKABLE:-na} kv_cache_dtype=${C_KVDTYPE:-na} speculative=${C_SPEC:-na}"
  echo "STRUCTURED_OUTPUTS_$name backend=${C_SO:-na} disable_any_whitespace=${C_WS:-na}"
}

# One boot of one posture's engine: the container line with the posture's
# arguments and environment, then the boot's own serve arguments, the
# quiesce, the boot with the identity gate. The engine's container id is
# left in CID. Returns 1 (and sets ABORT when the cards never freed) when
# the boot did not happen: the leg then has nothing to measure on this
# posture.
boot_engine() {  # boot_engine <name> <dir> <container> [<serve argument>...]
  local name=$1 dir=$2 container=$3 cid rc id running polls=0 max_polls boot_start
  local cmd=() flags=() e wrapper
  mkdir -p "$dir"
  flags=("${CONTAINER_FLAGS[@]}")
  if [ "${P_LMCACHE:-0}" = 1 ]; then
    [ "${#P_LMCACHE_SERVER[@]}" -ge 2 ] \
      || { red "BOOT_$name" lmcache_server_argv_missing; return 1; }
    [ "$CHAIN" != continue ] \
      || { red "BOOT_$name" lmcache_chain_continue_unsupported; return 1; }
    wrapper=$dir/lmcache_server_wrapper.sh
    {
      printf '%s\n' '#!/bin/bash' 'set -u'
      printf 'P_LMCACHE_SERVER=('
      printf '%q ' "${P_LMCACHE_SERVER[@]}"
      printf ')\n'
      # shellcheck disable=SC2016
      printf '%s\n' \
        'server_pid=' \
        'cleanup() {' \
        '  trap - EXIT INT TERM' \
        '  if [ -n "$server_pid" ]; then' \
        '    kill "$server_pid" 2>/dev/null || true' \
        '    wait "$server_pid" 2>/dev/null || true' \
        '  fi' \
        '}' \
        'trap cleanup EXIT' \
        "trap 'exit 130' INT" \
        "trap 'exit 143' TERM" \
        '"${P_LMCACHE_SERVER[@]}" &' \
        'server_pid=$!' \
        'vllm serve "$@"' \
        'rc=$?' \
        'exit "$rc"'
    } > "$wrapper"
    flags+=(--volume "$wrapper:/lmcache-server-wrapper.sh:ro")
  fi
  cmd=(docker run --detach --name "$container" "${flags[@]}")
  for e in "${P_ENV[@]}"; do cmd+=(--env "$e"); done
  cmd+=(--publish "${PORT}:8000")
  if [ "${P_LMCACHE:-0}" = 1 ]; then
    cmd+=(--entrypoint bash "$IMAGE" /lmcache-server-wrapper.sh \
      "$P_MODEL" "${P_ARGS[@]}" "${@:4}")
  else
    cmd+=("$IMAGE" "$P_MODEL" "${P_ARGS[@]}" "${@:4}")
  fi
  printf '%q ' "${cmd[@]}" > "$dir/docker_run.txt"
  printf '\n' >> "$dir/docker_run.txt"
  LAST_CONTAINER=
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
  CID=$cid
  return 0
}

# The stop of one boot's engine after its work: the device memory it held
# is read first; the kept engine of a continue chain stays up.
stop_engine() {  # stop_engine <name> <cid> <dir> <keep>
  local name=$1 cid=$2 dir=$3 keep=$4
  local container="vllm-xpu-$name"
  xpu-smi --query-gpu=index,memory.used,memory.total --format=csv > "$dir/device_memory_after_work.csv" 2>&1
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

# One posture, three fresh boots. Boot a carries the functional lanes -- the
# output battery whose responses are the reference bytes, the non-text lane,
# the config census read after the requests -- and is stopped; boot c, on
# the posture's arguments and the structured-outputs configuration, carries
# the guided-output lane; boot b carries the rate lanes on an engine no
# earlier request has warmed. The last posture's boot b stays up on a
# continue chain. The faces selected decide which boots are made (D-35; the
# header's FACES): a boot a face does not ask for is not made.
run_posture() {  # run_posture <name>
  local name=$1 dir=$OUT/$1 keep=0
  local a=$1-a b=$1-b c=$1-c adir bdir cdir
  mkdir -p "$dir"
  posture_spec "$name"
  adir=$dir/a bdir=$dir/b cdir=$dir/c
  if [ "$CHAIN" = continue ] && [ "$name" = "${SELECTED[-1]}" ]; then keep=1; fi
  {
    printf 'image=%s\nmodel=%s\nendpoint=%s\n' "$IMAGE" "$P_MODEL" "$P_KIND"
    printf 'enforce_eager_expected=%s\nkv_cache_dtype_expected=%s\nspeculative_expected=%s\n' "$P_EAGER" "$P_KV" "$P_SPEC"
    printf 'structured_outputs_backend_expected=%s\ndisable_any_whitespace_expected=%s\n' "$P_SO" "$P_WS"
    if [ "${P_LMCACHE:-0}" = 1 ]; then
      printf 'lmcache=1\nlmcache_server_argv:\n'
      printf '%s\n' "${P_LMCACHE_SERVER[@]}"
    fi
    printf 'args:\n'
    printf '%s\n' "${P_ARGS[@]}"
    printf 'env:\n'
    for e in "${P_ENV[@]}"; do printf '%s\n' "$e"; done
  } > "$dir/posture.txt"
  # The faces the selection made (D-35): boot a when any of its four faces is
  # selected, boot c for guided, boot b for bench. The battery's in-boot
  # repeat rides the battery and reddens its gate on a difference; the
  # non-text repeat rides the lane as a record, never a gate; the repro
  # ladder rides behind the battery, its divergence counts data.
  if posture_has_face "$name" battery || posture_has_face "$name" nontext || posture_has_face "$name" census || posture_has_face "$name" repro || posture_has_face "$name" seat; then
    boot_engine "$a" "$adir" "vllm-xpu-$a" || return 1
  fi
  if posture_has_face "$name" battery; then
    stamp "$a battery start"
    run_battery "$adir/battery" "$P_MODEL" "$P_KIND" "$P_SAMPLE"
    run_battery_repeat "$adir/battery_repeat" "$adir/battery" "$P_MODEL" "$P_KIND" "$P_SAMPLE"
    echo "BATTERY_REPEAT_$a greedy_same=$BATTERY_REPEAT_SAME/$BATTERY_REPEAT_N differs=$BATTERY_REPEAT_FIRST"
    if [ "$BATTERY_N" -gt 0 ] && [ "$BATTERY_N_OK" -eq "$BATTERY_N" ] && [ "$BATTERY_REPEAT_SAME" = "$BATTERY_REPEAT_N" ]; then
      pass "OUTPUT_BATTERY_$a" "n_ok=$BATTERY_N_OK"
    elif [ "$BATTERY_N" -gt 0 ] && [ "$BATTERY_N_OK" -eq "$BATTERY_N" ]; then
      red "OUTPUT_BATTERY_$a" "n_ok=$BATTERY_N_OK repeat=$BATTERY_REPEAT_SAME of $BATTERY_REPEAT_N differs=$BATTERY_REPEAT_FIRST"
    else
      red "OUTPUT_BATTERY_$a" "n_ok=$BATTERY_N_OK of $BATTERY_N first=$BATTERY_FIRST"
    fi
    stamp "$a battery done"
  fi
  if posture_has_face "$name" repro; then
    stamp "$a repro start"
    run_repro_ladder "$adir" "$P_MODEL" "$P_KIND" "$P_SAMPLE"
    if [ "$REPRO_N" -gt 0 ] && [ "$REPRO_N_OK" -eq "$REPRO_N" ]; then
      pass "REPRO_LADDER_$a" "n_ok=$REPRO_N_OK"
    else
      red "REPRO_LADDER_$a" "n_ok=$REPRO_N_OK of $REPRO_N first=$REPRO_FIRST"
    fi
    stamp "$a repro done"
  fi
  if posture_has_face "$name" seat; then
    stamp "$a seat start"
    run_seat_arms "$adir" "$P_MODEL" "$P_KIND" "$P_SAMPLE"
    if [ "${SEAT_SKIP:-0}" = 1 ]; then
      echo "SEAT_ARMS_$a skip kind=$P_KIND (no thinking face)"
    elif [ "$SEAT_N" -gt 0 ] && [ "$SEAT_N_OK" -eq "$SEAT_N" ]; then
      pass "SEAT_ARMS_$a" "n_ok=$SEAT_N_OK"
    else
      red "SEAT_ARMS_$a" "n_ok=$SEAT_N_OK of $SEAT_N first=$SEAT_FIRST"
    fi
    stamp "$a seat done"
  fi
  if posture_has_face "$name" nontext; then
    run_nontext "$adir/nontext" "$P_MODEL" "$P_DESCRIBE" "$P_TEMPLATE"
    if [ "$NONTEXT_N_OK" -eq 2 ] && [ -z "$NONTEXT_VERDICT" ]; then
      pass "NONTEXT_$a" "n_ok=2 $NONTEXT_SHAPE"
    else
      red "NONTEXT_$a" "n_ok=$NONTEXT_N_OK of 2${NONTEXT_WHY:+ $NONTEXT_WHY} $NONTEXT_SHAPE${NONTEXT_VERDICT:+ $NONTEXT_VERDICT}"
    fi
    run_nontext "$adir/nontext_repeat" "$P_MODEL" 0 0 "$REPEAT_SALT"
    echo "NONTEXT_REPEAT_$a image_same=$(answer_same "$adir/nontext/SHA256CONTENT" "$adir/nontext_repeat/SHA256CONTENT" image_url_response.json) video_same=$(answer_same "$adir/nontext/SHA256CONTENT" "$adir/nontext_repeat/SHA256CONTENT" video_url_response.json)"
    stamp "$a non-text done"
  fi
  if posture_has_face "$name" census; then
    census_posture "$a" "$CID" "$adir"
  fi
  if posture_has_face "$name" battery || posture_has_face "$name" nontext || posture_has_face "$name" census || posture_has_face "$name" repro || posture_has_face "$name" seat; then
    stop_engine "$a" "$CID" "$adir" 0
  fi
  if posture_has_face "$name" guided; then
    guided_boot "$name" "$cdir" || return 1
  fi
  if posture_has_face "$name" bench; then
    boot_engine "$b" "$bdir" "vllm-xpu-$b" || return 1
    stamp "$b bench start"
    run_bench "$bdir/bench" "$P_MODEL" "$name" "$P_TRC"
    if [ "$BENCH_N" -gt 0 ] && [ "$BENCH_N_OK" -eq "$BENCH_N" ]; then
      pass "RATES_$b" "n_ok=$BENCH_N_OK"
    else
      red "RATES_$b" "n_ok=$BENCH_N_OK of $BENCH_N first=$BENCH_FIRST"
    fi
    cat "$bdir/bench/means.txt"
    stamp "$b bench done"
    docker logs "$CID" > "$bdir/serve.log" 2>&1
    stop_engine "$b" "$CID" "$bdir" "$keep"
  fi
  return 0
}

# The close of the leg: the fork containers go first, then the kernel
# log's window, then the chain decision. A successful stop leaves the device free;
# a failed quiesce reports not_free; a continue leaves the last engine up. Runs once;
# the exit trap calls it when the leg died.
close_host() {
  local name after end start reboot window rings_reason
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
  # The two whole kernel rings stay in the leg directory only when the leg is
  # not clean -- a window, a red check so far, an abort, an unreadable ring:
  # a clean leg banks the window alone (the rings' hex-named interfaces are
  # not bankable under the hook set). KERNEL_RINGS names the decision.
  rings_reason=clean
  if [ "$KERNEL_BEFORE" = na ] || ! is_uint "${after:-}"; then
    rings_reason=unreadable
  elif [ "${window:-1}" -ne 0 ]; then
    rings_reason=window
  elif [ "$ABORT" = 1 ]; then
    rings_reason=abort
  elif [ "$FAIL" -gt 0 ]; then
    rings_reason=fail
  fi
  if [ "$rings_reason" = clean ]; then
    rm -f "$OUT/preflight/dmesg_before.txt" "$OUT/close/dmesg_after.txt"
    echo "KERNEL_RINGS dropped reason=clean"
  else
    echo "KERNEL_RINGS kept reason=$rings_reason"
  fi
  if [ "$CHAIN" = continue ]; then
    pass CHAIN_CONTINUE "container=${LAST_CONTAINER:-none}"
    stamp "chain continue"
    return 0
  fi
  if quiesce close "$NEXT_SETTLE"; then
    pass QUIESCE_CLOSE
    pass CHAIN_STOPPED "device=free"
  else
    red QUIESCE_CLOSE timeout
    red CHAIN_STOPPED "device=not_free"
  fi
  stamp "chain stop"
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
    if [ "$FAIL" -gt 0 ]; then rc=1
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
  for name in "${SELECTED[@]}"; do
    if is_skipped "$name"; then
      if posture_has_face "$name" battery || posture_has_face "$name" nontext || posture_has_face "$name" census || posture_has_face "$name" repro || posture_has_face "$name" seat; then
        red "OUTPUT_BATTERY_${name}-a" skipped_model_absent
      fi
      if posture_has_face "$name" guided; then
        red "GUIDED_${name}-c" skipped_model_absent
      fi
      if posture_has_face "$name" bench; then
        red "RATES_${name}-b" skipped_model_absent
      fi
      continue
    fi
    run_posture "$name"
    if [ "$ABORT" = 1 ]; then break; fi
  done
  close_host
}

main
