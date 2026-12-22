#!/bin/bash
# Serving-level trace (P2.2): the tag's own profiler on the stock image, in
# the fork's target posture (the FP8 checkpoint, an FP8 KV cache, MTP with
# three draft tokens, graphs on), on a fresh boot, to read where a step's
# time goes around the graph -- the device work of each step, the host span
# that issues it, and the gap between two steps that the engine core spends
# on scheduling and output processing. A second boot, the same posture
# without the draft head, gives the one-token step for comparison.
#
# The profiler is the tag's own (vllm/config/profiler.py,
# vllm/profiler/wrapper.py, vllm/v1/worker/gpu_worker.py): the
# --profiler-config with the torch profiler and the trace directory mounted
# into the leg; the frontend profiler off and the python stacks off by
# default, the low-overhead form the measurement reads (the request's
# profiler_kwargs turns the stacks on for one decode session, the
# attribution aid). The sessions ride the two routes the tag attaches when
# the profiler is set (vllm/entrypoints/serve/profile/api_router.py): a
# start names the trace's prefix and the step budget, the workers stop by
# themselves one step past the budget and write one trace each (the
# tensorboard handler's Chrome JSON, gzipped), and the stop releases the
# API server's session before the next start. The workers count a step
# only when the scheduler has work (vllm/v1/engine/core.py: an idle engine
# returns before execute_model), so a prefill session starts its profiler
# before its request.
#
# Sessions on each boot, in order, each profiled session after its own
# unprofiled reference on the same engine (the probe tax is the
# difference): dec1, one chat request of DECODE_TOKENS tokens with the
# profiler started DECODE_SETTLE seconds in (steady decode); dec8,
# DECODE_BATCH such requests at once; dec1s, dec1 again with the python
# stacks on; then per prompt length a prefill session, one completion
# request whose prompt is built to the exact token count by the
# checkpoint's own tokenizer in the image (the completions endpoint adds
# no template), the profiler started first with PREFILL_STEPS as its
# budget and one token out. The unprofiled reference of a prefill session
# takes the other prompt of the same length, so the profiled run never
# meets the first's prefix cache. Every worker trace is summarized inside
# the image under test by the committed xpu_trace_summary.py (the trace's
# format is the image's torch's): a census of the event categories and
# names, and the per-step table -- the annotated execute span, the device
# time inside its window, the gap to the next step.
#
# The kernel log is read for its window and its stamps only: the ring
# names docker's interfaces by random hex, the typos hook reads the letter
# runs between the digits as misspellings, and the law allows the hook set
# one entry. The ring's line count and sha256 are recorded; the buffer is
# deleted.
#
# Usage (on the hardware host, detached; the log goes BESIDE the leg
# directory, never inside it):
#   VLLM_TEST_XPU_IMAGE=vllm-xpu:v0.36.0rc1-<sha8> \
#   VLLM_TEST_XPU_OUT=/root/vllm-xpu-legs/p2-serving-trace \
#   VLLM_TEST_XPU_REFERENCE_CONTAINER=<container> \
#   VLLM_TEST_XPU_REFERENCE_MODEL=<served model id> \
#   VLLM_TEST_XPU_RESTORE='<the host's clean restore command>' \
#   setsid nohup bash tools/vllm-xpu/run_serving_trace.sh \
#       > /root/vllm-xpu-legs/p2-serving-trace.log 2>&1 < /dev/null &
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
#                        table; default: the whole table, in table order.
#   PORT                 default 8000: the host port the fork engine
#                        publishes; the reference engine uses the same.
#   MODEL_ROOT           default /models: the host directory of the
#                        checkpoints, mounted read-only at /models in the
#                        containers; every posture serves /models/<name>.
#   CHAIN                default restore: restore or continue. The last
#                        boot of a continue chain stays up.
#   BOOT_TIMEOUT         default 1800: seconds to wait for the identity of
#                        one boot.
#   POLL_INTERVAL        default 5: seconds between identity, quiesce and
#                        trace polls; at least 1.
#   QUIESCE_TIMEOUT      default 120: seconds to wait for both cards to
#                        free their memory before a boot.
#   MEM_FREE_MIB         default 2000: a card is free below this, in MiB.
#   SETTLE               default 60: seconds to settle after a clean stop.
#   SETTLE_KILL          default 240: seconds to settle after a forced
#                        stop or a boot that exited by itself.
#   GEN_TIMEOUT          default 300: seconds allowed to one request.
#   DECODE_TOKENS        default 600: max_tokens of every decode request;
#                        more than the step budget, so the request outlives
#                        the profiled window.
#   DECODE_BATCH         default 8: the concurrent requests of the second
#                        decode session; at least 1.
#   DECODE_SETTLE        default 2: seconds between the decode requests'
#                        start and the profiler's.
#   PROFILE_STEPS        default 40: the step budget of a decode session;
#                        at least 1.
#   PREFILL_STEPS        default 6: the step budget of a prefill session;
#                        at least 1.
#   TRACE_TIMEOUT        default 600: seconds to wait for a session's
#                        worker traces; a hang past it is the session's
#                        red, never a wait; an engine whose container
#                        is gone writes no trace, and ends it at once.
#   PROMPT_LENS          default "8192 32768": the prompt lengths of the
#                        prefill sessions, in tokens.
#   PROFILER_ACTIVITIES  default CPU: the worker activities of the torch
#                        profiler, the tag's documented field
#                        (docs/contributing/profiling.md,
#                        vllm/config/profiler.py): CPU records the host
#                        timeline alone. The tag's XPU default (CPU XPU)
#                        starts the PTI Level-Zero collector, whose graph
#                        instrumentation never completes a replay on this
#                        image (the P2.2 leg-1 record), so it is never the
#                        default here.
#
# Output: verdict lines only, one per check (<CHECK>_OK or <CHECK>: FAIL),
# the informational lines of the configuration census, and a final
# RUNNER_SUMMARY line; timings, identifiers, and logs go to the leg
# directory so that two runs over the same stubs print the same bytes. The
# leg directory holds the preflight census (the toolchain, the image, the
# checkpoints, the prompts), one directory per posture with the posture as
# served, the boot (the container line, the identity, the serve log, the
# boot seconds, the config census, the profiler census), the traces of its
# sessions with their summaries, the session records (every request, its
# response and its seconds), the quiesce log, and the close.
#
# Exit: 0 every check green; 1 a check red; 2 the reference engine was
# not restored at close; 3 refused before the device was touched.

set -uo pipefail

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
DECODE_TOKENS=${VLLM_TEST_XPU_DECODE_TOKENS:-600}
DECODE_BATCH=${VLLM_TEST_XPU_DECODE_BATCH:-8}
DECODE_SETTLE=${VLLM_TEST_XPU_DECODE_SETTLE:-2}
PROFILE_STEPS=${VLLM_TEST_XPU_PROFILE_STEPS:-40}
PREFILL_STEPS=${VLLM_TEST_XPU_PREFILL_STEPS:-6}
TRACE_TIMEOUT=${VLLM_TEST_XPU_TRACE_TIMEOUT:-600}
PROMPT_LENS=${VLLM_TEST_XPU_PROMPT_LENS:-8192 32768}
# The profiler's worker activities, the words one space apart (the preflight
# refuses a name the platform does not take).
read -r -a ACTIVITY_WORDS <<<"${VLLM_TEST_XPU_PROFILER_ACTIVITIES:-CPU}"
PROFILER_ACTIVITIES="${ACTIVITY_WORDS[*]}"
TOOLS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SUMMARY=$TOOLS_DIR/xpu_trace_summary.py
PROFILER_MOUNT=/traces
# The profiler configuration as the engine takes it (the dataclass's JSON
# form, the battery's --speculative-config form): the torch profiler, the
# trace directory as the container sees it, the frontend off, the stacks
# off, and the worker activities as named. Built from the mount and the
# knob so none of them can drift.
PROFILER_JSON=$(jq -nc --arg d "$PROFILER_MOUNT" --arg a "$PROFILER_ACTIVITIES" '{profiler: "torch", torch_profiler_dir: $d, ignore_frontend: true, torch_profiler_with_stack: false, torch_profiler_activities: ($a | split(" "))}')
PROFILER_ARGS=(--profiler-config "$PROFILER_JSON")
STACK_KWARG='{"with_stack":true}'

BASE_URL=http://127.0.0.1:${PORT}

# The postures: the fork's target posture as the battery serves it, and
# the same without the draft head, the one-token step (docs/xpu/plan/
# phases.md, P2).
POSTURE_TABLE=(
  qwen3.8-27b-fp8_tp2_target
  qwen3.8-27b-fp8_tp2_target_nospec
)
OPTIONAL_POSTURES=()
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
RESTORE_FAILED=0
ABORT=0
KERNEL_BEFORE=na
KERNEL_STAMP=na
NEXT_SETTLE=$SETTLE
SKIPPED=
LAST_CONTAINER=
SELECTED=()
CID=
CDIR=
PROMPTS_DIR=
PROMPT_MODEL=
SESSION_STEMS=()
TRACE_WHY=
pass() { echo "${1}_OK${2:+ $2}"; OK=$((OK + 1)); }
red() { echo "${1}: FAIL${2:+ $2}"; FAIL=$((FAIL + 1)); }

stamp() { printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*" >> "$OUT/timeline.txt"; }

refuse() { red PREFLIGHT "$1"; exit 3; }

is_uint() {
  case "$1" in '' | *[!0-9]*) return 1 ;; *) return 0 ;; esac
}

# The kernel ring's record: its line count and its sha256. The buffer
# itself is never kept in the leg directory.
ring_digest() {  # ring_digest <buffer file> <record file>
  {
    printf 'lines=%s\n' "$(grep -c '' "$1" || true)"
    printf 'sha256=%s\n' "$(sha256sum "$1" | cut -c1-64)"
  } > "$2"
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

posture_known() {
  local name
  for name in "${POSTURE_TABLE[@]}" "${OPTIONAL_POSTURES[@]}"; do
    [ "$name" = "$1" ] && return 0
  done
  return 1
}

# The posture as served (the battery's fields): P_MODEL, P_KIND, P_EAGER
# (the enforce_eager the engine must report), P_KV (the kv_cache_dtype it
# must report), P_SPEC (the speculative method and draft count it must
# report, or none), P_SO and P_WS (the structured-outputs backend and the
# disable_any_whitespace the engine must report: the stock defaults), P_ARGS,
# P_ENV. The target posture's arguments are the battery's, byte for byte;
# the second posture drops the draft head alone.
posture_spec() {
  P_MODEL='' P_KIND='' P_EAGER='' P_KV='' P_SPEC='' P_SO=auto P_WS=False
  P_ARGS=()
  P_ENV=()
  case "$1" in
    qwen3.8-27b-fp8_tp2_target)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=False P_KV=fp8 P_SPEC=mtp:3
      P_ARGS=(--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype fp8 --speculative-config '{"method":"mtp","num_speculative_tokens":3}')
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
      ;;
    qwen3.8-27b-fp8_tp2_target_nospec)
      P_MODEL=$MODEL_MOUNT/qwen3.8-27b-fp8 P_KIND=chat P_EAGER=False P_KV=fp8 P_SPEC=none
      P_ARGS=(--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype fp8)
      P_ENV=(VLLM_USE_RUST_FRONTEND=1)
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

# The prompt builder, run in the image with the checkpoint's own tokenizer:
# a text of exactly --len tokens from single-token words drawn by the seed
# (every piece encoded on its own must be one token, and the whole text must
# encode back to the same count; anything else is the failure the preflight
# refuses on). The text is written without a trailing newline.
PROMPT_PROGRAM='import argparse, random, sys
from transformers import AutoTokenizer
p = argparse.ArgumentParser()
p.add_argument("--model", required=True)
p.add_argument("--len", type=int, required=True)
p.add_argument("--seed", type=int, required=True)
a = p.parse_args()
t = AutoTokenizer.from_pretrained(a.model)
rng = random.Random(a.seed)
words = ("the quick brown fox jumps over a lazy dog while rain falls on quiet hills "
         "and rivers run through green valleys under bright morning skies").split()
pieces = [w for w in words if len(t(" " + w, add_special_tokens=False)["input_ids"]) == 1]
ids = []
while len(ids) < a.len:
    ids.extend(t(" " + rng.choice(pieces), add_special_tokens=False)["input_ids"])
ids = ids[: a.len]
text = t.decode(ids)
n = len(t(text, add_special_tokens=False)["input_ids"])
if n != a.len:
    sys.exit("round trip %d != %d" % (n, a.len))
sys.stdout.write(text)
'

# One request of a session on the OpenAI-compatible endpoint: the body is
# written beside the response first and sent from the file (a 32K-token
# prompt is past any command line's limit), the HTTP code and the wall
# seconds beside them. Meant for the background: the session waits and
# reads the files back.
session_request() {  # session_request <stem> <endpoint> <body>
  local stem=$1 endpoint=$2 body=$3 t0 t1
  printf '%s\n' "$body" > "$SDIR/$stem.request.json"
  t0=$(date +%s.%N)
  curl -s -m "$GEN_TIMEOUT" -o "$SDIR/$stem.response.json" -w '%{http_code}' \
    -H 'Content-Type: application/json' -d "@$SDIR/$stem.request.json" "$BASE_URL/v1/$endpoint" 2>/dev/null > "$SDIR/$stem.http_code.txt"
  t1=$(date +%s.%N)
  awk -v a="$t0" -v b="$t1" 'BEGIN { printf "%.3f\n", b - a }' > "$SDIR/$stem.seconds"
}

# The decode requests of a session in the background: n chat completions of
# one short prompt, greedy, ignore_eos, DECODE_TOKENS out; their stems stay
# in SESSION_STEMS.
launch_decode() {  # launch_decode <n>
  local n=$1 i body
  SESSION_STEMS=()
  body=$(jq -nc --arg m "$P_MODEL" --argjson n "$DECODE_TOKENS" '{model: $m, messages: [{role: "user", content: "Count from one to fifty, one number per line."}], max_tokens: $n, temperature: 0, ignore_eos: true}')
  for ((i = 1; i <= n; i++)); do
    session_request "r$i" chat/completions "$body" &
    SESSION_STEMS+=("r$i")
  done
}

# One prefill request in the background: a completion whose prompt is the
# prompt file's text, greedy, one token out; the stem r1.
launch_prefill() {  # launch_prefill <prompt file>
  local body
  SESSION_STEMS=(r1)
  body=$(jq -nc --arg m "$P_MODEL" --rawfile p "$1" '{model: $m, prompt: $p, max_tokens: 1, temperature: 0, ignore_eos: true}')
  session_request r1 completions "$body" &
}

# Read a session's requests back: the record in requests.txt, and the
# summary line -- the HTTP codes, the usage fields, the seconds; returns 1
# when a request did not answer 200 with tokens out.
session_requests() {  # session_requests <stem>...
  local stems=("$@") stem code in out n_ok=0 ins=() outs=()
  : > "$SDIR/requests.txt"
  for stem in "${stems[@]}"; do
    code=$(cat "$SDIR/$stem.http_code.txt" 2>/dev/null)
    in=$(jq -r '.usage.prompt_tokens // 0' "$SDIR/$stem.response.json" 2>/dev/null)
    out=$(jq -r '.usage.completion_tokens // 0' "$SDIR/$stem.response.json" 2>/dev/null)
    printf '%s code=%s prompt_tokens=%s completion_tokens=%s seconds=%s\n' "$stem" "${code:-none}" "$in" "$out" "$(cat "$SDIR/$stem.seconds" 2>/dev/null)" >> "$SDIR/requests.txt"
    if [ "$code" = 200 ] && is_uint "$out" && [ "$out" -gt 0 ]; then
      n_ok=$((n_ok + 1))
      ins+=("$in")
      outs+=("$out")
    fi
  done
  printf 'n_ok=%d n=%d in=%s out=%s' "$n_ok" "${#stems[@]}" "$(IFS=,; echo "${ins[*]}")" "$(IFS=,; echo "${outs[*]}")"
  [ "$n_ok" -eq "${#stems[@]}" ]
}

# A prefill session's prompt count: the request's prompt_tokens against the
# length its prompt file names.
prompt_tokens_check() {  # prompt_tokens_check <session> <prompt file>
  local session=$1 len=${2##*/prompt_} got
  len=${len%%_*}
  got=$(jq -r '.usage.prompt_tokens // 0' "$SDIR/r1.response.json" 2>/dev/null)
  if [ "$got" = "$len" ]; then
    pass "PROMPT_TOKENS_$session" "got=$got"
  else
    red "PROMPT_TOKENS_$session" "got=${got:-none} expected=$len"
  fi
}

# One session's requests without the profiler, the reference the profiled
# run is read against.
reference_session() {  # reference_session <session> <nreq> [<prompt file>]
  local session=$1 nreq=$2 prompt_file=${3:-} SDIR summary
  SDIR=$CDIR/sessions/$session
  mkdir -p "$SDIR"
  stamp "$session reference start"
  if [ "$nreq" -gt 0 ]; then launch_decode "$nreq"; else launch_prefill "$prompt_file"; fi
  wait
  if summary=$(session_requests "${SESSION_STEMS[@]}"); then
    pass "REQUESTS_$session" "$summary"
  else
    red "REQUESTS_$session" "$summary"
  fi
  if [ "$nreq" -eq 0 ]; then prompt_tokens_check "$session" "$prompt_file"; fi
  stamp "$session reference done"
}

# The profiler's two routes: a start with the body (the trace's prefix and
# the step budget, the request's profiler_kwargs when it has them), a stop
# with none. The start's body is written beside the response first, the
# session's record of what it asked for. Prints the HTTP code.
profile_post() {  # profile_post <route> [<body>]
  local route=$1 body=${2:-} code
  if [ -n "$body" ]; then
    printf '%s\n' "$body" > "$SDIR/$route.request.json"
    code=$(curl -s -m "$GEN_TIMEOUT" -o "$SDIR/$route.txt" -w '%{http_code}' -H 'Content-Type: application/json' -d "@$SDIR/$route.request.json" "$BASE_URL/$route" 2>/dev/null)
  else
    code=$(curl -s -m "$GEN_TIMEOUT" -o "$SDIR/$route.txt" -w '%{http_code}' -X POST "$BASE_URL/$route" 2>/dev/null)
  fi
  printf '%s\n' "$code" > "$SDIR/${route}_http_code.txt"
  echo "$code"
}

# The worker traces of one session: the trace files of the boot's trace
# directory newer than the session's mark.
new_traces() {  # new_traces <trace dir> <mark>
  find "$1" -type f -newer "$2" -name '*.pt.trace.json*' 2>/dev/null | sort
}

# Every file the session wrote to the trace directory, the traces and the
# profiler tables, as "<size> <sha256> <name>" lines.
trace_record() {  # trace_record <trace dir> <mark>
  local f
  find "$1" -type f -newer "$2" 2>/dev/null | sort | while IFS= read -r f; do
    printf '%s %s %s\n' "$(stat -c %s "$f")" "$(sha256sum "$f" | cut -c1-64)" "${f##*/}"
  done
}

# Wait for a session's worker traces: the number wanted, then the sizes
# held across two polls (the handler streams the gzip into its final
# name). An engine whose container is gone writes no trace, so while the
# traces are fewer than wanted its exit ends the wait at once. Prints
# "ok files=2", "timeout files=<n>" or "engine-exited files=<n>".
wait_traces() {  # wait_traces <trace dir> <mark> <want> [<container>]
  local dir=$1 mark=$2 want=$3 cid=${4:-} waited=0 listing='' prev='' n
  while :; do
    listing=$(new_traces "$dir" "$mark" | while IFS= read -r f; do printf '%s %s\n' "$(stat -c %s "$f")" "${f##*/}"; done)
    if [ -n "$listing" ]; then n=$(printf '%s\n' "$listing" | grep -c ''); else n=0; fi
    if [ "$n" -ge "$want" ] && [ "$listing" = "$prev" ]; then echo "ok files=$n"; return 0; fi
    if [ "$waited" -ge "$TRACE_TIMEOUT" ]; then echo "timeout files=$n"; return 1; fi
    if [ "$n" -lt "$want" ] && [ -n "$cid" ] && [ "$(docker inspect -f '{{.State.Running}}' "$cid" 2>/dev/null)" != true ]; then
      echo "engine-exited files=$n"
      return 1
    fi
    prev=$listing
    sleep "$POLL_INTERVAL"
    waited=$((waited + POLL_INTERVAL))
  done
}

# The summary of one worker trace, read by the committed summarizer inside
# the image under test (the trace's format is the image's torch's); the
# record goes beside the trace's listing in the session's directory.
summarize_trace() {  # summarize_trace <trace file> <out dir>: prints ok or rc=<n>
  local trace=$1 out=$2 base rc
  base=${trace##*/}
  docker run --rm --volume "$TOOLS_DIR:/tools:ro" --volume "$CDIR/traces:/traces:ro" --volume "$out:/out" \
    --entrypoint python3 "$IMAGE" /tools/xpu_trace_summary.py "/traces/$base" --out "/out/$base.summary.json" --md "/out/$base.summary.md" \
    > "$out/$base.summary.stdout" 2>&1
  rc=$?
  if [ "$rc" -eq 0 ] && [ -s "$out/$base.summary.json" ] && [ -s "$out/$base.summary.md" ]; then echo ok; else echo "rc=$rc"; fi
}

# One profiled session. The decode form starts its requests, waits the
# settle, then starts the profiler: the workers stop at the step budget and
# write their traces. The prefill form starts the profiler first, then its
# one request, and stops the profiler when the request is done (the request
# ends before the budget). In both the stop follows the traces -- it
# releases the API server's session; the workers ignore it when they already
# stopped -- then the requests are waited for, every trace is summarized,
# and the step count and the stack census are read from the summaries.
profile_session() {  # profile_session <session> <nreq> <max_iterations> [<profiler kwargs json>] [<prompt file>]
  local session=$1 nreq=$2 steps=$3 kwargs=${4:-} prompt_file=${5:-} mode=decode
  local SDIR tdir mark body code listing f base rc k=0 n=0 bad='' steps_list=() pf_list=() summary
  if [ "$nreq" -eq 0 ]; then mode=prefill; fi
  SDIR=$CDIR/sessions/$session
  tdir=$CDIR/traces
  mkdir -p "$SDIR"
  mark=$SDIR/started.txt
  : > "$mark"
  stamp "$session start"
  if [ "$mode" = decode ]; then
    launch_decode "$nreq"
    sleep "$DECODE_SETTLE"
  fi
  if [ -n "$kwargs" ]; then
    body=$(jq -nc --arg p "$session" --argjson n "$steps" --argjson k "$kwargs" '{profile_prefix: $p, max_iterations: $n, profiler_kwargs: $k}')
  else
    body=$(jq -nc --arg p "$session" --argjson n "$steps" '{profile_prefix: $p, max_iterations: $n}')
  fi
  code=$(profile_post start_profile "$body")
  if [ "$code" = 200 ]; then pass "START_PROFILE_$session"; else red "START_PROFILE_$session" "code=${code:-none}"; fi
  if [ "$mode" = prefill ]; then
    launch_prefill "$prompt_file"
    wait
  fi
  if [ "$mode" = decode ]; then
    if TRACE_WHY=$(wait_traces "$tdir" "$mark" 2 "$CID"); then pass "TRACES_$session" "$TRACE_WHY"; else red "TRACES_$session" "$TRACE_WHY"; fi
  fi
  code=$(profile_post stop_profile)
  if [ "$code" = 200 ]; then pass "STOP_PROFILE_$session"; else red "STOP_PROFILE_$session" "code=${code:-none}"; fi
  if [ "$mode" = prefill ]; then
    if TRACE_WHY=$(wait_traces "$tdir" "$mark" 2 "$CID"); then pass "TRACES_$session" "$TRACE_WHY"; else red "TRACES_$session" "$TRACE_WHY"; fi
  fi
  wait
  trace_record "$tdir" "$mark" > "$SDIR/traces.txt"
  if summary=$(session_requests "${SESSION_STEMS[@]}"); then
    pass "REQUESTS_$session" "$summary"
  else
    red "REQUESTS_$session" "$summary"
  fi
  if [ "$mode" = prefill ]; then prompt_tokens_check "$session" "$prompt_file"; fi
  listing=$(new_traces "$tdir" "$mark")
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    n=$((n + 1))
    base=${f##*/}
    rc=$(summarize_trace "$f" "$SDIR")
    if [ "$rc" = ok ]; then
      k=$((k + 1))
      steps_list+=("$(jq -r '.steps' "$SDIR/$base.summary.json" 2>/dev/null)")
      pf_list+=("$(jq -r '.census.python_function // 0' "$SDIR/$base.summary.json" 2>/dev/null)")
    else
      bad="${bad:+$bad }$base:$rc"
    fi
  done <<<"$listing"
  if [ "$n" -gt 0 ] && [ "$k" -eq "$n" ]; then
    pass "SUMMARY_$session" "files=$k"
  else
    red "SUMMARY_$session" "files=$k of $n${bad:+ $bad}"
  fi
  if [ "$k" -gt 0 ]; then
    # the step budget: a decode session's trace holds exactly the budget's
    # steps (the workers stop one step past it, before that step runs); a
    # prefill request ends inside the budget, so its trace holds at least one
    case "$mode" in
      decode)
        if [ "$(printf '%s\n' "${steps_list[@]}" | grep -c "^$steps\$")" -eq "$k" ]; then
          pass "TRACE_STEPS_$session" "steps=$(IFS=,; echo "${steps_list[*]}")"
        else
          red "TRACE_STEPS_$session" "steps=$(IFS=,; echo "${steps_list[*]}") expected=$steps"
        fi
        ;;
      prefill)
        if [ "$(printf '%s\n' "${steps_list[@]}" | grep -c -E '^[1-9][0-9]*$')" -eq "$k" ]; then
          pass "TRACE_STEPS_$session" "steps=$(IFS=,; echo "${steps_list[*]}")"
        else
          red "TRACE_STEPS_$session" "steps=$(IFS=,; echo "${steps_list[*]}") expected=at_least_1"
        fi
        ;;
    esac
    # the stack census: no python frame in the low-overhead sessions, frames
    # in the stacked one (the request's profiler_kwargs took effect)
    if [ -n "$kwargs" ]; then
      if [ "$(printf '%s\n' "${pf_list[@]}" | grep -c -E '^[1-9][0-9]*$')" -eq "$k" ]; then
        pass "STACKS_$session" "python_function=$(IFS=,; echo "${pf_list[*]}")"
      else
        red "STACKS_$session" "python_function=$(IFS=,; echo "${pf_list[*]}") expected=stacked"
      fi
    else
      if [ "$(printf '%s\n' "${pf_list[@]}" | grep -c '^0$')" -eq "$k" ]; then
        pass "STACKS_$session" "python_function=$(IFS=,; echo "${pf_list[*]}")"
      else
        red "STACKS_$session" "python_function=$(IFS=,; echo "${pf_list[*]}") expected=0"
      fi
    fi
  fi
  stamp "$session done"
}

# The preflight census; a refusal exits 3 before the device is touched.
preflight() {
  local name s n_gpu id weights mdir len seed
  [ -n "$IMAGE" ] || refuse VLLM_TEST_XPU_IMAGE_unset
  [ -n "$OUT" ] || refuse VLLM_TEST_XPU_OUT_unset
  [ -n "$REFERENCE_CONTAINER" ] || refuse VLLM_TEST_XPU_REFERENCE_CONTAINER_unset
  [ -n "$REFERENCE_MODEL" ] || refuse VLLM_TEST_XPU_REFERENCE_MODEL_unset
  [ -n "$RESTORE" ] || refuse VLLM_TEST_XPU_RESTORE_unset
  case "$CHAIN" in restore | continue) ;; *) refuse "CHAIN_$CHAIN" ;; esac
  for s in "$PORT" "$BOOT_TIMEOUT" "$POLL_INTERVAL" "$QUIESCE_TIMEOUT" "$MEM_FREE_MIB" "$SETTLE" "$SETTLE_KILL" "$GEN_TIMEOUT" "$DECODE_TOKENS" "$DECODE_BATCH" "$DECODE_SETTLE" "$PROFILE_STEPS" "$PREFILL_STEPS" "$TRACE_TIMEOUT"; do
    is_uint "$s" || refuse "not_a_number_$s"
  done
  [ "$POLL_INTERVAL" -ge 1 ] || refuse "POLL_INTERVAL_$POLL_INTERVAL"
  [ "$DECODE_BATCH" -ge 1 ] || refuse "DECODE_BATCH_$DECODE_BATCH"
  [ "$PROFILE_STEPS" -ge 1 ] || refuse "PROFILE_STEPS_$PROFILE_STEPS"
  [ "$PREFILL_STEPS" -ge 1 ] || refuse "PREFILL_STEPS_$PREFILL_STEPS"
  # The tag's XPU platform takes CPU and XPU activities (vllm/profiler/
  # wrapper.py at the tag); anything else is refused here, never by the
  # engine after a boot.
  [ -n "$PROFILER_ACTIVITIES" ] || refuse profiler_activities_unset
  for s in $PROFILER_ACTIVITIES; do
    case "$s" in CPU | XPU) ;; *) refuse "profiler_activity_$s" ;; esac
  done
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
  [ -f "$SUMMARY" ] || refuse summarizer_absent
  # The prefill sessions' prompts, built in the image by the checkpoint's
  # own tokenizer to exact token counts (the completions endpoint adds no
  # template): two per length, the unprofiled reference's and the profiled
  # run's, from different seeds so the second never meets the first's prefix
  # cache. Every posture must serve the same checkpoint.
  [ -z "$SKIPPED" ] || refuse prompts_need_the_checkpoint
  posture_spec "${SELECTED[0]}"
  PROMPT_MODEL=$P_MODEL
  for name in "${SELECTED[@]}"; do
    posture_spec "$name"
    [ "$P_MODEL" = "$PROMPT_MODEL" ] || refuse "prompt_model_mismatch_$name"
  done
  PROMPTS_DIR=$OUT/preflight/prompts
  mkdir -p "$PROMPTS_DIR"
  for len in $PROMPT_LENS; do
    is_uint "$len" || refuse "PROMPT_LENS_$len"
    for seed in 1 2; do
      docker run --rm --volume "$MODEL_ROOT:$MODEL_MOUNT:ro" --entrypoint python3 "$IMAGE" -c "$PROMPT_PROGRAM" \
        --model "$PROMPT_MODEL" --len "$len" --seed "$seed" > "$PROMPTS_DIR/prompt_${len}_s${seed}.txt" 2>"$PROMPTS_DIR/prompt_${len}_s${seed}.err" \
        || refuse "prompt_${len}_s${seed}_failed"
      [ -s "$PROMPTS_DIR/prompt_${len}_s${seed}.txt" ] || refuse "prompt_${len}_s${seed}_empty"
    done
  done
  pass PROMPTS "lens=$(echo "$PROMPT_LENS" | tr ' ' ',') n=$(( $(echo "$PROMPT_LENS" | wc -w) * 2 ))"

  if dmesg > "$OUT/preflight/kernel_ring.tmp" 2>/dev/null; then
    KERNEL_BEFORE=$(grep -c -E "$KERNEL_EVENT_RE" "$OUT/preflight/kernel_ring.tmp" || true)
    KERNEL_STAMP=$(kernel_last_stamp "$OUT/preflight/kernel_ring.tmp")
    ring_digest "$OUT/preflight/kernel_ring.tmp" "$OUT/preflight/kernel_ring.txt"
  fi
  rm -f "$OUT/preflight/kernel_ring.tmp"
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
  if [ -n "$C_EAGER" ] && [ "$C_EAGER" = "$P_EAGER" ] && [ "$C_KVDTYPE" = "$P_KV" ] && [ "$C_SPEC" = "$P_SPEC" ] \
    && [ "$C_SO" = "$P_SO" ] && [ "$C_WS" = "$P_WS" ]; then
    pass "POSTURE_FLAGS_$name"
  else
    red "POSTURE_FLAGS_$name" "enforce_eager=${C_EAGER:-na} expected=$P_EAGER kv_cache_dtype=${C_KVDTYPE:-na} expected=$P_KV speculative=${C_SPEC:-na} expected=$P_SPEC structured_outputs=${C_SO:-na} expected=$P_SO disable_any_whitespace=${C_WS:-na} expected=$P_WS"
  fi
  echo "ENGINE_CONFIG_$name version=${C_VERSION:-na} enforce_eager=${C_EAGER:-na} cudagraph_mode=${C_CUDAGRAPH:-na} use_breakable_cudagraph=${C_BREAKABLE:-na} kv_cache_dtype=${C_KVDTYPE:-na} speculative=${C_SPEC:-na}"
  echo "STRUCTURED_OUTPUTS_$name backend=${C_SO:-na} disable_any_whitespace=${C_WS:-na}"
}

# The profiler's own lines in the serve log: the API server's router warns
# once when it attaches the two routes, the first start logs the trace
# directory on rank 0. The census reads both after the sessions, from the
# serve log the configuration census wrote (one read of the log; when that
# read failed, both censuses are blind and each says so).
#
# The collector census reads the same log for the device collector's own
# lines -- the PTI Level-Zero collector logs as PTI:[<time>][-error-] and
# [-warning-], and the XPU activity profiler's start is the profiler's
# USDT line -- and the session summaries for device events: a trace
# recorded under a CPU-only posture that holds device events did not take
# the posture, and an XPU posture whose traces hold none recorded less
# than it claims (docs/contributing/profiling.md at the tag, the ROCm
# note's class). The sessions' own summaries decide: a step-less summary
# is the summarizer's red already, and is not counted here.
profiler_census() {  # profiler_census <name> <dir>
  local name=$1 dir=$2 router router_py router_rs enabled pti_err pti_warn usdt has_xpu=0 f n=0 k=0 why
  # Python api_router.py:63-68 and Rust routes.rs:301-309 warn with
  # different literals for the same two routes; count either frontend.
  router_py=$(grep -c -F "Profiler with mode 'torch' is enabled in the API server" "$dir/serve.log" 2>/dev/null || true)
  router_rs=$(grep -c -F "profiler is enabled in the API server; this should only be used for local development" "$dir/serve.log" 2>/dev/null || true)
  router=$(( ${router_py:-0} + ${router_rs:-0} ))
  enabled=$(grep -c -F "Torch profiling enabled. Traces will be saved to: $PROFILER_MOUNT" "$dir/serve.log" 2>/dev/null || true)
  pti_err=$(grep -c -E '^PTI:\[[0-9:]*\]\[-error-\]' "$dir/serve.log" 2>/dev/null || true)
  pti_warn=$(grep -c -E '^PTI:\[[0-9:]*\]\[-warning-\]' "$dir/serve.log" 2>/dev/null || true)
  usdt=$(grep -c -F 'SyncActivityProfilerHandler' "$dir/serve.log" 2>/dev/null || true)
  for f in "$dir"/sessions/*/*.summary.json; do
    [ -e "$f" ] || continue
    jq -e '(.steps // 0) > 0' "$f" >/dev/null 2>&1 || continue
    n=$((n + 1))
    jq -e '(.totals.device_events_per_step // 0) > 0' "$f" >/dev/null 2>&1 && k=$((k + 1))
  done
  printf 'router=%s\nenabled=%s\npti_error=%s\npti_warning=%s\nxpu_profiler_start=%s\ndevice_traces=%s of %s\n' \
    "${router:-0}" "${enabled:-0}" "${pti_err:-0}" "${pti_warn:-0}" "${usdt:-0}" "$k" "$n" > "$dir/profiler_census.txt"
  if [ "${router:-0}" -ge 1 ] && [ "${enabled:-0}" -ge 1 ]; then
    pass "PROFILER_FLAGS_$name" "router=$router enabled=$enabled"
  else
    red "PROFILER_FLAGS_$name" "router=${router:-0} enabled=${enabled:-0}"
  fi
  case " $PROFILER_ACTIVITIES " in *' XPU '*) has_xpu=1 ;; esac
  why="pti_error=${pti_err:-0} device_traces=$k of $n activities=$PROFILER_ACTIVITIES"
  if [ ! -s "$dir/serve.log" ]; then
    red "PROFILER_COLLECTOR_$name" "serve_log_unreadable $why"
  elif [ "${pti_err:-0}" -gt 0 ]; then
    red "PROFILER_COLLECTOR_$name" "$why"
  elif [ "$has_xpu" = 0 ] && [ "$k" -gt 0 ]; then
    red "PROFILER_COLLECTOR_$name" "$why"
  elif [ "$has_xpu" = 1 ] && [ "$n" -gt 0 ] && [ "$k" -eq 0 ]; then
    red "PROFILER_COLLECTOR_$name" "$why"
  else
    pass "PROFILER_COLLECTOR_$name" "$why"
  fi
}

# One boot of one posture's engine: the container line with the posture's
# arguments and environment, then the boot's own serve arguments, the
# quiesce, the boot with the identity gate. The engine's container id is
# left in CID. Returns 1 (and sets ABORT when the cards never freed) when
# the boot did not happen: the leg then has nothing to measure on this
# posture.
boot_engine() {  # boot_engine <name> <dir> <container> [<serve argument>...]
  local name=$1 dir=$2 container=$3 cid rc id running polls=0 max_polls boot_start
  local cmd=() e
  mkdir -p "$dir" "$dir/traces"
  cmd=(docker run --detach --name "$container" "${CONTAINER_FLAGS[@]}")
  cmd+=(--volume "$dir/traces:$PROFILER_MOUNT")
  for e in "${P_ENV[@]}"; do cmd+=(--env "$e"); done
  cmd+=(--publish "${PORT}:8000" "$IMAGE" "$P_MODEL" "${P_ARGS[@]}" "${@:4}")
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

# One posture, one fresh boot: the identity generation, then the sessions in
# order -- each profiled session after its unprofiled reference -- then the
# configuration census after the requests (the profiler's own lines among
# them), then the stop. The last posture's boot stays up on a continue
# chain.
run_posture() {  # run_posture <name>
  local name=$1 dir=$OUT/$1 keep=0 reason len
  local a=$1-boot adir
  mkdir -p "$dir"
  posture_spec "$name"
  adir=$dir/boot
  CDIR=$adir
  if [ "$CHAIN" = continue ] && [ "$name" = "${SELECTED[-1]}" ]; then keep=1; fi
  {
    printf 'image=%s\nmodel=%s\nendpoint=%s\n' "$IMAGE" "$P_MODEL" "$P_KIND"
    printf 'enforce_eager_expected=%s\nkv_cache_dtype_expected=%s\nspeculative_expected=%s\n' "$P_EAGER" "$P_KV" "$P_SPEC"
    printf 'structured_outputs_backend_expected=%s\ndisable_any_whitespace_expected=%s\n' "$P_SO" "$P_WS"
    printf 'profiler=%s\ntrace_mount=%s\nprofiler_activities=%s\n' "$PROFILER_JSON" "$PROFILER_MOUNT" "$PROFILER_ACTIVITIES"
    printf 'args:\n'
    printf '%s\n' "${P_ARGS[@]}"
    printf 'env:\n'
    for e in "${P_ENV[@]}"; do printf '%s\n' "$e"; done
  } > "$dir/posture.txt"
  boot_engine "$a" "$adir" "vllm-xpu-$a" "${PROFILER_ARGS[@]}" || return 1
  stamp "$a generation"
  if reason=$(generate "$adir" "$P_MODEL" chat); then pass "GENERATION_$a"; else red "GENERATION_$a" "$reason"; fi
  reference_session dec1_ref 1
  profile_session dec1 1 "$PROFILE_STEPS"
  reference_session dec8_ref "$DECODE_BATCH"
  profile_session dec8 "$DECODE_BATCH" "$PROFILE_STEPS"
  profile_session dec1s 1 "$PROFILE_STEPS" "$STACK_KWARG"
  for len in $PROMPT_LENS; do
    reference_session "prefill${len}_ref" 0 "$PROMPTS_DIR/prompt_${len}_s1.txt"
    profile_session "prefill${len}" 0 "$PREFILL_STEPS" '' "$PROMPTS_DIR/prompt_${len}_s2.txt"
  done
  census_posture "$a" "$CID" "$adir"
  profiler_census "$a" "$adir"
  stop_engine "$a" "$CID" "$adir" "$keep"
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
  elif ! dmesg > "$OUT/close/kernel_ring.tmp" 2>/dev/null; then
    red KERNEL_EVENTS "after_unreadable before=$KERNEL_BEFORE"
  else
    after=$(grep -c -E "$KERNEL_EVENT_RE" "$OUT/close/kernel_ring.tmp" || true)
    end=$(kernel_last_stamp "$OUT/close/kernel_ring.tmp")
    reboot=0
    if [ -z "$end" ] || [ -z "$KERNEL_STAMP" ]; then
      reboot=1
    elif [ "$(awk -v a="$end" -v b="$KERNEL_STAMP" 'BEGIN { print (a + 0 < b + 0) ? 1 : 0 }')" = 1 ]; then
      reboot=1
    fi
    if [ "$reboot" = 1 ]; then start=; else start=$KERNEL_STAMP; fi
    kernel_window "$OUT/close/kernel_ring.tmp" "$start" > "$OUT/close/kernel_events.txt"
    ring_digest "$OUT/close/kernel_ring.tmp" "$OUT/close/kernel_ring.txt"
    window=$(grep -c '' "$OUT/close/kernel_events.txt" || true)
    if is_uint "$after" && [ "$window" -eq 0 ]; then
      pass KERNEL_EVENTS "window=0 before=$KERNEL_BEFORE after=$after start=${KERNEL_STAMP:-none} end=${end:-none} reboot=$reboot"
    else
      red KERNEL_EVENTS "window=$window before=$KERNEL_BEFORE after=$after start=${KERNEL_STAMP:-none} end=${end:-none} reboot=$reboot"
    fi
  fi
  rm -f "$OUT/close/kernel_ring.tmp"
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
    run_posture "$name"
    if [ "$ABORT" = 1 ]; then break; fi
  done
  close_host
}

main
