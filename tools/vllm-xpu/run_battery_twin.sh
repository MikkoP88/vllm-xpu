#!/bin/bash
# tools/vllm-xpu/run_battery_twin.sh -- whole-runner twin of run_battery.sh.
#
# Runs the real stock-baseline runner end to end on this machine, over stubs
# of the three things it touches outside its leg directory: the container
# runtime (which answers as each fork engine, as the image's benchmark
# client, and as the image's file system for the non-text assets), the HTTP
# client (which answers as the reference engine and as each fork engine, one
# on the port at a time, in the OpenAI protocol's forms), and the device
# monitor (which reports the memory the stub engines hold). The stubs are
# built at run time from the fragments below, live on PATH ahead of the real
# tools, and keep their state in the scratch directory. Every check of the
# runner is exercised clean and with the one defect it exists for; its exit
# status is checked each time. The scratch directory is removed on exit;
# nothing here touches this repository's files, a container, or a device.
#
#   tools/vllm-xpu/run_battery_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one check
# missing, to show that the twin sees the defect); the default is the
# repository's own tools/vllm-xpu/run_battery.sh.
#
# Arms (each on a fresh state and a fresh leg directory; the waits are zero,
# so the only sleeps are the one-second poll of a boot that never answers
# and the one-second bound of a client that never returns; a knob is a file
# in the stubs' state, named in the arm):
#   POS_GREEN          every posture boots three times, answers the battery,
#                      the non-text lane and the guided-output lane, is
#                      censused, and stops; the rate lanes are green; the
#                      reference engine is restored: the exact bytes
#   POS_DETERMINISTIC  a second POS_GREEN run prints the same bytes
#   POS_ENGINE_ENV     the on/off knob's extra engine environment reaches
#                      every boot's container line and the posture record,
#                      after the posture's own entries, in the order given
#   POS_GREEN_STATE    the close leaves no fork container, the reference up
#   POS_GREEN_MOUNT    every engine's container line mounts the model root
#   POS_GREEN_ARGS     every posture is served with the arguments its name
#                      claims, and the client carries trust-remote-code
#                      exactly where the posture does
#   POS_GREEN_CLIENT   every run of the client carries the measurement
#                      flags: exact lengths, greedy, the warmup, the
#                      detailed result
#   POS_GREEN_FILES    the leg directory holds the battery's responses and
#                      checksums, the guided lane's, the client's results,
#                      the rate lines, the per-boot censuses; the asset
#                      leads every non-text request; a clean leg keeps no
#                      whole kernel ring
#   POS_GREEN_SO_FLAG  the structured-outputs flag on every guided boot's
#                      line and no other's
#   POS_GREEN_RECIPE   the sampled face's requests at each card's own
#                      sampling recipe
#   POS_MEDIA_FIRST  the asset-order pin, proven both ways
#   POS_REASONING_FIELD an answer whole in the chat protocol's "reasoning"
#                      field is a real generation
#   POS_REFERENCE      the three gemma postures, the -it one named through
#                      VLLM_TEST_XPU_POSTURES: its non-text answers are
#                      descriptions, every posture's control recorded
#   POS_MXONLINE       the two online-quantization postures, named through
#                      VLLM_TEST_XPU_POSTURES: the base checkpoint at the
#                      mxfp8 and mxfp4 shorthands, the target posture's
#                      serving shape with no KV override and no
#                      linear-backend pin, one checkpoint in the census
#   POS_MXKV          the two MX-KV on-leg postures of the XP-09 lane, named
#                      through VLLM_TEST_XPU_POSTURES at the on-leg face set
#                      battery,census,bench: the FP8 checkpoint at the mxfp8
#                      and mxfp4 KV dtypes, the target shape with the KV axis
#                      alone, the census reading the dtype the engine reports
#   POS_HEADF32       the two head-f32 measurement postures of the XP-09 seat
#                      census, the same MX-KV rows with upstream's f32-head
#                      knob: the knob present on both measurement rows and,
#                      in POS_MXKV's absent census, absent from the stock
#                      rows -- the drift-catch both ways
#   POS_DHQ           the XP-18 draft-head-quantization measurement posture,
#                      the stock qwen4 target row with upstream's
#                      draft_lm_head_quantization fp8 knob: the knob present
#                      on the measurement row and, in POS_GREEN_ARGS's
#                      census, absent from the stock qwen4 target row --
#                      the drift-catch both ways
#   POS_CONTROL_LOOP   a base gemma posture's text-only control answers a
#                      loop: recorded, the lane green
#   POS_KERNEL_REBOOT_CLEAN a reboot into a clean ring: a green window with
#                      reboot=1 on its line
#   NEG_DESCRIBE_LOOP  the -it posture's image answer is a loop: red
#   NEG_DESCRIBE_SAME  the -it posture's two answers are one text: red
#   NEG_IMAGE_UNSET    a required input missing: refused, device untouched
#   NEG_OUT_NOT_EMPTY  the leg directory holds a file
#   NEG_IMAGE_MISSING  the image is absent
#   NEG_GPU_COUNT      one card
#   NEG_FORK_RUNNING   a fork container is already running
#   NEG_REFERENCE_DOWN the reference engine is not running
#   NEG_REFERENCE_ID   the reference names another model
#   NEG_POSTURE        an unknown posture name
#   NEG_POLL_ZERO      a poll interval of zero (a division by zero)
#   NEG_RUNS_ZERO      zero benchmark runs per cell
#   NEG_BENCH_CLIENT   the image carries no benchmark client
#   NEG_BENCH_HELP     the client's help names no dataset flag
#   NEG_BENCH_HELP_LATE the help lacks the last flag the lanes pass
#   NEG_ASSET_MISSING  the image holds no committed image for the lane
#   NEG_VIDEO_MISSING  the synthetic video cannot be made
#   NEG_MODEL_ABSENT   a checkpoint without config.json
#   NEG_FLAG_DRIFT     a graph posture reports enforce_eager=True
#   NEG_SPEC_DRIFT     a posture without MTP reports a speculative config
#   NEG_DOCKER_RUN     the container runtime refuses the boot
#   NEG_BOOT_TIMEOUT   the identity never answers
#   NEG_BOOT_EXITED    boot a's container exits on its own
#   NEG_BOOT_EXITED_B  boot b's container exits on its own
#   NEG_BATTERY_EMPTY  a 200 with no text and no tokens
#   NEG_SAMPLED_FAIL   the sampled face is refused
#   NEG_THINKING_EMPTY the thinking face answers empty
#   NEG_NONTEXT_IMAGE  the image request is refused; the server's reason kept
#   NEG_NONTEXT_VIDEO  the video request is refused
#   NEG_GUIDED_SCHEMA  the guided JSON answer breaks the schema
#   NEG_GUIDED_HTTP    the guided request is refused; the server's reason kept
#   NEG_GUIDED_LENGTH  the guided answers end at the token bound
#   NEG_GUIDED_COMPACT the guided JSON answer carries whitespace
#   NEG_GUIDED_FORMS   the expression and the choice answers are off their
#                      grammars
#   NEG_GUIDED_BOOT    the guided boot's container exits; the rate lanes
#                      still run
#   NEG_SO_DRIFT       the guided boot reports the stock backend, not
#                      xgrammar
#   NEG_BENCH_FAIL     the client fails
#   NEG_BENCH_NO_RESULT the client ends without a result
#   NEG_BENCH_FAIL_ONE the client completes one request short
#   NEG_BENCH_HANG     the client never returns (the bound fires)
#   NEG_WINDOW_SMALL   the posture's window is shorter than a prefill cell
#   NEG_SERVE_LOG      the serve log cannot be read (the census is blind)
#   NEG_STOP_FAIL      the stop of a posture's container fails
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
#   NEG_TOOLCHAIN      the toolchain listing fails
#   NEG_RESTORE_FAIL   the restore command fails
#   NEG_RESTORE_ID     the restore returns 0 but the identity is absent
#   NEG_REF_GEN_EMPTY  the restored reference answers an empty generation
#   CHAIN_CONTINUE     the chain leaves the last posture's boot b up
#   POS_NOREF          the no-reference posture (D-27): the three inputs
#                      absent, the port free, the close stops the engine
#   NEG_NOREF_PORT     no reference named, but an engine answers the port
#   NEG_REF_PARTIAL    one of the three reference inputs alone
#   NEG_CHAIN_RESTORE_NOREF  CHAIN=restore without a reference engine
#   NEG_CHAIN_STOP_REF       CHAIN=stop with a reference engine
#   DEFECT_NOREF_GATE  a runner without the free-port refusal passes the
#                      preflight beside an unnamed engine (seen)
#   DEFECT_BATTERY     a copy of the runner with the three answer gates'
#                      checks deleted passes the empty answer
#   DEFECT_BENCH       a copy of the runner that rates a run the client did
#                      not complete passes the short run
#   DEFECT_MEM_FLOAT   a copy of the runner that prints the memory reading
#                      as read, a fraction, can never quiesce
#   DEFECT_NO_MOUNT    a copy of the runner whose container line mounts no
#                      model root: every engine exits at once
#   DEFECT_REASONING_FIELD a copy of the runner whose text filter reads
#                      "content" and "reasoning_content" only judges that
#                      answer empty
#   DEFECT_NO_LOOP_CHECK a copy of the runner whose description verdict
#                      never names a loop passes the looping answer
#   DEFECT_NO_WINDOW   a copy of the runner whose published posture names
#                      no window boots green over the stubs; the argument
#                      census alone sees it
#   DEFECT_NO_SEQS     a copy of the runner whose target posture names no
#                      sequence bound boots green over the stubs; the
#                      argument census alone sees it
#   DEFECT_ARG_ASSET   a copy of the runner whose asset rides jq's argument
#                      list reds every video lane over the real asset sizes
#                      with the host leg's own line; the image lanes stay
#                      green
#   DEFECT_NO_TEMPLATE a copy of the runner whose gemma postures name no
#                      template: both gemma non-text lanes red with the
#                      stock server's own answer; the Qwen lanes stay green
#   DEFECT_GUIDED_CHECKS a copy of the runner whose JSON and compact checks
#                      are jq's true passes the answer that breaks them
#   DEFECT_NO_SO_FLAG  a copy of the runner whose guided boot names no
#                      structured-outputs configuration: every compact check
#                      and every guided census red over the stubs' stock
#                      engine
#   DEFECT_SAMPLE_RECIPE a copy of the runner whose gemma postures sample
#                      at the Qwen card's recipe: the recipe census alone
#                      is red
#   DEFECT_SPELLING    a copy of the runner that assigns two asset names
#                      their readers spell otherwise: the variable census
#                      names exactly those two; the runner itself, none
#   VAR_CENSUS         the runner assigns no name it never reads
#   DEFECT_FLAG_SYNC   a copy of the runner whose preflight list lacks one
#                      flag the command passes: the flag census names it
#   FLAG_SYNC          every flag the rate lanes pass is in the list
#   DEFECT_EMBEDDED_NAME a copy of the runner whose video generator imports
#                      a class the tag never had: the import census names
#                      that module and name alone
#   EMBEDDED_IMPORTS   every name the embedded programs import exists at
#   DEFECT_KERNEL_COUNT a copy of the runner whose window is the count's
#                      delta: the wrapped buffer's new reset passes as none
#                      the tag
#   DEFECT_ENGINE_ENV  a runner that drops the extra engine environment is
#                      seen: the knob's census goes red, the run stays green
#   POS_FACES_BENCH    VLLM_TEST_XPU_FACES=bench runs every posture's rate
#                      boot alone: the exact bytes, reduced from the green
#                      leg; no boot a or c left
#   POS_FACES_BATTERY  FACES=battery,nontext,census runs boot a alone
#   POS_REPEAT_FILES   the repeats' files, their salts, the content hashes
#                      from the stubs' own answers
#   POS_FACES_GUIDED   FACES=guided runs boot c alone
#   POS_FACES_CENSUS   FACES=census boots a, asks nothing, reads the config
#   POS_FACES_ORDER    FACES=bench,guided runs in the table's order
#   NEG_FACES_UNKNOWN  a face outside the six: refused
#   NEG_FACES_EMPTY    an empty name between the commas: refused
#   NEG_FACES_MODEL_ABSENT a skipped model reds the selected faces alone
#   NEG_REPEAT_DRIFT   a greedy repeat answered differently: the battery red
#   NEG_REPEAT_THINKING the thinking repeat alone differs: red, the stem named
#   POS_NONTEXT_REPEAT a non-text repeat that differs is a record, never a red
#   DEFECT_NO_REPEAT_GATE a runner that gates the battery on its first pass
#                      alone stays green under a drifted repeat (seen)
#   DEFECT_NO_SALT     a runner whose repeat carries no cache salt is green
#                      over the stubs; the request census alone sees it
#   NEG_REPRO_NOBATTERY the ladder without the battery face: refused, its
#                      warm passes having no blocks to ride
#   POS_REPRO_GREEN    FACES=battery,repro runs the ladder's four passes
#                      behind every posture's battery: the exact bytes
#   POS_REPRO_FILES    the ladder's files: every pass's responses and
#                      content hashes, the c/d/e/f salts, the margin
#                      instrument on the thinking face alone
#   NEG_REPRO_REQUEST  a refused ladder request reddens the ladder's gate
#                      alone, the battery's own gate green
#   DEFECT_REPRO_GATE  a runner that passes the ladder's gate on a refused
#                      request stays green (seen)
#   POS_SEAT_GREEN     FACES=seat boots a alone and sends the XP-10
#                      arms: the five arms' verdict lines, the
#                      completion postures' skip record, no battery
#                      asked and no boot b or c left: the exact bytes
#   POS_SEAT_FILES    the arms' files: every arm's response and
#                      hashes, the a1/a2/a3/churn salts (w1 the a1
#                      salt again), the margin instrument on the four
#                      probe arms alone, the completion postures no
#                      seat directory at all
#   NEG_SEAT_REQUEST   a refused seat arm reddens the seat's gate
#                      alone, the four other arms green
#   DEFECT_SEAT_GATE   a runner that passes the seat's gate on a
#                      refused arm stays green (seen)
#   POS_SEAT_ARMS_SELECT VLLM_TEST_XPU_SEAT_ARMS=a1 sends the one arm
#                      alone: the boot-2 cross-boot form
#   NEG_SEAT_UNKNOWN_ARM a seat arm outside the five: refused
#   NEG_SEAT_ARM_EMPTY an empty arm between the commas: refused
#   NEG_KERNEL_RINGS   a leg that is not clean keeps its whole kernel rings
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of
# a green run is deterministic, so two runs are compared byte for byte
# before the runner or this twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/run_battery.sh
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
    name='' entry='' image_seen=0 model=''
    bench_args=() mounts=()
    while [ $# -gt 0 ]; do
      case "$1" in
        --name | --volume | -v | --env | -e | --publish | -p | --entrypoint | --network | --log-driver | --device)
          case "$1" in --entrypoint) entry=$2 ;; --name) name=$2 ;; --volume | -v) mounts+=("$2") ;; esac
          shift 2
          ;;
        --detach | -d | --rm | --privileged | --ipc=* | --network=* | --shm-size=*) shift ;;
        *)
          if [ "$image_seen" = 0 ]; then image_seen=1; shift
          else bench_args+=("$1"); shift; fi
          ;;
      esac
    done
    model=${bench_args[0]:-}
    if [ "$entry" = uv ]; then
      if [ -e "$ST/toolchain_fail" ]; then exit 1; fi
      printf 'torch 2.15.0\ntriton 3.9.0+xpu\nvllm 0.36.0rc1\n'
      exit 0
    fi
    if [ "$entry" = cat ]; then
      # the image's copy of this repository (the final stage copies it to
      # /vllm-workspace): the non-text lane's image comes from it, at the
      # size the third host leg measured (4120 bytes)
      if [ -e "$ST/asset_missing" ]; then echo "stub: no such file in the image" >&2; exit 1; fi
      printf 'stub-png\n'
      head -c 4111 /dev/zero | tr '\0' p
      exit 0
    fi
    if [ "$entry" = python3 ]; then
      # the synthetic video from the client's generator inside the image, at
      # the size the third host leg measured (148317 bytes; its base64 is
      # 197756, past the 128 KiB Linux allows one argument)
      if [ -e "$ST/video_missing" ]; then echo "stub: cv2 unavailable" >&2; exit 1; fi
      printf 'stub-mp4\n'
      head -c 148308 /dev/zero | tr '\0' m
      exit 0
    fi
    if [ "$entry" = vllm ]; then
      # the benchmark client of the image under test, vllm bench serve: its
      # help, or one run whose detailed result is written through the result
      # mount in the client's form (vllm/benchmarks/serve.py at the tag:
      # --result-filename is the file's name as given, under --result-dir)
      if [ -e "$ST/bench_client_absent" ]; then echo "stub: vllm: command not found" >&2; exit 127; fi
      if [ "${bench_args[2]:-}" = --help=all ]; then
        # the full help the image prints for --help=all (the bare --help
        # names the config groups only at the tag): one line per flag; a
        # knob drops one flag the lanes pass
        drop=
        [ -e "$ST/bench_help_bare" ] && drop=--dataset-name
        [ -e "$ST/bench_help_late" ] && drop=--percentile-metrics
        for f in --backend --base-url --endpoint --model --dataset-name \
          --random-input-len --random-output-len --random-range-ratio --num-prompts \
          --max-concurrency --request-rate --temperature --seed --num-warmups --ignore-eos \
          --disable-tqdm --save-result --save-detailed --result-dir --result-filename \
          --percentile-metrics --trust-remote-code; do
          [ "$f" = "$drop" ] && continue
          printf '  %s %s\n' "$f" "$(printf '%s' "${f#--}" | tr 'a-z-' 'A-Z_')"
        done
        exit 0
      fi
      fname='' n=0 in_len=0 out_len=0 result_dir=/bench want=0
      for a in "${bench_args[@]:2}"; do
        case "$want" in
          1) n=$a; want=0; continue ;;
          2) in_len=$a; want=0; continue ;;
          3) out_len=$a; want=0; continue ;;
          4) fname=$a; want=0; continue ;;
          5) result_dir=$a; want=0; continue ;;
        esac
        case "$a" in
          --num-prompts) want=1 ;;
          --random-input-len) want=2 ;;
          --random-output-len) want=3 ;;
          --result-filename) want=4 ;;
          --result-dir) want=5 ;;
        esac
      done
      if ! host_dir=$(to_host "$result_dir"); then echo "stub bench: $result_dir is under no mount" >&2; exit 1; fi
      if [ -e "$ST/bench_hang" ]; then sleep 30; fi
      if [ -e "$ST/bench_fail" ]; then echo "stub bench client failed" >&2; exit 1; fi
      if [ -e "$ST/bench_no_result" ]; then echo "stub bench client ended without a result" >&2; exit 0; fi
      window=$(cat "$ST/served_window" 2>/dev/null) || window=262144
      if [ "$in_len" -gt "$window" ]; then
        # every prompt is longer than the window: the server refuses each one
        jq -nc --argjson n "$n" '{completed: 0, failed: $n, duration: 10.0, output_throughput: 0,
          input_lens: [], output_lens: [], ttfts: [], latencies: [], errors: ["Bad Request"]}' >"$host_dir/$fname"
        exit 0
      fi
      if [ -e "$ST/bench_fail_one" ]; then completed=$((n - 1)); failed=1; errors='["Bad Request"]'
      else completed=$n; failed=0; errors='[]'; fi
      out_tput=$(awk -v n="$n" -v o="$out_len" 'BEGIN {printf "%g", n * o / 10}')
      ttft=$(awk -v i="$in_len" 'BEGIN {printf "%g", i / 1000}')
      jq -nc --argjson n "$n" --argjson in_len "$in_len" --argjson out_len "$out_len" \
        --argjson completed "$completed" --argjson failed "$failed" --argjson errors "$errors" \
        --argjson out_tput "$out_tput" --argjson ttft "$ttft" '
        {completed: $completed, failed: $failed, duration: 10.0,
         total_input_tokens: ($n * $in_len), total_output_tokens: ($n * $out_len),
         output_throughput: $out_tput, input_lens: ([range($n)] | map($in_len)),
         output_lens: ([range($n)] | map($out_len)), ttfts: ([range($n)] | map($ttft)),
         latencies: ([range($n)] | map(10.0)), errors: $errors}' >"$host_dir/$fname"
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
    p=${n%-[abc]}
    if [ -e "$ST/window.$p" ]; then cp "$ST/window.$p" "$ST/served_window"; else echo 262144 >"$ST/served_window"; fi
    # the template the engine was served with, or none: the stock server
    # refuses a chat request to a template-less checkpoint unless the line
    # names one (the third host leg's gemma bytes; vllm/renderers/hf.py at
    # the tag); the base gemma checkpoint is the template-less one
    rm -f "$ST/served_template" "$ST/served_templateless"
    ta_prev=0
    for ta in "${bench_args[@]:1}"; do
      if [ "$ta_prev" = 1 ]; then echo "$ta" >"$ST/served_template"; ta_prev=0; fi
      [ "$ta" = --chat-template ] && ta_prev=1
    done
    case "$model" in */gemma4-31b) touch "$ST/served_templateless" ;; esac
    # the structured-outputs configuration of the serve line, as served: the
    # backend and the whitespace switch the engine prints in its own log
    rm -f "$ST/served_so_compact" "$ST/served_so_backend"
    so_prev=0
    for so_arg in "${bench_args[@]:1}"; do
      if [ "$so_prev" = 1 ]; then
        so_prev=0
        printf '%s' "$so_arg" >"$ST/served_so_json"
        jq -r '.backend // "none"' "$ST/served_so_json" 2>/dev/null | tr -d '\r\n' >"$ST/served_so_backend"
        [ "$(jq -r '.disable_any_whitespace // false' "$ST/served_so_json" 2>/dev/null | tr -d '\r\n')" = true ] && touch "$ST/served_so_compact"
      fi
      [ "$so_arg" = --structured-outputs-config ] && so_prev=1
    done
    [ -s "$ST/served_so_backend" ] || echo auto >"$ST/served_so_backend"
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
    if [ -f "$ST/canned/$target.log" ]; then
      # the structured outputs configuration as the engine was started: the
      # serve argument names the backend and the whitespace switch, and the
      # engine prints them; a knob makes it report the stock defaults
      # whatever it was started with
      so_backend=$(cat "$ST/served_so_backend" 2>/dev/null) || so_backend=auto
      if [ -e "$ST/served_so_compact" ]; then so_ws=True; else so_ws=False; fi
      if [ -e "$ST/so_drift" ] && grep -q "^$target$" "$ST/so_drift"; then so_backend=auto; so_ws=False; fi
      sed -e "s/backend='[^']*'/backend='$so_backend'/" -e "s/disable_any_whitespace=[A-Za-z]*/disable_any_whitespace=$so_ws/" "$ST/canned/$target.log"
    else echo "stub serve log for $target"; fi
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
# stub HTTP client: the engine on the port answers, or nothing does
set -uo pipefail
ST=${STUB_STATE:?}
out=''; url=''; wfmt=''; body=''
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out=$2; shift 2 ;;
    -m | -H) shift 2 ;;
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
window=$(cat "$ST/served_window" 2>/dev/null) || window=262144
code=200
knob() {  # the engine on the port is named in a knob file
  [ -n "$current" ] && [ "$up" = 1 ] && grep -q "^$current$" "$ST/$1" 2>/dev/null
}
fail=0
case "$url" in
  */v1/models)
    if [ -z "$model" ]; then fail=1; fi
    if [ "$up" = 1 ] && knob boot_fail; then fail=1; fi
    body=$(printf '{"object":"list","data":[{"id":"%s","max_model_len":%s}]}' "$model" "$window")
    ;;
  */v1/chat/completions)
    if [ -z "$model" ]; then fail=1
    # an empty body gets the server's own answer (the third host leg's
    # video_url_response.json, byte for byte)
    elif [ -z "$body" ]; then code=400; body='{"error":{"message":"Failed to parse the request body as JSON: EOF while parsing a value at line 1 column 0","type":"Bad Request","param":null,"code":400}}'
    elif knob gen_fail || { [ "$up" = 0 ] && [ -e "$ST/gen_fail_reference" ]; }; then
      body='{"choices":[{"message":{"content":"","reasoning_content":""}}],"usage":{"completion_tokens":0}}'
    elif [ "$up" = 1 ] && [ -e "$ST/served_templateless" ] && [ ! -e "$ST/served_template" ]; then
      # the stock server's own answer to a template-less tokenizer (the
      # third host leg's gemma image_url_response.json, byte for byte)
      code=400; body='{"error":{"message":"As of transformers v4.44, default chat template is no longer allowed, so you must provide a chat template if the tokenizer does not define one.","type":"BadRequestError","param":null,"code":400}}'
    # the non-text lane of the reference posture is judged as descriptions;
    # the knobs below are the answers that judgement exists for -- a loop,
    # two answers that are one text -- and the loop a base posture's
    # text-only control answers (the fourth host leg's shape, in ASCII)
    elif [[ "$body" == *'"image_url"'* ]]; then
      if [[ "$body" == *'"cache_salt"'* ]] && knob nontext_repeat_drift; then body='{"choices":[{"message":{"content":"A chart of a pipeline.","reasoning_content":""}}],"usage":{"completion_tokens":7}}'
      elif knob nontext_fail_image; then code=400; body='{"error":{"message":"The chat template is not set on this tokenizer; the server needs --chat-template.","type":"BadRequestError","param":null,"code":400}}'
      elif knob nontext_loop; then body='{"choices":[{"message":{"content":"thought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought X","reasoning_content":""},"finish_reason":"length"}],"usage":{"completion_tokens":128}}'
      else body='{"choices":[{"message":{"content":"A diagram of an attention block.","reasoning_content":""}}],"usage":{"completion_tokens":8}}'; fi
    elif [[ "$body" == *'"video_url"'* ]]; then
      if knob nontext_fail_video; then code=400; body='{"error":{"message":"The chat template is not set on this tokenizer; the server needs --chat-template.","type":"BadRequestError","param":null,"code":400}}'
      elif knob nontext_same; then body='{"choices":[{"message":{"content":"A diagram of an attention block.","reasoning_content":""}}],"usage":{"completion_tokens":8}}'
      else body='{"choices":[{"message":{"content":"A grey rectangle moving right.","reasoning_content":""}}],"usage":{"completion_tokens":7}}'; fi
    elif [[ "$body" == *'"response_format":{"type":"json_schema"'* || "$body" == *'"structured_outputs":{"regex"'* || "$body" == *'"structured_outputs":{"choice"'* ]]; then
      # the guided-output lane: a grammar constrains the answer, the compact
      # switch on the serve line compacts it; the knobs are the engine's own
      # failures, one file per boot of the stub engine
      if knob guided_http; then code=500; body='{"error":{"message":"grammar compile failed on the stub engine","type":"InternalServerError","param":null,"code":500}}'
      elif knob guided_length; then body='{"choices":[{"message":{"content":"{\"verdict\":\"yes\",\"tone\":\"for\"}"},"finish_reason":"length"}],"usage":{"completion_tokens":64}}'
      elif [[ "$body" == *'"response_format"'* ]] && knob guided_schema_bad; then
        if [ -e "$ST/served_so_compact" ]; then body='{"choices":[{"message":{"content":"{\"verdict\":\"maybe\",\"tone\":\"formal\"}"},"finish_reason":"stop"}],"usage":{"completion_tokens":9}}'
        else body='{"choices":[{"message":{"content":"{ \"verdict\": \"maybe\", \"tone\": \"formal\" }"},"finish_reason":"stop"}],"usage":{"completion_tokens":12}}'; fi
      elif [[ "$body" == *'"structured_outputs":{"regex"'* ]]; then
        if knob guided_regex_bad; then body='{"choices":[{"message":{"content":"The answer is 391."},"finish_reason":"stop"}],"usage":{"completion_tokens":8}}'
        else body='{"choices":[{"message":{"content":"{\"answer\": 391}"},"finish_reason":"stop"}],"usage":{"completion_tokens":12}}'; fi
      elif [[ "$body" == *'"structured_outputs":{"choice"'* ]]; then
        if knob guided_choice_bad; then body='{"choices":[{"message":{"content":"C++"},"finish_reason":"stop"}],"usage":{"completion_tokens":3}}'
        else body='{"choices":[{"message":{"content":"JavaScript"},"finish_reason":"stop"}],"usage":{"completion_tokens":4}}'; fi
      elif [ -e "$ST/served_so_compact" ] && ! knob guided_spaced; then body='{"choices":[{"message":{"content":"{\"verdict\":\"yes\",\"tone\":\"formal\"}"},"finish_reason":"stop"}],"usage":{"completion_tokens":9}}'
      else body='{"choices":[{"message":{"content":"{ \"verdict\": \"yes\", \"tone\": \"formal\" }"},"finish_reason":"stop"}],"usage":{"completion_tokens":12}}'; fi
    elif knob gen_reasoning; then
      body='{"choices":[{"message":{"content":null,"reasoning":"2, 3, 5 done."}}],"usage":{"completion_tokens":8}}'
    # the in-boot repeats of the D-35 runner, answered differently by face: a
    # salted greedy answer (the battery's gate reddens), a salted thinking
    # answer (the same gate, the stem named)
    elif [[ "$body" == *'"cache_salt"'* ]] && knob repeat_drift_thinking && [[ "$body" == *'"enable_thinking":true'* ]]; then
      body='{"choices":[{"message":{"content":"The third one is three.","reasoning":"the sequence, again"}}],"usage":{"completion_tokens":12}}'
    elif [[ "$body" == *'"cache_salt"'* ]] && knob repeat_drift; then
      body='{"choices":[{"message":{"content":"2, 3, 5 done, once more.","reasoning_content":""}}],"usage":{"completion_tokens":9}}'
    # the XP-09 ladder's c-pass thinking request: the knob refuses it alone
    # (the battery and the other three passes stay green -- the ladder's
    # gate is what the NEG_REPRO_REQUEST arm proves real)
    elif [[ "$body" == *'"cache_salt":"vllm-xpu-repro-c"'* ]] && [[ "$body" == *'"enable_thinking":true'* ]] && knob repro_fail; then
      code=500; body='{"error":{"message":"the stub engine refused the ladder request","type":"InternalServerError","param":null,"code":500}}'
    # the XP-10 seat arms' a2 probe: the knob refuses it alone (the four
    # other arms stay green -- the seat's gate is what NEG_SEAT_REQUEST
    # proves real)
    elif [[ "$body" == *'"cache_salt":"vllm-xpu-seat-a2"'* ]] && [[ "$body" == *'"enable_thinking":true'* ]] && knob seat_fail; then
      code=500; body='{"error":{"message":"the stub engine refused the seat request","type":"InternalServerError","param":null,"code":500}}'
    elif [[ "$body" == *'"seed"'* ]]; then
      if knob sampled_fail; then code=400; body='{"error":{"message":"seed is not supported on this engine","type":"BadRequestError","param":"seed","code":400}}'
      else body='{"choices":[{"message":{"content":"2, 3, 5 done.","reasoning_content":""}}],"usage":{"completion_tokens":8}}'; fi
    elif [[ "$body" == *'"enable_thinking":true'* ]]; then
      if knob thinking_empty; then body='{"choices":[{"message":{"content":"","reasoning":""}}],"usage":{"completion_tokens":0}}'
      else body='{"choices":[{"message":{"content":"The third one is 3.","reasoning":"the sequence"}}],"usage":{"completion_tokens":12}}'; fi
    elif knob control_loop; then body='{"choices":[{"message":{"content":"thought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought Xthought X","reasoning_content":""},"finish_reason":"length"}],"usage":{"completion_tokens":128}}'
    else body='{"choices":[{"message":{"content":"2, 3, 5 done.","reasoning_content":""}}],"usage":{"completion_tokens":8}}'; fi
    ;;
  */v1/completions)
    if [ -z "$model" ]; then fail=1
    elif knob gen_fail || { [ "$up" = 0 ] && [ -e "$ST/gen_fail_reference" ]; }; then
      body='{"choices":[{"text":""}],"usage":{"completion_tokens":0}}'
    elif [[ "$body" == *'"seed"'* ]] && knob sampled_fail; then
      code=400; body='{"error":{"message":"seed is not supported on this engine","type":"BadRequestError","param":"seed","code":400}}'
    elif [[ "$body" == *'"cache_salt"'* ]] && knob repeat_drift; then
      body='{"choices":[{"text":" Helsinki, again."}],"usage":{"completion_tokens":4}}'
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
if [ -n "$wfmt" ]; then printf '%s' "$code"; fi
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
  chmod +x "$BIN"/*
}

# The checkpoints: config.json, one weight shard, the tokenizer files.
mk_models() {
  local d
  for d in qwen3.8-27b qwen3.8-27b-fp8 qwen4-35b-a3b-fp8 gemma4-31b gemma4-31b-it; do
    mkdir -p "$MODELS/$d"
    printf '{"architectures":["StubForCausalLM"],"model_type":"stub"}\n' >"$MODELS/$d/config.json"
    printf 'stub\n' >"$MODELS/$d/model.safetensors"
    printf '{}\n' >"$MODELS/$d/tokenizer_config.json"
  done
  # the instruction-tuned release ships the canonical chat template file;
  # the base release ships none (the host-model census). The base Qwen
  # release ships one too -- the host's own listing of the checkpoint the
  # online-quantization postures serve.
  printf 'stub template\n' >"$MODELS/gemma4-31b-it/chat_template.jinja"
  printf 'stub template\n' >"$MODELS/qwen3.8-27b/chat_template.jinja"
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
  NO_IMAGE='' LEG_FILE='' POSTURES='' FACES='' NOREF=''
  BENCH_TIMEOUT=1800 RUNS=2 CHAIN=restore EXTRA_ENV=()
  rm -rf "$ST"
  mkdir -p "$ST"
  touch "$ST/reference_up"
  echo reference-stub >"$ST/reference_name"
  echo "$1" >"$ST/reference_model"
  echo '[    1.000000] stub kernel: the buffer at the preflight' >"$ST/dmesg_lines"
  local b
  for b in a b c; do
    canned_log "qwen3.8-27b-fp8_tp2_published-$b" "/models/qwen3.8-27b-fp8" True NONE auto mtp
    canned_log "qwen3.8-27b-fp8_tp2_target-$b" "/models/qwen3.8-27b-fp8" False PIECEWISE fp8 mtp
    canned_log "qwen4-35b-a3b-fp8_tp2_published-$b" "/models/qwen4-35b-a3b-fp8" False PIECEWISE auto none
    canned_log "qwen4-35b-a3b-fp8_tp2_target-$b" "/models/qwen4-35b-a3b-fp8" False PIECEWISE fp8 mtp
    canned_log "gemma-4-31b_tp2_published-$b" "/models/gemma4-31b" True NONE auto none
    canned_log "gemma-4-31b_tp2_target-$b" "/models/gemma4-31b" True NONE fp8 none
    canned_log "gemma-4-31b-it_tp2_published-$b" "/models/gemma4-31b-it" True NONE auto none
    # the online-quantization postures: the same engine line the target
    # posture prints, the weights axis alone -- the KV dtype the default
    # leaves, the method the serve argument names and the census reads from
    # the banked serve log at leg time
    canned_log "qwen3.8-27b_tp2_mxfp8_online-$b" "/models/qwen3.8-27b" False PIECEWISE auto mtp
    canned_log "qwen3.8-27b_tp2_mxfp4_online-$b" "/models/qwen3.8-27b" False PIECEWISE auto mtp
    # the MX-KV on-leg postures: the target posture's engine line with
    # the KV axis alone -- the dtype the lane's backend reports and
    # the boot-a census reads
    canned_log "qwen3.8-27b-fp8_tp2_target_mxfp8kv-$b" "/models/qwen3.8-27b-fp8" False PIECEWISE mxfp8 mtp
    canned_log "qwen3.8-27b-fp8_tp2_target_mxfp4kv-$b" "/models/qwen3.8-27b-fp8" False PIECEWISE mxfp4 mtp
    # the XP-09 seat-census measurement rows: the engine's config line
    # carries no head field, so the stub is the stock MX-KV form -- the
    # override's proof is the leg's own data (the grid census), never a
    # boot-time census line
    canned_log "qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32-$b" "/models/qwen3.8-27b-fp8" False PIECEWISE mxfp8 mtp
    canned_log "qwen3.8-27b-fp8_tp2_target_mxfp4kv_headf32-$b" "/models/qwen3.8-27b-fp8" False PIECEWISE mxfp4 mtp
    # the XP-18 measurement row: the qwen4 target's own engine line --
    # the knob rides the serve arguments, so the stub is the target
    # form; the knob's proof is the recorded arguments, never a
    # boot-time census line
    canned_log "qwen4-35b-a3b-fp8_tp2_target_dhq-$b" "/models/qwen4-35b-a3b-fp8" False PIECEWISE fp8 mtp
  done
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
    VLLM_TEST_XPU_BENCH_TIMEOUT="${BENCH_TIMEOUT:-1800}"
    VLLM_TEST_XPU_RUNS="${RUNS:-2}"
    VLLM_TEST_XPU_POSTURES="${POSTURES:-}"
    VLLM_TEST_XPU_FACES="${FACES:-}"
    VLLM_TEST_XPU_CHAIN="${CHAIN:-restore}")
  [ "${NO_IMAGE:-}" = 1 ] || env+=(VLLM_TEST_XPU_IMAGE=twin-image:stub)
  if [ "${NOREF:-}" = 1 ]; then
    # the no-reference posture (D-27): none of the three inputs reach the
    # runner; CHAIN only when the arm names it
    local stripped=() e
    for e in "${env[@]}"; do
      case "$e" in
        VLLM_TEST_XPU_REFERENCE_* | VLLM_TEST_XPU_RESTORE=*) ;;
        VLLM_TEST_XPU_CHAIN=*) [ -n "${NOREF_CHAIN:-}" ] && stripped+=("VLLM_TEST_XPU_CHAIN=$NOREF_CHAIN") ;;
        *) stripped+=("$e") ;;
      esac
    done
    env=("${stripped[@]}")
  fi
  env+=("${EXTRA_ENV[@]}" "$SCRIPT")
  # a copy written by redirection is executable on the MSYS substrate (a new
  # NTFS file maps to 755) and not on Linux (umask 022 -> 644: env: ...
  # Permission denied, exit 126); the twin sets the bit on its own copy here,
  # as the head does for its stubs -- the repo runner is 755 already, so this
  # never touches it
  [ -x "$SCRIPT" ] || chmod +x "$SCRIPT"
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

Q38P=qwen3.8-27b-fp8_tp2_published
Q38T=qwen3.8-27b-fp8_tp2_target
Q4P=qwen4-35b-a3b-fp8_tp2_published
Q4T=qwen4-35b-a3b-fp8_tp2_target
GMP=gemma-4-31b_tp2_published
GMT=gemma-4-31b_tp2_target
GMI=gemma-4-31b-it_tp2_published
Q38M8=qwen3.8-27b_tp2_mxfp8_online
Q38M4=qwen3.8-27b_tp2_mxfp4_online
Q38KV8=qwen3.8-27b-fp8_tp2_target_mxfp8kv
Q38KV4=qwen3.8-27b-fp8_tp2_target_mxfp4kv
Q38KV8H=qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32
Q38KV4H=qwen3.8-27b-fp8_tp2_target_mxfp4kv_headf32
Q4DHQ=qwen4-35b-a3b-fp8_tp2_target_dhq
NONE=NONE
PIECEWISE=PIECEWISE
# the defect copies derive from the bytes under test, --script's included
REPO_RUNNER=$SCRIPT

# The exact stdout of a green leg over the stubs: every verdict line, in the
# runner's order. Nothing a second run could print differently is on stdout;
# the timings, the container ids, and the logs are in the leg directory.
GREEN_EXPECTED=$(cat <<EOF
BENCH_CLIENT_OK
NONTEXT_ASSETS_OK
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
FACES battery nontext census guided bench
MODEL_qwen3.8-27b-fp8_OK
MODEL_qwen4-35b-a3b-fp8_OK
MODEL_gemma4-31b_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
QUIESCE_${Q38P}-a_OK
BOOT_${Q38P}-a_OK
BATTERY_REPEAT_${Q38P}-a greedy_same=9/9 differs=-
OUTPUT_BATTERY_${Q38P}-a_OK n_ok=17
NONTEXT_${Q38P}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${Q38P}-a image_same=1 video_same=1
POSTURE_FLAGS_${Q38P}-a_OK
ENGINE_CONFIG_${Q38P}-a version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=mtp:3
STRUCTURED_OUTPUTS_${Q38P}-a backend=auto disable_any_whitespace=False
STOP_${Q38P}-a_OK
QUIESCE_${Q38P}-c_OK
BOOT_${Q38P}-c_OK
GUIDED_JSON_${Q38P}-c_OK
GUIDED_REGEX_${Q38P}-c_OK
GUIDED_CHOICE_${Q38P}-c_OK
GUIDED_COMPACT_${Q38P}-c_OK
POSTURE_FLAGS_${Q38P}-c_OK
ENGINE_CONFIG_${Q38P}-c version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=mtp:3
STRUCTURED_OUTPUTS_${Q38P}-c backend=xgrammar disable_any_whitespace=True
STOP_${Q38P}-c_OK
QUIESCE_${Q38P}-b_OK
BOOT_${Q38P}-b_OK
RATES_${Q38P}-b_OK n_ok=8
RATE_${Q38P}_solo mean_tok_s=20 runs=2
RATE_${Q38P}_agg mean_tok_s=102.4 runs=2
RATE_${Q38P}_prefill8k mean_tok_s=1000 runs=2
RATE_${Q38P}_prefill32k mean_tok_s=1000 runs=2
STOP_${Q38P}-b_OK
QUIESCE_${Q38T}-a_OK
BOOT_${Q38T}-a_OK
BATTERY_REPEAT_${Q38T}-a greedy_same=9/9 differs=-
OUTPUT_BATTERY_${Q38T}-a_OK n_ok=17
NONTEXT_${Q38T}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${Q38T}-a image_same=1 video_same=1
POSTURE_FLAGS_${Q38T}-a_OK
ENGINE_CONFIG_${Q38T}-a version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=mtp:3
STRUCTURED_OUTPUTS_${Q38T}-a backend=auto disable_any_whitespace=False
STOP_${Q38T}-a_OK
QUIESCE_${Q38T}-c_OK
BOOT_${Q38T}-c_OK
GUIDED_JSON_${Q38T}-c_OK
GUIDED_REGEX_${Q38T}-c_OK
GUIDED_CHOICE_${Q38T}-c_OK
GUIDED_COMPACT_${Q38T}-c_OK
POSTURE_FLAGS_${Q38T}-c_OK
ENGINE_CONFIG_${Q38T}-c version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=mtp:3
STRUCTURED_OUTPUTS_${Q38T}-c backend=xgrammar disable_any_whitespace=True
STOP_${Q38T}-c_OK
QUIESCE_${Q38T}-b_OK
BOOT_${Q38T}-b_OK
RATES_${Q38T}-b_OK n_ok=8
RATE_${Q38T}_solo mean_tok_s=20 runs=2
RATE_${Q38T}_agg mean_tok_s=102.4 runs=2
RATE_${Q38T}_prefill8k mean_tok_s=1000 runs=2
RATE_${Q38T}_prefill32k mean_tok_s=1000 runs=2
STOP_${Q38T}-b_OK
QUIESCE_${Q4P}-a_OK
BOOT_${Q4P}-a_OK
BATTERY_REPEAT_${Q4P}-a greedy_same=9/9 differs=-
OUTPUT_BATTERY_${Q4P}-a_OK n_ok=17
NONTEXT_${Q4P}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${Q4P}-a image_same=1 video_same=1
POSTURE_FLAGS_${Q4P}-a_OK
ENGINE_CONFIG_${Q4P}-a version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=none
STRUCTURED_OUTPUTS_${Q4P}-a backend=auto disable_any_whitespace=False
STOP_${Q4P}-a_OK
QUIESCE_${Q4P}-c_OK
BOOT_${Q4P}-c_OK
GUIDED_JSON_${Q4P}-c_OK
GUIDED_REGEX_${Q4P}-c_OK
GUIDED_CHOICE_${Q4P}-c_OK
GUIDED_COMPACT_${Q4P}-c_OK
POSTURE_FLAGS_${Q4P}-c_OK
ENGINE_CONFIG_${Q4P}-c version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=none
STRUCTURED_OUTPUTS_${Q4P}-c backend=xgrammar disable_any_whitespace=True
STOP_${Q4P}-c_OK
QUIESCE_${Q4P}-b_OK
BOOT_${Q4P}-b_OK
RATES_${Q4P}-b_OK n_ok=8
RATE_${Q4P}_solo mean_tok_s=20 runs=2
RATE_${Q4P}_agg mean_tok_s=102.4 runs=2
RATE_${Q4P}_prefill8k mean_tok_s=1000 runs=2
RATE_${Q4P}_prefill32k mean_tok_s=1000 runs=2
STOP_${Q4P}-b_OK
QUIESCE_${Q4T}-a_OK
BOOT_${Q4T}-a_OK
BATTERY_REPEAT_${Q4T}-a greedy_same=9/9 differs=-
OUTPUT_BATTERY_${Q4T}-a_OK n_ok=17
NONTEXT_${Q4T}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${Q4T}-a image_same=1 video_same=1
POSTURE_FLAGS_${Q4T}-a_OK
ENGINE_CONFIG_${Q4T}-a version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=mtp:3
STRUCTURED_OUTPUTS_${Q4T}-a backend=auto disable_any_whitespace=False
STOP_${Q4T}-a_OK
QUIESCE_${Q4T}-c_OK
BOOT_${Q4T}-c_OK
GUIDED_JSON_${Q4T}-c_OK
GUIDED_REGEX_${Q4T}-c_OK
GUIDED_CHOICE_${Q4T}-c_OK
GUIDED_COMPACT_${Q4T}-c_OK
POSTURE_FLAGS_${Q4T}-c_OK
ENGINE_CONFIG_${Q4T}-c version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=mtp:3
STRUCTURED_OUTPUTS_${Q4T}-c backend=xgrammar disable_any_whitespace=True
STOP_${Q4T}-c_OK
QUIESCE_${Q4T}-b_OK
BOOT_${Q4T}-b_OK
RATES_${Q4T}-b_OK n_ok=8
RATE_${Q4T}_solo mean_tok_s=20 runs=2
RATE_${Q4T}_agg mean_tok_s=102.4 runs=2
RATE_${Q4T}_prefill8k mean_tok_s=1000 runs=2
RATE_${Q4T}_prefill32k mean_tok_s=1000 runs=2
STOP_${Q4T}-b_OK
QUIESCE_${GMP}-a_OK
BOOT_${GMP}-a_OK
BATTERY_REPEAT_${GMP}-a greedy_same=8/8 differs=-
OUTPUT_BATTERY_${GMP}-a_OK n_ok=16
NONTEXT_${GMP}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${GMP}-a image_same=1 video_same=1
POSTURE_FLAGS_${GMP}-a_OK
ENGINE_CONFIG_${GMP}-a version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=none
STRUCTURED_OUTPUTS_${GMP}-a backend=auto disable_any_whitespace=False
STOP_${GMP}-a_OK
QUIESCE_${GMP}-c_OK
BOOT_${GMP}-c_OK
GUIDED_JSON_${GMP}-c_OK
GUIDED_REGEX_${GMP}-c_OK
GUIDED_CHOICE_${GMP}-c_OK
GUIDED_COMPACT_${GMP}-c_OK
POSTURE_FLAGS_${GMP}-c_OK
ENGINE_CONFIG_${GMP}-c version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=none
STRUCTURED_OUTPUTS_${GMP}-c backend=xgrammar disable_any_whitespace=True
STOP_${GMP}-c_OK
QUIESCE_${GMP}-b_OK
BOOT_${GMP}-b_OK
RATES_${GMP}-b_OK n_ok=8
RATE_${GMP}_solo mean_tok_s=20 runs=2
RATE_${GMP}_agg mean_tok_s=102.4 runs=2
RATE_${GMP}_prefill8k mean_tok_s=1000 runs=2
RATE_${GMP}_prefill32k mean_tok_s=1000 runs=2
STOP_${GMP}-b_OK
QUIESCE_${GMT}-a_OK
BOOT_${GMT}-a_OK
BATTERY_REPEAT_${GMT}-a greedy_same=8/8 differs=-
OUTPUT_BATTERY_${GMT}-a_OK n_ok=16
NONTEXT_${GMT}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${GMT}-a image_same=1 video_same=1
POSTURE_FLAGS_${GMT}-a_OK
ENGINE_CONFIG_${GMT}-a version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=none
STRUCTURED_OUTPUTS_${GMT}-a backend=auto disable_any_whitespace=False
STOP_${GMT}-a_OK
QUIESCE_${GMT}-c_OK
BOOT_${GMT}-c_OK
GUIDED_JSON_${GMT}-c_OK
GUIDED_REGEX_${GMT}-c_OK
GUIDED_CHOICE_${GMT}-c_OK
GUIDED_COMPACT_${GMT}-c_OK
POSTURE_FLAGS_${GMT}-c_OK
ENGINE_CONFIG_${GMT}-c version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=none
STRUCTURED_OUTPUTS_${GMT}-c backend=xgrammar disable_any_whitespace=True
STOP_${GMT}-c_OK
QUIESCE_${GMT}-b_OK
BOOT_${GMT}-b_OK
RATES_${GMT}-b_OK n_ok=8
RATE_${GMT}_solo mean_tok_s=20 runs=2
RATE_${GMT}_agg mean_tok_s=102.4 runs=2
RATE_${GMT}_prefill8k mean_tok_s=1000 runs=2
RATE_${GMT}_prefill32k mean_tok_s=1000 runs=2
STOP_${GMT}-b_OK
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
KERNEL_RINGS dropped reason=clean
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=121 fail=0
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
  # as data to --env: not a read of the shell's own. IFS is set aside with
  # the reason: the shell reads it itself, in every word split and every
  # read, with no $IFS anywhere to count -- the D-35 face selector's
  # `IFS=, read -r -a` is both the assignment and the read -- so the
  # census cannot see such a read. Comments are dropped first: a mention
  # in a comment is not a read.
  local text name total assigned envonly
  text=$(sed -E 's/#.*$//' "$1")
  for name in $(printf '%s\n' "$text" | grep -o -E '(^|[^A-Za-z0-9_])[A-Z][A-Z0-9_]*=' \
      | sed -E 's/^[^A-Z]*//' | tr -d '=' | sort -u); do
    case "$name" in IFS) continue ;; esac
    total=$(printf '%s\n' "$text" | grep -o -w -- "$name" | wc -l)
    assigned=$(printf '%s\n' "$text" | grep -o -E "(^|[^A-Za-z0-9_])${name}=" | wc -l)
    envonly=$(printf '%s\n' "$text" | grep -E '^[[:space:]]*P_ENV=\(' | grep -o -E "(^|[^A-Za-z0-9_])${name}=" | wc -l)
    if [ "$total" -le "$assigned" ] && [ "$envonly" -ne "$assigned" ]; then printf '%s\n' "$name"; fi
  done
}

flag_sync() {  # flag_sync <runner>: the client flags bench_cell passes that BENCH_FLAGS lacks
  # The preflight's flag list is a second copy of bench_cell's command: this
  # reads the function's own --words (the container runtime's five aside, the
  # one the array appends included) and names every one the list does not
  # carry. The list may carry more. The range is the function's body: a range
  # from the command's first line restarts at the detached run further down
  # and, with no second end, reads to the end of the file.
  sed -n '/^bench_cell() {/,/^}/p' "$1" \
    | grep -o -E -- '--[a-z][a-z-]*' | sort -u \
    | grep -v -x -E -- '--(rm|name|network|volume|entrypoint)' \
    | while read -r f; do
        sed -n '/^BENCH_FLAGS=(/,/^)/p' "$1" | grep -q -E "(^| )${f}( |\$)" || printf '%s\n' "$f"
      done
}

embed_census() {  # embed_census <runner>: the names the embedded programs import from this tree and the tag lacks
  # The second host leg refused on a generator that imported a class the tag
  # never had: no stub runs an embedded program, so a wrong name can only be
  # read. Every `from <a module of this tree> import <name>` line of the
  # programs (a *_PROGRAM='...' literal) is checked against the checkout,
  # whose vllm/ is the tag's: the name is a submodule's or a subpackage's
  # file, or the module's file binds it (a class, a function, an assignment,
  # a re-export). Names that fail are printed one per line, module.name.
  local mod name dir file found
  while read -r mod name; do
    dir=${mod//.//}; file=$dir.py; found=
    [ -f "$file" ] || { [ -f "$dir/__init__.py" ] && file=$dir/__init__.py; }
    if [ -f "$dir/$name.py" ] || [ -f "$dir/$name/__init__.py" ]; then found=1
    elif [ -n "$file" ] && grep -q -E "^(class|def) $name([^A-Za-z0-9_]|$)|^${name}[[:space:]]*=|^from [A-Za-z0-9_.]+ import .*(^|[^A-Za-z0-9_])$name([^A-Za-z0-9_]|$)" "$file" 2>/dev/null; then found=2
    fi
    [ -n "$found" ] || printf '%s.%s\n' "$mod" "$name"
  done < <(sed -n "/^[A-Z_]*_PROGRAM='/,/^'/p" "$1" | grep -o -E '^[[:space:]]*from (vllm[A-Za-z0-9_.]*) import [A-Za-z0-9_]+' | awk '{print $2, $4}')
}
echo "== POS_GREEN: the whole runner, clean"
mk_state reference-model
run green
expect_exact POS_GREEN 0 "$GREEN_EXPECTED"
expect POS_GREEN_STATE 0 '@reference_up' "@!container.$Q38P-a" "@!container.$Q38P-c" "@!container.$GMT-b"
# every engine's container line (three boots per posture) mounts the model root
# read-only at /models, the path the engine serves from (the second host
# launch's defect)
n_mounted=$(grep -l -F -- "--volume $MODELS:/models:ro" "$LEG"/*/a/docker_run.txt "$LEG"/*/b/docker_run.txt "$LEG"/*/c/docker_run.txt 2>/dev/null | wc -l)
if [ "$n_mounted" -eq 18 ]; then
  echo "POS_GREEN_MOUNT: _OK"
  ok=$((ok + 1))
else
  echo "POS_GREEN_MOUNT: FAIL -- $n_mounted of 18 engine container lines carry the model mount"
  bad=$((bad + 1))
fi

# every posture is served with the arguments its name claims -- the
# checkpoint, the XPU override, the recipe's levers, the fork's target
# posture -- recorded one argument per line in its directory; no graph
# posture carries the eager override, no posture without MTP the
# speculative flag (a posture that silently lost an argument would boot
# green over these stubs and red on the hardware); and the benchmark client
# carries --trust-remote-code exactly where the posture does
pos_args_census() {  # pos_args_census <leg directory>: every FAIL line of the argument census; status 0 when there is none
  local LEG=$1
  pos_args_ok=1
  while read -r name wanted; do
    for a in $wanted; do
      if ! grep -qxF -- "$a" "$LEG/$name/posture.txt" 2>/dev/null; then
        echo "POS_GREEN_ARGS: FAIL -- $name is served without: $a"
        pos_args_ok=0
      fi
    done
  done <<EOF
$Q38P model=/models/qwen3.8-27b-fp8 --enforce-eager --max-model-len --speculative-config {"method":"mtp","num_speculative_tokens":3}
$Q38T model=/models/qwen3.8-27b-fp8 --max-model-len --max-num-seqs --kv-cache-dtype kv_cache_dtype_expected=fp8
$Q4P model=/models/qwen4-35b-a3b-fp8 --trust-remote-code --enable-prefix-caching --max-model-len speculative_expected=none
$Q4T model=/models/qwen4-35b-a3b-fp8 --gpu-memory-utilization --max-num-seqs --kv-cache-dtype {"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}
$GMP model=/models/gemma4-31b --quantization 5120 --max-model-len
$GMT model=/models/gemma4-31b --kv-cache-dtype fp8 kv_cache_dtype_expected=fp8
EOF
  for name in $Q38T $Q4P $Q4T; do
    if grep -qxF -- --enforce-eager "$LEG/$name/posture.txt" 2>/dev/null; then
      echo "POS_GREEN_ARGS: FAIL -- $name is served with --enforce-eager"
      pos_args_ok=0
    fi
  done
  for name in $Q4P $GMP $GMT; do
    if grep -qxF -- --speculative-config "$LEG/$name/posture.txt" 2>/dev/null; then
      echo "POS_GREEN_ARGS: FAIL -- $name is served with --speculative-config"
      pos_args_ok=0
    fi
  done
  # the XP-18 drift-catch: the stock qwen4 target row must stay without
  # the draft-head knob (a stock row that gained it would boot green over
  # these stubs and measure the wrong posture on the hardware)
  if grep -qF -- 'draft_lm_head_quantization' "$LEG/$Q4T/posture.txt" 2>/dev/null; then
    echo "POS_GREEN_ARGS: FAIL -- $Q4T is served with the draft-head knob"
    pos_args_ok=0
  fi
  for name in $Q4P $Q4T $GMP $GMT; do
    n_trc=$(grep -l -F -- '--trust-remote-code' "$LEG/$name/b/bench/"*_cmd.txt 2>/dev/null | wc -l)
    if [ "$n_trc" -ne 8 ]; then
      echo "POS_GREEN_ARGS: FAIL -- $name's client carries --trust-remote-code in $n_trc of 8 runs"
      pos_args_ok=0
    fi
  done
  for name in $Q38P $Q38T; do
    n_trc=$(grep -l -F -- '--trust-remote-code' "$LEG/$name/b/bench/"*_cmd.txt 2>/dev/null | wc -l)
    if [ "$n_trc" -ne 0 ]; then
      echo "POS_GREEN_ARGS: FAIL -- $name's client carries --trust-remote-code in $n_trc runs"
      pos_args_ok=0
    fi
  done
  [ "$pos_args_ok" = 1 ]
}
if pos_args_census "$LEG"; then
  echo "POS_GREEN_ARGS: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

# every run of the client asks for exact lengths, greedy sampling, the salted
# warmup, and the detailed result (the measurement rules)
n_cmd=0 n_cmd_ok=0
for f in "$LEG"/*/b/bench/*_cmd.txt; do
  n_cmd=$((n_cmd + 1))
  if grep -q -F -- ' --random-range-ratio 0.0 ' "$f" && grep -q -F -- ' --temperature 0 ' "$f" \
    && grep -q -F -- ' --num-warmups 1 ' "$f" && grep -q -F -- ' --save-detailed ' "$f" \
    && grep -q -F -- ' --backend openai ' "$f" && grep -q -F -- ' --endpoint /v1/completions ' "$f"; then
    n_cmd_ok=$((n_cmd_ok + 1))
  fi
done
if [ "$n_cmd" -eq 48 ] && [ "$n_cmd_ok" -eq 48 ]; then
  echo "POS_GREEN_CLIENT: _OK"
  ok=$((ok + 1))
else
  echo "POS_GREEN_CLIENT: FAIL -- $n_cmd_ok of $n_cmd client lines carry the measurement flags"
  bad=$((bad + 1))
fi

# the sampled face's sampling parameters, read from the requests the runner
# wrote: the count of a posture's eight sampled requests at its card's own
# recipe -- the Qwen cards' non-thinking recipe on the Qwen postures, the
# gemma card's on the gemma postures; recipe_census prints one FAIL line per
# posture that is not at eight
recipe_count() {  # recipe_count <posture> <qwen|gemma>: the posture's sampled requests at the recipe
  local n
  case "$2" in
    qwen) n=$(jq -s 'map(select(.temperature == 0.7 and .top_p == 0.8 and .top_k == 20 and .presence_penalty == 1.5)) | length' "$LEG/$1/a/battery/"*_sampled_request.json 2>/dev/null) ;;
    gemma) n=$(jq -s 'map(select(.temperature == 1 and .top_p == 0.95 and .top_k == 64 and .presence_penalty == null)) | length' "$LEG/$1/a/battery/"*_sampled_request.json 2>/dev/null) ;;
  esac
  echo "${n:-0}"
}
recipe_census() {  # every FAIL line of the recipe census; nothing when every posture is at its recipe
  local name
  for name in $Q38P $Q38T $Q4P $Q4T; do
    n=$(recipe_count "$name" qwen)
    [ "$n" -eq 8 ] || echo "POS_GREEN_RECIPE: FAIL -- $name sampled requests at the Qwen card's non-thinking recipe: $n, expected 8"
  done
  for name in $GMP $GMT; do
    n=$(recipe_count "$name" gemma)
    [ "$n" -eq 8 ] || echo "POS_GREEN_RECIPE: FAIL -- $name sampled requests at the gemma card's recipe: $n, expected 8"
  done
}

# the leg directory holds what the bank will hold: every response of the
# battery under its checksum, the sampled face's per-prompt seeds, one
# thinking request on the chat kinds and none on gemma, the non-text lane's
# data URLs, the client's results and rate lines, the per-boot census
files_ok=1
check_n() {  # check_n <label> <want> <count>
  if [ "$3" -ne "$2" ]; then
    echo "POS_GREEN_FILES: FAIL -- $1: $3, expected $2"
    files_ok=0
  fi
}
check_n "qwen4 target battery responses" 17 "$(find "$LEG/$Q4T/a/battery" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
check_n "qwen4 target response checksums" 17 "$(wc -l <"$LEG/$Q4T/a/battery/SHA256RESPONSES")"
check_n "qwen4 target sampled requests with a seed" 8 "$(grep -l '"seed":10' "$LEG/$Q4T/a/battery/"*_sampled_request.json 2>/dev/null | wc -l)"
check_n "qwen4 target thinking requests" 1 "$(find "$LEG/$Q4T/a/battery" -maxdepth 1 -name '*_thinking_request.json' 2>/dev/null | wc -l)"
check_n "qwen4 target non-text responses" 2 "$(find "$LEG/$Q4T/a/nontext" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
check_n "qwen4 target guided responses" 3 "$(find "$LEG/$Q4T/c/guided" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
grep -qx 'structured_outputs_backend=xgrammar' "$LEG/$Q4T/c/config_census.txt" || { echo "POS_GREEN_FILES: FAIL -- the qwen4 target guided census names no xgrammar"; files_ok=0; }
grep -qx 'disable_any_whitespace=True' "$LEG/$Q4T/c/config_census.txt" || { echo "POS_GREEN_FILES: FAIL -- the qwen4 target guided census names no compact switch"; files_ok=0; }
grep -qx 'structured_outputs_backend=auto' "$LEG/$Q4T/a/config_census.txt" || { echo "POS_GREEN_FILES: FAIL -- the qwen4 target stock census names no auto backend"; files_ok=0; }
check_n "gemma published battery responses" 16 "$(find "$LEG/$GMP/a/battery" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
check_n "gemma published thinking requests" 0 "$(find "$LEG/$GMP/a/battery" -maxdepth 1 -name '*_thinking_request.json' 2>/dev/null | wc -l)"
check_n "qwen4 target client results" 8 "$(find "$LEG/$Q4T/b/bench" -maxdepth 1 -name '*.json' 2>/dev/null | wc -l)"
check_n "qwen4 target green rate lines" 8 "$(grep -c ' rate=' "$LEG/$Q4T/b/bench/rates.txt")"
check_n "qwen4 target means" 4 "$(wc -l <"$LEG/$Q4T/b/bench/means.txt")"
check_n "non-text asset checksums" 2 "$(wc -l <"$LEG/preflight/nontext_assets_sha256.txt")"
# the D-35 in-boot repeats: salted, under their own stems, the first pass
# untouched; the content hashes are the hash of the answer's text, finish
# reason and completion tokens, from the stub's own answers
check_n "qwen4 target battery content hashes" 17 "$(wc -l <"$LEG/$Q4T/a/battery/SHA256CONTENT")"
check_n "qwen4 target repeat responses" 9 "$(find "$LEG/$Q4T/a/battery_repeat" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
check_n "qwen4 target repeat content hashes" 9 "$(wc -l <"$LEG/$Q4T/a/battery_repeat/SHA256CONTENT")"
check_n "qwen4 target repeat requests carrying the salt" 9 "$(grep -l -F -- '"cache_salt":"vllm-test-xpu-repeat-2"' "$LEG/$Q4T/a/battery_repeat/"*_request.json 2>/dev/null | wc -l)"
check_n "qwen4 target first-pass requests carrying a salt" 0 "$(grep -l -F -- 'cache_salt' "$LEG/$Q4T/a/battery/"*_request.json 2>/dev/null | wc -l)"
check_n "qwen4 target repeat without a sampled face" 0 "$(find "$LEG/$Q4T/a/battery_repeat" -maxdepth 1 -name '*_sampled_*' 2>/dev/null | wc -l)"
check_n "qwen4 target non-text repeat responses" 2 "$(find "$LEG/$Q4T/a/nontext_repeat" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
check_n "qwen4 target non-text repeat requests carrying the salt" 2 "$(grep -l -F -- 'cache_salt' "$LEG/$Q4T/a/nontext_repeat/"*_request.json 2>/dev/null | wc -l)"
check_n "qwen4 target non-text first-pass requests carrying a salt" 0 "$(grep -l -F -- 'cache_salt' "$LEG/$Q4T/a/nontext/"*_request.json 2>/dev/null | wc -l)"
check_n "gemma published repeat responses" 8 "$(find "$LEG/$GMP/a/battery_repeat" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
content_h=$(printf '2, 3, 5 done.\nnone\n8\n' | sha256sum | cut -d' ' -f1)
grep -qxF "$content_h  ./prompt00_greedy_response.json" "$LEG/$Q4T/a/battery/SHA256CONTENT" || { echo "POS_GREEN_FILES: FAIL -- the greedy answer's content hash is not the hash of its text, finish reason and tokens"; files_ok=0; }
grep -qxF "$content_h  ./prompt00_greedy_response.json" "$LEG/$Q4T/a/battery_repeat/SHA256CONTENT" || { echo "POS_GREEN_FILES: FAIL -- the repeat's greedy content hash differs from the first pass's"; files_ok=0; }
content_h=$(printf 'The third one is 3.the sequence\nnone\n12\n' | sha256sum | cut -d' ' -f1)
grep -qxF "$content_h  ./prompt03_thinking_response.json" "$LEG/$Q4T/a/battery/SHA256CONTENT" || { echo "POS_GREEN_FILES: FAIL -- the chat filter does not read content, reasoning and reasoning_content in that order"; files_ok=0; }
content_h=$(printf ' Helsinki.\nnone\n3\n' | sha256sum | cut -d' ' -f1)
grep -qxF "$content_h  ./prompt00_greedy_response.json" "$LEG/$GMP/a/battery/SHA256CONTENT" || { echo "POS_GREEN_FILES: FAIL -- the completions filter does not read text"; files_ok=0; }
content_h=$(printf 'A diagram of an attention block.\nnone\n8\n' | sha256sum | cut -d' ' -f1)
grep -qxF "$content_h  ./image_url_response.json" "$LEG/$Q4T/a/nontext/SHA256CONTENT" || { echo "POS_GREEN_FILES: FAIL -- the non-text content hash is not the hash of the description"; files_ok=0; }
grep -qxF "$content_h  ./image_url_response.json" "$LEG/$Q4T/a/nontext_repeat/SHA256CONTENT" || { echo "POS_GREEN_FILES: FAIL -- the non-text repeat's content hash differs from the first pass's"; files_ok=0; }
grep -q '"image_url":{"url":"data:image/png;base64,' "$LEG/$Q4T/a/nontext/image_url_request.json" || { echo "POS_GREEN_FILES: FAIL -- the image request carries no PNG data URL"; files_ok=0; }
grep -q '"video_url":{"url":"data:video/mp4;base64,' "$LEG/$Q4T/a/nontext/video_url_request.json" || { echo "POS_GREEN_FILES: FAIL -- the video request carries no MP4 data URL"; files_ok=0; }
# the whole asset is in each request: the data URL decodes to the asset the
# leg generated, byte for byte (the stubs emit the real sizes; a nine-byte
# stub hid the 128 KiB limit one argument meets)
# The decoder's own status is masked: a native jq ends a raw line with CRLF,
# which the decoder rejects after decoding, and the twin runs under pipefail.
asset_whole() {  # asset_whole <request> <data URL prefix> <asset>: status 0 when the request's data URL decodes to the asset
  local decoded=$WORK/asset_decoded.bin
  jq -r --arg p "$2" '[.. | objects | .url? // empty | select(startswith($p))] | .[0] | .[($p | length):]' "$1" 2>/dev/null | tr -d '\r\n' | base64 -d >"$decoded" 2>/dev/null || true
  cmp -s "$decoded" "$3"
}
asset_whole "$LEG/$Q4T/a/nontext/image_url_request.json" 'data:image/png;base64,' "$LEG/preflight/nontext_image.png" || { echo "POS_GREEN_FILES: FAIL -- the image request's data URL does not decode to the asset"; files_ok=0; }
asset_whole "$LEG/$Q4T/a/nontext/video_url_request.json" 'data:video/mp4;base64,' "$LEG/preflight/nontext_video.mp4" || { echo "POS_GREEN_FILES: FAIL -- the video request's data URL does not decode to the asset"; files_ok=0; }
# the asset precedes the text in every non-text request (the Gemma 4 model
# card's documented order); the pin is proven both ways by POS_MEDIA_FIRST
media_first() {  # media_first <request> <part>: status 0 when the part is content[0] and the text content[1]
  [ "$(jq -r '[.messages[0].content[].type] | join(",")' "$1" 2>/dev/null | tr -d '\r')" = "$2,text" ]
}
media_first "$LEG/$Q4T/a/nontext/image_url_request.json" image_url || { echo "POS_GREEN_FILES: FAIL -- the image request does not lead with the asset"; files_ok=0; }
media_first "$LEG/$Q4T/a/nontext/video_url_request.json" video_url || { echo "POS_GREEN_FILES: FAIL -- the video request does not lead with the asset"; files_ok=0; }
# the shape of every non-text answer is recorded; the text-only control
# rides the postures that pass a chat template (the gemma postures) and
# no other
check_n "qwen4 target non-text shape lines" 2 "$(wc -l <"$LEG/$Q4T/a/nontext/answers.txt")"
check_n "gemma published non-text shape lines" 3 "$(wc -l <"$LEG/$GMP/a/nontext/answers.txt")"
check_n "gemma target non-text shape lines" 3 "$(wc -l <"$LEG/$GMT/a/nontext/answers.txt")"
for name in $Q38P $Q38T $Q4P $Q4T; do
  if [ -e "$LEG/$name/a/nontext/control.txt" ]; then echo "POS_GREEN_FILES: FAIL -- $name took the text-only control"; files_ok=0; fi
done
for name in $GMP $GMT; do
  for shape in 'image chars=32 period=32 loop=0 tokens=8 finish=none' 'video chars=30 period=30 loop=0 tokens=7 finish=none' \
    'control chars=13 period=13 loop=0 tokens=8 finish=none'; do
    grep -qxF -- "$shape" "$LEG/$name/a/nontext/answers.txt" || { echo "POS_GREEN_FILES: FAIL -- $name's answers.txt lacks: $shape"; files_ok=0; }
  done
  # the control's own file is the shape without the line's prefix (the
  # runner joins the prefix at answers.txt)
  grep -qxF -- 'chars=13 period=13 loop=0 tokens=8 finish=none' "$LEG/$name/a/nontext/control.txt" || { echo "POS_GREEN_FILES: FAIL -- $name's control.txt differs"; files_ok=0; }
done
grep -qx 'speculative=mtp:3' "$LEG/$Q4T/a/config_census.txt" || { echo "POS_GREEN_FILES: FAIL -- the qwen4 target census names no mtp:3"; files_ok=0; }
grep -qx 'kv_cache_dtype=fp8' "$LEG/$GMT/a/config_census.txt" || { echo "POS_GREEN_FILES: FAIL -- the gemma target census names no fp8"; files_ok=0; }
grep -q '"max_model_len":262144' "$LEG/$Q4T/b/identity.json" || { echo "POS_GREEN_FILES: FAIL -- the identity carries no window"; files_ok=0; }
grep -q -F -- '--publish 8000:8000' "$LEG/$Q4T/b/docker_run.txt" || { echo "POS_GREEN_FILES: FAIL -- the engine line publishes no port"; files_ok=0; }
# a clean leg drops both whole kernel rings and keeps the window alone (the
# rings' hex-named interfaces are not bankable); the kept rings of a leg
# that is not clean are NEG_KERNEL_RINGS'
if [ -e "$LEG/preflight/dmesg_before.txt" ] || [ -e "$LEG/close/dmesg_after.txt" ]; then echo "POS_GREEN_FILES: FAIL -- a clean leg kept a whole kernel ring"; files_ok=0; fi
check_n "the leg's kernel window" 0 "$(grep -c '' "$LEG/close/kernel_events.txt")"
if [ "$files_ok" = 1 ]; then
  echo "POS_GREEN_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

# the structured-outputs configuration rides every guided boot's container
# line -- the compact xgrammar form, as bash quotes it on the line -- and
# no other boot's; the stock postures record the stock defaults
so_ok=1
for name in $Q38P $Q38T $Q4P $Q4T $GMP $GMT; do
  grep -q -F -- '--structured-outputs-config \{\"backend\":\"xgrammar\"\,\"disable_any_whitespace\":true\}' "$LEG/$name/c/docker_run.txt" 2>/dev/null \
    || { echo "POS_GREEN_SO_FLAG: FAIL -- $name's guided boot names no structured-outputs configuration"; so_ok=0; }
  for b in a b; do
    if grep -q -F -- '--structured-outputs-config' "$LEG/$name/$b/docker_run.txt" 2>/dev/null; then
      echo "POS_GREEN_SO_FLAG: FAIL -- $name's $b boot carries the structured-outputs flag"
      so_ok=0
    fi
  done
  grep -qxF 'structured_outputs_backend_expected=auto' "$LEG/$name/posture.txt" 2>/dev/null \
    || { echo "POS_GREEN_SO_FLAG: FAIL -- $name's posture records no stock backend"; so_ok=0; }
done
if [ "$so_ok" = 1 ]; then
  echo "POS_GREEN_SO_FLAG: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

# the sampled face's sampling parameters: each posture's eight sampled
# requests carry its card's own recipe -- the four Qwen postures the Qwen
# cards' non-thinking recipe, the two gemma postures the gemma card's --
# read from the requests the runner wrote, so the proof is end to end
recipe_out=$(recipe_census)
if [ -z "$recipe_out" ]; then
  echo "POS_GREEN_RECIPE: _OK"
  ok=$((ok + 1))
else
  echo "$recipe_out"
  bad=$((bad + 1))
fi

echo "== POS_MEDIA_FIRST: the asset-order pin, proven both ways"
# the pin greens the green leg's own requests and reds the text-first form
# the third host leg ran, crafted here from the leg's own request
if media_first "$LEG/$Q4T/a/nontext/image_url_request.json" image_url \
  && media_first "$LEG/$Q4T/a/nontext/video_url_request.json" video_url \
  && jq '.messages[0].content = [.messages[0].content[1], .messages[0].content[0]]' "$LEG/$Q4T/a/nontext/image_url_request.json" >"$WORK/text_first_request.json" 2>/dev/null \
  && ! media_first "$WORK/text_first_request.json" image_url; then
  echo "POS_MEDIA_FIRST: _OK"
  ok=$((ok + 1))
else
  echo "POS_MEDIA_FIRST: FAIL -- the pin does not separate the two orders"
  bad=$((bad + 1))
fi

echo "== POS_DETERMINISTIC: a second run, the same bytes"
mk_state reference-model
run green_again
expect_exact POS_DETERMINISTIC 0 "$GREEN_EXPECTED"

echo "== POS_ENGINE_ENV: the extra engine environment reaches every boot and the record"
# The on/off pair's ON leg: two extra entries reach every boot's container
# line (--env, after the posture's own) and the posture's own record, in the
# order given. One posture, so the census reads three boot lines and one
# record. The runner itself stays green: the knob is data to --env.
engine_env_census() {  # engine_env_census <leg directory> <posture>: 0 when the three boots and the record carry both entries
  local LEG=$1 name=$2 b tail expected
  for b in a b c; do
    grep -qF -- '--env VLLM_XPU_UVA_KERNEL_COPY=1' "$LEG/$name/$b/docker_run.txt" || return 1
    grep -qF -- '--env VLLM_TEST_XPU_ENGINE_ENV_PROBE=7' "$LEG/$name/$b/docker_run.txt" || return 1
  done
  tail=$(sed -n '/^env:$/,$p' "$LEG/$name/posture.txt" | tail -n +2)
  expected=$(printf 'VLLM_USE_RUST_FRONTEND=1\nVLLM_XPU_UVA_KERNEL_COPY=1\nVLLM_TEST_XPU_ENGINE_ENV_PROBE=7')
  [ "$tail" = "$expected" ]
}
mk_state reference-model
POSTURES=$Q38T
EXTRA_ENV=("VLLM_TEST_XPU_ENGINE_ENV=VLLM_XPU_UVA_KERNEL_COPY=1 VLLM_TEST_XPU_ENGINE_ENV_PROBE=7")
run engine_env
POSTURES=
EXTRA_ENV=()
if engine_env_census "$LEG" "$Q38T"; then
  echo "POS_ENGINE_ENV_CENSUS: _OK"
  ok=$((ok + 1))
else
  echo "POS_ENGINE_ENV_CENSUS: FAIL -- a boot line or the posture record lacks the extra entries, in order"
  bad=$((bad + 1))
fi
expect POS_ENGINE_ENV 0 'PREFLIGHT_OK' 'RUNNER_SUMMARY'
echo "== POS_FACES_BENCH: VLLM_TEST_XPU_FACES=bench runs every posture's rate boot alone"
# The face selector (D-35): the expected stdout is GREEN_EXPECTED reduced to
# the lines the selected faces print, in the runner's order, its summary
# recounted from the lines themselves; a boot the selection leaves empty
# leaves no directory.
faces_expected() {  # faces_expected <ERE of the posture lines kept> <the FACES line's words>
  local reduced
  reduced=$(printf '%s\n' "$GREEN_EXPECTED" | grep -E "^(BENCH_CLIENT_OK|NONTEXT_ASSETS_OK|GPU_COUNT_OK|REFERENCE_IDENTITY_OK|MODEL_.*_OK|PREFLIGHT_OK|FACES |REFERENCE_STOP_OK|KERNEL_EVENTS_OK|KERNEL_RINGS |QUIESCE_CLOSE_OK|REFERENCE_RESTORED_OK|REFERENCE_GENERATION_OK|$1)" | sed "s/^FACES .*/FACES $2/")
  printf '%s\nRUNNER_SUMMARY ok=%d fail=0\n' "$reduced" "$(printf '%s\n' "$reduced" | grep -c -E '_OK( |$)')"
}
faces_dirs_absent() {  # faces_dirs_absent <boot>...: 0 when no posture of the last leg holds these boots
  local name b
  for name in $Q38P $Q38T $Q4P $Q4T $GMP $GMT; do
    for b in "$@"; do
      if [ -e "$LEG/$name/$b" ]; then
        echo "POS_FACES_DIRS: FAIL -- $name kept its boot $b"
        return 1
      fi
    done
  done
  return 0
}
mk_state reference-model
FACES=bench run faces_bench
expect_exact POS_FACES_BENCH 0 "$(faces_expected 'QUIESCE_.*-b_OK|BOOT_.*-b_OK|RATES_|RATE_|STOP_.*-b_OK' bench)"
if faces_dirs_absent a c; then
  echo "POS_FACES_BENCH_DIRS: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_FACES_BATTERY: FACES=battery,nontext,census runs boot a alone, the repeats riding it"
mk_state reference-model
FACES=battery,nontext,census run faces_battery
expect_exact POS_FACES_BATTERY 0 "$(faces_expected 'QUIESCE_.*-a_OK|BOOT_.*-a_OK|BATTERY_REPEAT_|OUTPUT_BATTERY_|NONTEXT_.*-a_OK|NONTEXT_REPEAT_|POSTURE_FLAGS_.*-a_OK|ENGINE_CONFIG_.*-a |STRUCTURED_OUTPUTS_.*-a |STOP_.*-a_OK' 'battery nontext census')"
if faces_dirs_absent b c; then
  echo "POS_FACES_BATTERY_DIRS: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_REPEAT_FILES: the repeats' files, their salts, the content hashes of the stubs' own answers"
# over the POS_FACES_BATTERY leg, still on disk: both passes under their own
# directories, the salt on the repeat's requests alone, the first pass's
# requests untouched
files_ok=1
repeat_n() {  # repeat_n <label> <want> <count>
  if [ "$3" -ne "$2" ]; then
    echo "POS_REPEAT_FILES: FAIL -- $1: $3, expected $2"
    files_ok=0
  fi
}
repeat_n "qwen3.8 target repeat responses" 9 "$(find "$LEG/$Q38T/a/battery_repeat" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
repeat_n "qwen3.8 target repeat requests carrying the salt" 9 "$(grep -l -F -- 'cache_salt' "$LEG/$Q38T/a/battery_repeat/"*_request.json 2>/dev/null | wc -l)"
repeat_n "gemma target repeat requests carrying the salt" 8 "$(grep -l -F -- 'cache_salt' "$LEG/$GMT/a/battery_repeat/"*_request.json 2>/dev/null | wc -l)"
repeat_n "gemma published repeat content hashes equal to the first pass's" 8 "$(comm -12 <(sort "$LEG/$GMP/a/battery/SHA256CONTENT") <(sort "$LEG/$GMP/a/battery_repeat/SHA256CONTENT") | wc -l)"
repeat_n "qwen4 target non-text repeat without a control" 0 "$(find "$LEG/$Q4T/a/nontext_repeat" -maxdepth 1 -name 'control*' 2>/dev/null | wc -l)"
repeat_n "gemma published non-text repeat without a control" 0 "$(find "$LEG/$GMP/a/nontext_repeat" -maxdepth 1 -name 'control*' 2>/dev/null | wc -l)"
repeat_n "qwen4 target non-text repeat content hashes" 2 "$(wc -l <"$LEG/$Q4T/a/nontext_repeat/SHA256CONTENT")"
# the repeat is the first pass's request plus the salt alone (the subset
# smoke's catch of 2026-12-24: jq -n over a body on stdin left the salt
# alone, and a stub keyed on the salt answered it) -- every request compared
# whole, keys sorted, the salt removed
repeat_whole() {  # repeat_whole <label> <want> <repeat dir> <first-pass dir>
  local n=0 f a b
  for f in "$3"/*_request.json; do
    [ -e "$f" ] || continue
    a=$(jq -S 'del(.cache_salt)' "$f" 2>/dev/null | tr -d '\\r')
    b=$(jq -S . "$4/${f##*/}" 2>/dev/null | tr -d '\\r')
    if [ -n "$a" ] && [ "$a" = "$b" ]; then n=$((n + 1)); fi
  done
  repeat_n "$1" "$2" "$n"
}
repeat_whole "qwen3.8 target repeat requests equal to the first pass's plus the salt" 9 "$LEG/$Q38T/a/battery_repeat" "$LEG/$Q38T/a/battery"
repeat_whole "gemma target repeat requests equal to the first pass's plus the salt" 8 "$LEG/$GMT/a/battery_repeat" "$LEG/$GMT/a/battery"
repeat_whole "qwen4 target non-text repeat requests equal to the first pass's plus the salt" 2 "$LEG/$Q4T/a/nontext_repeat" "$LEG/$Q4T/a/nontext"
repeat_n "qwen3.8 target thinking repeat keeping its face" 1 "$(grep -l -F -- '"enable_thinking":true' "$LEG/$Q38T/a/battery_repeat/prompt03_thinking_request.json" 2>/dev/null | wc -l)"
if [ "$files_ok" = 1 ]; then
  echo "POS_REPEAT_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_FACES_GUIDED: FACES=guided runs boot c alone"
mk_state reference-model
FACES=guided run faces_guided
expect_exact POS_FACES_GUIDED 0 "$(faces_expected 'QUIESCE_.*-c_OK|BOOT_.*-c_OK|GUIDED_.*_OK|POSTURE_FLAGS_.*-c_OK|ENGINE_CONFIG_.*-c |STRUCTURED_OUTPUTS_.*-c |STOP_.*-c_OK' guided)"
if faces_dirs_absent a b; then
  echo "POS_FACES_GUIDED_DIRS: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_FACES_CENSUS: FACES=census boots a, asks nothing, reads the configuration"
mk_state reference-model
FACES=census run faces_census
expect_exact POS_FACES_CENSUS 0 "$(faces_expected 'QUIESCE_.*-a_OK|BOOT_.*-a_OK|POSTURE_FLAGS_.*-a_OK|ENGINE_CONFIG_.*-a |STRUCTURED_OUTPUTS_.*-a |STOP_.*-a_OK' census)"
if [ ! -e "$LEG/$Q4T/a/battery" ] && [ ! -e "$LEG/$Q4T/a/nontext" ] && [ -s "$LEG/$Q4T/a/serve.log" ] \
  && [ -s "$LEG/$Q4T/a/config_census.txt" ] && faces_dirs_absent b c; then
  echo "POS_FACES_CENSUS_DIRS: _OK"
  ok=$((ok + 1))
else
  echo "POS_FACES_CENSUS_DIRS: FAIL -- the census face asked a request or left a boot"
  bad=$((bad + 1))
fi

echo "== POS_FACES_ORDER: FACES=bench,guided runs the faces in the table's order, whatever the order given"
mk_state reference-model
FACES=bench,guided run faces_order
expect_exact POS_FACES_ORDER 0 "$(faces_expected 'QUIESCE_.*-c_OK|BOOT_.*-c_OK|GUIDED_.*_OK|POSTURE_FLAGS_.*-c_OK|ENGINE_CONFIG_.*-c |STRUCTURED_OUTPUTS_.*-c |STOP_.*-c_OK|QUIESCE_.*-b_OK|BOOT_.*-b_OK|RATES_|RATE_|STOP_.*-b_OK' 'guided bench')"
if faces_dirs_absent a; then
  echo "POS_FACES_ORDER_DIRS: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== NEG_FACES_UNKNOWN: a face outside the five"
mk_state reference-model
FACES=bench,bogus run faces_unknown
expect NEG_FACES_UNKNOWN 3 'PREFLIGHT: FAIL unknown_face_bogus' 'RUNNER_SUMMARY ok=4 fail=1' '!PREFLIGHT_OK' '@reference_up' "@!container.$Q38P-a" '!FACES '

echo "== NEG_FACES_EMPTY: an empty name between the commas"
mk_state reference-model
FACES=bench,,guided run faces_empty
expect NEG_FACES_EMPTY 3 'PREFLIGHT: FAIL unknown_face_empty' 'RUNNER_SUMMARY ok=4 fail=1' '!PREFLIGHT_OK' '@reference_up' '!FACES '

echo "== NEG_FACES_MODEL_ABSENT: a skipped model reds the selected faces alone"
mk_state reference-model
rm -f "$MODELS/qwen4-35b-a3b-fp8/config.json"
FACES=bench run faces_model_absent
expect NEG_FACES_MODEL_ABSENT 1 'MODEL_qwen4-35b-a3b-fp8: FAIL config_absent' \
  "RATES_${Q4P}-b: FAIL skipped_model_absent" "RATES_${Q4T}-b: FAIL skipped_model_absent" \
  "RATES_${Q38P}-b_OK n_ok=8" "!OUTPUT_BATTERY_${Q38P}-a" "!OUTPUT_BATTERY_${Q4P}-a" "!GUIDED_${Q4P}-c" "!RATES_${Q38P}-b: FAIL" \
  'RUNNER_SUMMARY ok=28 fail=3' 'REFERENCE_RESTORED_OK'
mk_models

echo "== NEG_REPEAT_DRIFT: a greedy repeat answered differently reddens the battery's gate"
mk_state reference-model
POSTURES=$Q38T
echo "$Q38T-a" >"$ST/repeat_drift"
run repeat_drift
expect NEG_REPEAT_DRIFT 1 "OUTPUT_BATTERY_${Q38T}-a: FAIL n_ok=17 repeat=0 of 9 differs=prompt00_greedy" \
  "BATTERY_REPEAT_${Q38T}-a greedy_same=0/9 differs=prompt00_greedy" 'RUNNER_SUMMARY ok=28 fail=1' "!OUTPUT_BATTERY_${Q38T}-a_OK"
# the first pass is whole: its seventeen responses and both checksum files,
# the drifted answer under the repeat's stem alone
if [ "$(wc -l <"$LEG/$Q38T/a/battery/SHA256RESPONSES")" -eq 17 ] && [ "$(wc -l <"$LEG/$Q38T/a/battery/SHA256CONTENT")" -eq 17 ] \
  && grep -qF 'once more' "$LEG/$Q38T/a/battery_repeat/prompt00_greedy_response.json" \
  && ! grep -qF 'once more' "$LEG/$Q38T/a/battery/prompt00_greedy_response.json"; then
  echo "NEG_REPEAT_DRIFT_FILES: _OK"
  ok=$((ok + 1))
else
  echo "NEG_REPEAT_DRIFT_FILES: FAIL -- the first pass or the repeat's files are not as the knob made them"
  bad=$((bad + 1))
fi

echo "== NEG_REPEAT_THINKING: the thinking repeat alone differs: red, the stem named"
mk_state reference-model
POSTURES=$Q38T
echo "$Q38T-a" >"$ST/repeat_drift_thinking"
run repeat_drift_thinking
expect NEG_REPEAT_THINKING 1 "OUTPUT_BATTERY_${Q38T}-a: FAIL n_ok=17 repeat=8 of 9 differs=prompt03_thinking" \
  "BATTERY_REPEAT_${Q38T}-a greedy_same=8/9 differs=prompt03_thinking" 'RUNNER_SUMMARY ok=28 fail=1'

echo "== POS_NONTEXT_REPEAT: a non-text repeat that differs is a record, never a red"
mk_state reference-model
POSTURES=$Q4T
echo "$Q4T-a" >"$ST/nontext_repeat_drift"
run nontext_repeat_drift
expect POS_NONTEXT_REPEAT 0 "NONTEXT_${Q4T}-a_OK n_ok=2 loop=0,0 same=0" \
  "NONTEXT_REPEAT_${Q4T}-a image_same=0 video_same=1" 'RUNNER_SUMMARY ok=29 fail=0' '!image_same=1 video_same=1'

echo "== DEFECT_NO_REPEAT_GATE: a runner that gates the battery on its first pass alone is seen"
# The copy drops the repeat's term from the battery's gate (the term must be
# in the repository's runner exactly once, or the proof is about other
# bytes); under a drifted repeat the copy stays green, its record line still
# naming the difference -- the gate is what the repository's runner has
n_gate=$(grep -c -F 'BATTERY_REPEAT_SAME" = "' "$REPO_RUNNER")
# shellcheck disable=SC2016
sed 's/ && \[ "\$BATTERY_REPEAT_SAME" = "\$BATTERY_REPEAT_N" \]//' "$REPO_RUNNER" >"$WORK/no_repeat_gate.sh"
if [ "$n_gate" -eq 1 ] && ! cmp -s "$REPO_RUNNER" "$WORK/no_repeat_gate.sh"; then
  mk_state reference-model
  POSTURES=$Q38T
  echo "$Q38T-a" >"$ST/repeat_drift"
  SCRIPT="$WORK/no_repeat_gate.sh"
  run no_repeat_gate
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_REPEAT_GATE 0 "OUTPUT_BATTERY_${Q38T}-a_OK n_ok=17" \
    "BATTERY_REPEAT_${Q38T}-a greedy_same=0/9 differs=prompt00_greedy" 'RUNNER_SUMMARY ok=29 fail=0'
else
  echo "DEFECT_NO_REPEAT_GATE: FAIL -- the runner's battery gate carries the repeat's term $n_gate times"
  bad=$((bad + 1))
fi

echo "== DEFECT_NO_SALT: a runner whose repeat carries no cache salt is seen"
# The copy drops the salt from the repeat's requests (the argument must be
# in the runner exactly once); over the stubs the copy is green -- the stubs
# answer alike with and without a salt -- and the request census alone
# sees it, as POS_GREEN_FILES' does for the repository's own runner
n_salt=$(grep -c -F 'REPEAT_SALT" >/dev/null' "$REPO_RUNNER")
# shellcheck disable=SC2016
sed 's/"\$REPEAT_SALT" >\/dev\/null/>\/dev\/null/' "$REPO_RUNNER" >"$WORK/no_salt.sh"
if [ "$n_salt" -eq 1 ] && ! cmp -s "$REPO_RUNNER" "$WORK/no_salt.sh"; then
  mk_state reference-model
  POSTURES=$Q4T
  SCRIPT="$WORK/no_salt.sh"
  run no_salt
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_SALT 0 "OUTPUT_BATTERY_${Q4T}-a_OK n_ok=17" "BATTERY_REPEAT_${Q4T}-a greedy_same=9/9 differs=-" 'RUNNER_SUMMARY ok=29 fail=0'
  n_salted=$(grep -l -F -- 'cache_salt' "$LEG/$Q4T/a/battery_repeat/"*_request.json 2>/dev/null | wc -l)
  if [ "$n_salted" -eq 0 ]; then
    echo "DEFECT_NO_SALT_CENSUS: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_SALT_CENSUS: FAIL -- $n_salted of the copy's repeat requests carry a salt"
    bad=$((bad + 1))
  fi
else
  echo "DEFECT_NO_SALT: FAIL -- the runner's repeat passes the salt $n_salt times"
  bad=$((bad + 1))
fi

echo "== NEG_REPRO_NOBATTERY: the ladder's warm passes ride the battery's blocks: refused without it"
mk_state reference-model
FACES=repro run repro_nobattery
expect NEG_REPRO_NOBATTERY 3 'PREFLIGHT: FAIL repro_needs_battery' 'RUNNER_SUMMARY ok=4 fail=1' '!PREFLIGHT_OK' '@reference_up' "@!container.$Q38P-a" '!FACES '

echo "== POS_REPRO_GREEN: FACES=battery,repro runs the ladder's four passes behind every posture's battery"
# the expected stream is faces_expected's battery reduce with the ladder's
# lines inserted after each posture's battery gate -- the name and the count
# taken from the battery line itself, never retyped -- and the summary
# recounted over the ladder's own _OK lines
mk_state reference-model
FACES=battery,repro run repro_green
repro_expected=$(faces_expected 'QUIESCE_.*-a_OK|BOOT_.*-a_OK|BATTERY_REPEAT_|OUTPUT_BATTERY_|STOP_.*-a_OK' 'battery repro' \
  | sed '$d' \
  | awk '
      /^OUTPUT_BATTERY_.+-a_OK n_ok=1[67]$/ {
        name = $1; sub(/^OUTPUT_BATTERY_/, "", name); sub(/-a_OK$/, "", name)
        n = substr($2, 6)
        print
        printf "REPRO_PASS_c n_ok=%s of %s\n", n, n
        printf "REPRO_PASS_d n_ok=%s of %s\n", n, n
        printf "REPRO_PASS_e n_ok=%s of %s\n", n, n
        printf "REPRO_PASS_f n_ok=%s of %s\n", n, n
        printf "REPRO_LADDER_%s-a_OK n_ok=%d\n", name, n * 4
        next
      }
      { print }
    ' \
  | awk '{ lines[++c] = $0; if ($0 ~ /_OK( |$)/) okc++ } END { for (i = 1; i <= c; i++) print lines[i]; printf "RUNNER_SUMMARY ok=%d fail=0\n", okc }')
expect_exact POS_REPRO_GREEN 0 "$repro_expected"

echo "== POS_REPRO_FILES: the ladder's four passes, their salts, the margin instrument on the thinking face alone"
# over the POS_REPRO_GREEN leg, still on disk: every posture's four passes
# under their own directories, the salts exactly as the ladder names them
# (e unsalted, f under the stock repeat's salt), the logprobs on the
# thinking requests alone -- the stock battery's own requests never carry
# them -- and the stubs' answers whole: every pass's content the battery's
repro_n() {  # repro_n <label> <want> <count>
  if [ "$3" -ne "$2" ]; then
    echo "POS_REPRO_FILES: FAIL -- $1: $3, expected $2"
    repro_ok=0
  fi
}
repro_ok=1
for name in $Q38P $Q38T $Q4P $Q4T $GMP $GMT; do
  case $name in
    "$GMP" | "$GMT") n=16 ;;
    *) n=17 ;;
  esac
  for p in c d e f; do
    repro_n "$name repro_$p responses" "$n" "$(find "$LEG/$name/a/repro_$p" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
    repro_n "$name repro_$p content hashes" "$n" "$(wc -l <"$LEG/$name/a/repro_$p/SHA256CONTENT" 2>/dev/null || echo 0)"
  done
done
repro_n "qwen target c-pass requests under the c salt" 17 "$(grep -l -F -- '"cache_salt":"vllm-xpu-repro-c"' "$LEG/$Q38T/a/repro_c/"*_request.json 2>/dev/null | wc -l)"
repro_n "qwen target d-pass requests under the d salt" 17 "$(grep -l -F -- '"cache_salt":"vllm-xpu-repro-d"' "$LEG/$Q38T/a/repro_d/"*_request.json 2>/dev/null | wc -l)"
repro_n "qwen target e-pass requests carrying a salt" 0 "$(grep -l -F -- 'cache_salt' "$LEG/$Q38T/a/repro_e/"*_request.json 2>/dev/null | wc -l)"
repro_n "qwen target f-pass requests under the repeat's salt" 17 "$(grep -l -F -- '"cache_salt":"vllm-test-xpu-repeat-2"' "$LEG/$Q38T/a/repro_f/"*_request.json 2>/dev/null | wc -l)"
repro_n "gemma target c-pass requests under the c salt" 16 "$(grep -l -F -- '"cache_salt":"vllm-xpu-repro-c"' "$LEG/$GMT/a/repro_c/"*_request.json 2>/dev/null | wc -l)"
repro_n "gemma target e-pass requests carrying a salt" 0 "$(grep -l -F -- 'cache_salt' "$LEG/$GMT/a/repro_e/"*_request.json 2>/dev/null | wc -l)"
repro_n "gemma target f-pass requests under the repeat's salt" 16 "$(grep -l -F -- '"cache_salt":"vllm-test-xpu-repeat-2"' "$LEG/$GMT/a/repro_f/"*_request.json 2>/dev/null | wc -l)"
lp_files=$(grep -l -F -- '"logprobs"' "$LEG/$Q38T/a/repro_c/"*_request.json "$LEG/$Q38T/a/repro_d/"*_request.json "$LEG/$Q38T/a/repro_e/"*_request.json "$LEG/$Q38T/a/repro_f/"*_request.json 2>/dev/null)
repro_n "qwen ladder requests carrying logprobs" 4 "$(grep -c . <<<"$lp_files")"
repro_n "the logprobs carriers are the thinking stems alone" 4 "$(grep -c -F prompt03_thinking <<<"$lp_files")"
repro_n "qwen ladder thinking requests carrying top_logprobs" 4 "$(grep -l -F -- '"top_logprobs":2' "$LEG/$Q38T/a/repro_c/prompt03_thinking_request.json" "$LEG/$Q38T/a/repro_d/prompt03_thinking_request.json" "$LEG/$Q38T/a/repro_e/prompt03_thinking_request.json" "$LEG/$Q38T/a/repro_f/prompt03_thinking_request.json" 2>/dev/null | wc -l)"
repro_n "stock battery requests carrying logprobs" 0 "$(grep -l -F -- '"logprobs"' "$LEG/$Q38T/a/battery/"*_request.json "$LEG/$Q38T/a/battery_repeat/"*_request.json 2>/dev/null | wc -l)"
repro_n "gemma ladder requests carrying logprobs" 0 "$(grep -l -F -- '"logprobs"' "$LEG/$GMT/a/repro_c/"*_request.json "$LEG/$GMT/a/repro_d/"*_request.json "$LEG/$GMT/a/repro_e/"*_request.json "$LEG/$GMT/a/repro_f/"*_request.json 2>/dev/null | wc -l)"
repro_n "qwen target c-pass contents equal to the battery's" 17 "$(comm -12 <(sort "$LEG/$Q38T/a/battery/SHA256CONTENT") <(sort "$LEG/$Q38T/a/repro_c/SHA256CONTENT") | wc -l)"
if [ "$repro_ok" = 1 ]; then
  echo "POS_REPRO_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== NEG_REPRO_REQUEST: a refused ladder request reddens the ladder's gate alone"
mk_state reference-model
POSTURES=$Q38T
FACES=battery,repro
echo "$Q38T-a" >"$ST/repro_fail"
run repro_request
POSTURES='' FACES=''
expect NEG_REPRO_REQUEST 1 "OUTPUT_BATTERY_${Q38T}-a_OK n_ok=17" \
  "BATTERY_REPEAT_${Q38T}-a greedy_same=9/9 differs=-" \
  'REPRO_PASS_c n_ok=16 of 17' 'REPRO_PASS_d n_ok=17 of 17' \
  'REPRO_PASS_e n_ok=17 of 17' 'REPRO_PASS_f n_ok=17 of 17' \
  "REPRO_LADDER_${Q38T}-a: FAIL n_ok=67 of 68 first=c.prompt03_thinking.http_500" \
  'RUNNER_SUMMARY ok=15 fail=1' "!REPRO_LADDER_${Q38T}-a_OK"

echo "== DEFECT_REPRO_GATE: a runner that passes the ladder's gate on a refused request is seen"
# The copy drops the refused-count term from the ladder's gate (the term must
# be in the repository's runner exactly once, or the proof is about other
# bytes); under the same refused request the copy stays green, its pass line
# still naming the short count -- the gate is what the repository's runner has
# shellcheck disable=SC2016
n_repro=$(grep -c -F '[ "$REPRO_N_OK" -eq "$REPRO_N" ]' "$REPO_RUNNER")
# shellcheck disable=SC2016
sed 's/ && \[ "\$REPRO_N_OK" -eq "\$REPRO_N" \]//' "$REPO_RUNNER" >"$WORK/no_repro_gate.sh"
if [ "$n_repro" -eq 1 ] && ! cmp -s "$REPO_RUNNER" "$WORK/no_repro_gate.sh"; then
  mk_state reference-model
  POSTURES=$Q38T
  FACES=battery,repro
  echo "$Q38T-a" >"$ST/repro_fail"
  SCRIPT="$WORK/no_repro_gate.sh"
  run no_repro_gate
  SCRIPT=$REPO_RUNNER
  POSTURES='' FACES=''
  expect DEFECT_REPRO_GATE 0 'REPRO_PASS_c n_ok=16 of 17' \
    "REPRO_LADDER_${Q38T}-a_OK n_ok=67" 'RUNNER_SUMMARY ok=16 fail=0' "!REPRO_LADDER_${Q38T}-a: FAIL"
else
  echo "DEFECT_REPRO_GATE: FAIL -- the runner's ladder gate carries the count term $n_repro times"
  bad=$((bad + 1))
fi

echo "== POS_SEAT_GREEN: FACES=seat boots a, sends the five arms, no battery owed"
# The XP-10 seat census's arms (.scratch/xp09_seat_plan.md): the expected
# stream is faces_expected's boot-a reduce with the seat lines inserted
# after each posture's boot -- the chat postures' five arm lines and their
# gate, the completion postures' skip record (the thinking face is a
# chat-kind face alone; a record, never a gate) -- and the summary
# recounted over the seat's own _OK lines, the repro arm's own law
mk_state reference-model
FACES=seat run seat_green
seat_expected=$(faces_expected 'QUIESCE_.*-a_OK|BOOT_.*-a_OK|STOP_.*-a_OK' seat \
  | sed '$d' \
  | awk -v g1="$GMP" -v g2="$GMT" '
      /^BOOT_.+-a_OK/ {
        name = $1; sub(/^BOOT_/, "", name); sub(/-a_OK$/, "", name)
        print
        if (name == g1 || name == g2) {
          printf "SEAT_ARMS_%s-a skip kind=completion (no thinking face)\n", name
        } else {
          print "SEAT_ARM_a1 n_ok=1 of 1"
          print "SEAT_ARM_a2 n_ok=1 of 1"
          print "SEAT_ARM_churn n_ok=1 of 1"
          print "SEAT_ARM_a3 n_ok=1 of 1"
          print "SEAT_ARM_w1 n_ok=1 of 1"
          printf "SEAT_ARMS_%s-a_OK n_ok=5\n", name
        }
        next
      }
      { print }
    ' \
  | awk '{ lines[++c] = $0; if ($0 ~ /_OK( |$)/) okc++ } END { for (i = 1; i <= c; i++) print lines[i]; printf "RUNNER_SUMMARY ok=%d fail=0\n", okc }')
expect_exact POS_SEAT_GREEN 0 "$seat_expected"
if [ ! -e "$LEG/$Q4T/a/battery" ] && [ ! -e "$LEG/$Q4T/a/repro_c" ] && [ ! -e "$LEG/$Q4T/a/nontext" ] && faces_dirs_absent b c; then
  echo "POS_SEAT_GREEN_DIRS: _OK"
  ok=$((ok + 1))
else
  echo "POS_SEAT_GREEN_DIRS: FAIL -- the seat face asked a battery or left a boot"
  bad=$((bad + 1))
fi

echo "== POS_SEAT_FILES: the arms' files, their salts, the margin instrument on the probe arms alone"
# over the POS_SEAT_GREEN leg, still on disk: every chat posture's five
# arms under their own directories, each arm's request under its own salt
# (a1 and w1 share the a1 salt -- the warm arm rides the cold arm's
# blocks), the churn the last battery prompt's thinking stem (a 512-token
# generation whose bytes are engine state, never evidence, so its request
# carries no logprobs), the margin instrument on the four probe arms
# alone -- and the completion postures no seat directory at all
seat_n() {  # seat_n <label> <want> <count>
  if [ "$3" -ne "$2" ]; then
    echo "POS_SEAT_FILES: FAIL -- $1: $3, expected $2"
    seat_ok=0
  fi
}
seat_ok=1
for name in $Q38P $Q38T $Q4P $Q4T; do
  for arm in a1 a2 churn a3 w1; do
    seat_n "$name seat_$arm responses" 1 "$(find "$LEG/$name/a/seat_$arm" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
    seat_n "$name seat_$arm content hashes" 1 "$(wc -l <"$LEG/$name/a/seat_$arm/SHA256CONTENT" 2>/dev/null || echo 0)"
    seat_n "$name seat_$arm response hashes" 1 "$(wc -l <"$LEG/$name/a/seat_$arm/SHA256RESPONSES" 2>/dev/null || echo 0)"
  done
  seat_n "$name a1 arm under the a1 salt" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-a1"' "$LEG/$name/a/seat_a1/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name a2 arm under the a2 salt" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-a2"' "$LEG/$name/a/seat_a2/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name a3 arm under the a3 salt" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-a3"' "$LEG/$name/a/seat_a3/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name churn arm under the churn salt" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-churn"' "$LEG/$name/a/seat_churn/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name w1 arm under the a1 salt again" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-a1"' "$LEG/$name/a/seat_w1/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name probe arms' requests carrying logprobs" 4 "$(grep -l -F -- '"logprobs"' "$LEG/$name/a/seat_a1/"*_request.json "$LEG/$name/a/seat_a2/"*_request.json "$LEG/$name/a/seat_a3/"*_request.json "$LEG/$name/a/seat_w1/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name probe arms' requests carrying top_logprobs" 4 "$(grep -l -F -- '"top_logprobs":2' "$LEG/$name/a/seat_a1/"*_request.json "$LEG/$name/a/seat_a2/"*_request.json "$LEG/$name/a/seat_a3/"*_request.json "$LEG/$name/a/seat_w1/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name probe arms' stems the thinking probe's alone" 4 "$(find "$LEG/$name/a" -maxdepth 2 -path '*/seat_*/prompt03_thinking_request.json' 2>/dev/null | wc -l)"
  seat_n "$name churn request carrying logprobs" 0 "$(grep -l -F -- '"logprobs"' "$LEG/$name/a/seat_churn/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name churn stem the last battery prompt's" 1 "$(find "$LEG/$name/a/seat_churn" -maxdepth 1 -name 'prompt07_thinking_request.json' 2>/dev/null | wc -l)"
done
for name in $GMP $GMT; do
  for arm in a1 a2 churn a3 w1; do
    seat_n "$name completion posture keeps no seat_$arm" 0 "$([ -e "$LEG/$name/a/seat_$arm" ] && echo 1 || echo 0)"
  done
done
if [ "$seat_ok" = 1 ]; then
  echo "POS_SEAT_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== NEG_SEAT_REQUEST: a refused seat arm reddens the seat's gate alone"
mk_state reference-model
POSTURES=$Q38T
FACES=seat
echo "$Q38T-a" >"$ST/seat_fail"
run seat_request
POSTURES='' FACES=''
expect NEG_SEAT_REQUEST 1 'SEAT_ARM_a1 n_ok=1 of 1' \
  'SEAT_ARM_a2 n_ok=0 of 1 reason=http_500' \
  'SEAT_ARM_churn n_ok=1 of 1' 'SEAT_ARM_a3 n_ok=1 of 1' 'SEAT_ARM_w1 n_ok=1 of 1' \
  "SEAT_ARMS_${Q38T}-a: FAIL n_ok=4 of 5 first=a2.prompt03_thinking.http_500" \
  'RUNNER_SUMMARY ok=14 fail=1' "!SEAT_ARMS_${Q38T}-a_OK"

echo "== DEFECT_SEAT_GATE: a runner that passes the seat's gate on a refused arm is seen"
# The copy drops the refused-count term from the seat's gate (the term must
# be in the repository's runner exactly once, or the proof is about other
# bytes); under the same refused arm the copy stays green, its pass line
# still naming the short count -- the gate is what the repository's runner has
# shellcheck disable=SC2016
n_seat=$(grep -c -F '[ "$SEAT_N_OK" -eq "$SEAT_N" ]' "$REPO_RUNNER")
# shellcheck disable=SC2016
sed 's/ && \[ "\$SEAT_N_OK" -eq "\$SEAT_N" \]//' "$REPO_RUNNER" >"$WORK/no_seat_gate.sh"
if [ "$n_seat" -eq 1 ] && ! cmp -s "$REPO_RUNNER" "$WORK/no_seat_gate.sh"; then
  mk_state reference-model
  POSTURES=$Q38T
  FACES=seat
  echo "$Q38T-a" >"$ST/seat_fail"
  SCRIPT="$WORK/no_seat_gate.sh"
  run no_seat_gate
  SCRIPT=$REPO_RUNNER
  POSTURES='' FACES=''
  expect DEFECT_SEAT_GATE 0 'SEAT_ARM_a2 n_ok=0 of 1 reason=http_500' \
    "SEAT_ARMS_${Q38T}-a_OK n_ok=4" 'RUNNER_SUMMARY ok=15 fail=0' "!SEAT_ARMS_${Q38T}-a: FAIL"
else
  echo "DEFECT_SEAT_GATE: FAIL -- the runner's seat gate carries the count term $n_seat times"
  bad=$((bad + 1))
fi

echo "== POS_SEAT_ARMS_SELECT: VLLM_TEST_XPU_SEAT_ARMS=a1 sends the one arm alone"
mk_state reference-model
POSTURES=$Q38T
# the standalone assignment, the POS_ENGINE_ENV law: an array assignment in
# a command prefix binds as a temporary scalar with literal parens (proven
# on bash 5.2.37 + 5.1.16), so the runner never sees the override
EXTRA_ENV=(VLLM_TEST_XPU_SEAT_ARMS=a1)
FACES=seat run seat_arms_select
EXTRA_ENV=() POSTURES='' FACES=''
expect POS_SEAT_ARMS_SELECT 0 'SEAT_ARM_a1 n_ok=1 of 1' \
  '!SEAT_ARM_a2' '!SEAT_ARM_churn' '!SEAT_ARM_a3' '!SEAT_ARM_w1' \
  "SEAT_ARMS_${Q38T}-a_OK n_ok=1" 'RUNNER_SUMMARY ok=15 fail=0'
if [ -d "$LEG/$Q38T/a/seat_a1" ] && [ ! -e "$LEG/$Q38T/a/seat_a2" ] && [ ! -e "$LEG/$Q38T/a/seat_churn" ] && [ ! -e "$LEG/$Q38T/a/seat_a3" ] && [ ! -e "$LEG/$Q38T/a/seat_w1" ]; then
  echo "POS_SEAT_ARMS_SELECT_DIRS: _OK"
  ok=$((ok + 1))
else
  echo "POS_SEAT_ARMS_SELECT_DIRS: FAIL -- the selected arm left another arm's directory"
  bad=$((bad + 1))
fi

echo "== NEG_SEAT_UNKNOWN_ARM: a seat arm outside the five"
mk_state reference-model
EXTRA_ENV=("VLLM_TEST_XPU_SEAT_ARMS=a1,typo")
FACES=seat run seat_unknown_arm
EXTRA_ENV=()
expect NEG_SEAT_UNKNOWN_ARM 3 'PREFLIGHT: FAIL unknown_seat_arm_typo' 'RUNNER_SUMMARY ok=4 fail=1' '!PREFLIGHT_OK' '@reference_up' "@!container.$Q38P-a" '!FACES '

echo "== NEG_SEAT_ARM_EMPTY: an empty arm between the commas"
mk_state reference-model
EXTRA_ENV=("VLLM_TEST_XPU_SEAT_ARMS=a1,,a3")
FACES=seat run seat_arm_empty
EXTRA_ENV=()
expect NEG_SEAT_ARM_EMPTY 3 'PREFLIGHT: FAIL unknown_seat_arm_empty' 'RUNNER_SUMMARY ok=4 fail=1' '!PREFLIGHT_OK' '@reference_up' '!FACES '

echo "== NEG_KERNEL_RINGS: a leg that is not clean keeps its whole kernel rings"
mk_state reference-model
touch "$ST/kern_delta"
POSTURES=$Q38T
run kernel_rings_kept
POSTURES=
expect NEG_KERNEL_RINGS 1 'KERNEL_EVENTS: FAIL window=3 before=0 after=3 start=1000000 end=1000000 reboot=0' \
  'KERNEL_RINGS kept reason=window' 'RUNNER_SUMMARY ok=28 fail=1'
if [ -s "$LEG/preflight/dmesg_before.txt" ] && [ -s "$LEG/close/dmesg_after.txt" ] \
  && grep -qxF '[    1.000000] stub kernel: the buffer at the preflight' "$LEG/preflight/dmesg_before.txt" \
  && grep -qF 'Engine reset on stub card' "$LEG/close/dmesg_after.txt"; then
  echo "NEG_KERNEL_RINGS_FILES: _OK"
  ok=$((ok + 1))
else
  echo "NEG_KERNEL_RINGS_FILES: FAIL -- a ring is missing or does not hold the stub's lines"
  bad=$((bad + 1))
fi

echo "== NEG_IMAGE_UNSET: a required input missing"
mk_state reference-model
NO_IMAGE=1
run image_unset
expect NEG_IMAGE_UNSET 3 'PREFLIGHT: FAIL VLLM_TEST_XPU_IMAGE_unset' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up' "@!container.$Q38P-a"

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
expect NEG_GPU_COUNT 3 'PREFLIGHT: FAIL gpu_count_1' 'RUNNER_SUMMARY ok=2 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_FORK_RUNNING: a fork container is already running"
mk_state reference-model
touch "$ST/container.leftover"
run fork_running
expect NEG_FORK_RUNNING 3 'PREFLIGHT: FAIL fork_container_running' 'RUNNER_SUMMARY ok=3 fail=1' '!PREFLIGHT_OK' '@reference_up' '@container.leftover'

echo "== NEG_REFERENCE_DOWN: the reference engine is not running"
mk_state reference-model
rm -f "$ST/reference_up"
run reference_down
expect NEG_REFERENCE_DOWN 3 'PREFLIGHT: FAIL reference_not_running' 'RUNNER_SUMMARY ok=3 fail=1' '!PREFLIGHT_OK'

echo "== NEG_REFERENCE_ID: the reference names another model"
mk_state other-model
run reference_id
expect NEG_REFERENCE_ID 3 'PREFLIGHT: FAIL reference_identity_got_other-model' 'RUNNER_SUMMARY ok=3 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_POSTURE: an unknown posture name"
mk_state reference-model
POSTURES=bogus
run posture_unknown
expect NEG_POSTURE 3 'PREFLIGHT: FAIL unknown_posture_bogus' 'RUNNER_SUMMARY ok=4 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_POLL_ZERO: a poll interval of zero"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_POLL_INTERVAL=0)
run poll_zero
expect NEG_POLL_ZERO 3 'PREFLIGHT: FAIL POLL_INTERVAL_0' 'RUNNER_SUMMARY ok=0 fail=1' '@reference_up'

echo "== NEG_RUNS_ZERO: zero benchmark runs per cell"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_RUNS=0)
run runs_zero
expect NEG_RUNS_ZERO 3 'PREFLIGHT: FAIL RUNS_0' 'RUNNER_SUMMARY ok=0 fail=1' '@reference_up'

echo "== NEG_BENCH_CLIENT: the image carries no benchmark client"
mk_state reference-model
touch "$ST/bench_client_absent"
run bench_client_absent
expect NEG_BENCH_CLIENT 3 'PREFLIGHT: FAIL bench_client_absent' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_BENCH_HELP: the client's help names no dataset flag"
# the preflight reads the full help for every flag the lanes pass and
# refuses on the first missing one, before the reference engine is stopped
mk_state reference-model
touch "$ST/bench_help_bare"
run bench_help_bare
expect NEG_BENCH_HELP 3 'PREFLIGHT: FAIL bench_client_no_flag_dataset_name' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_BENCH_HELP_LATE: the help lacks the last flag the lanes pass"
mk_state reference-model
touch "$ST/bench_help_late"
run bench_help_late
expect NEG_BENCH_HELP_LATE 3 'PREFLIGHT: FAIL bench_client_no_flag_percentile_metrics' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_ASSET_MISSING: the image holds no committed image for the lane"
mk_state reference-model
touch "$ST/asset_missing"
run asset_missing
expect NEG_ASSET_MISSING 3 'PREFLIGHT: FAIL nontext_image_absent' 'RUNNER_SUMMARY ok=1 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_VIDEO_MISSING: the synthetic video cannot be made"
mk_state reference-model
touch "$ST/video_missing"
run video_missing
expect NEG_VIDEO_MISSING 3 'PREFLIGHT: FAIL nontext_video_absent' 'RUNNER_SUMMARY ok=1 fail=1' '!PREFLIGHT_OK' '@reference_up'

echo "== NEG_MODEL_ABSENT: a checkpoint without config.json"
# the qwen4 checkpoint serves two postures: every one is skipped, each
# with its battery line and its rate line red, and the census names it
mk_state reference-model
rm -f "$MODELS/qwen4-35b-a3b-fp8/config.json"
run model_absent
expect NEG_MODEL_ABSENT 1 'MODEL_qwen4-35b-a3b-fp8: FAIL config_absent' \
  "OUTPUT_BATTERY_${Q4P}-a: FAIL skipped_model_absent" "RATES_${Q4P}-b: FAIL skipped_model_absent" \
  "OUTPUT_BATTERY_${Q4T}-a: FAIL skipped_model_absent" "RATES_${Q4T}-b: FAIL skipped_model_absent" \
  "GUIDED_${Q4P}-c: FAIL skipped_model_absent" "GUIDED_${Q4T}-c: FAIL skipped_model_absent" \
  'RUNNER_SUMMARY ok=84 fail=7' "!BOOT_${Q4P}_OK" "!QUIESCE_${Q4T}-a_OK" "!QUIESCE_${Q4P}: FAIL" \
  "BOOT_${Q38T}-a_OK" "BOOT_${GMP}-a_OK" 'REFERENCE_RESTORED_OK'
mk_models

echo "== NEG_FLAG_DRIFT: the graph posture reports enforce_eager=True"
mk_state reference-model
canned_log "$Q38T-a" /models/qwen3.8-27b-fp8 True PIECEWISE fp8 mtp
run flag_drift
expect NEG_FLAG_DRIFT 1 "POSTURE_FLAGS_${Q38T}-a: FAIL enforce_eager=True expected=False kv_cache_dtype=fp8 expected=fp8 speculative=mtp:3 expected=mtp:3 structured_outputs=auto expected=auto disable_any_whitespace=False expected=False" \
  "ENGINE_CONFIG_${Q38T}-a version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=mtp:3" \
  'RUNNER_SUMMARY ok=120 fail=1' "OUTPUT_BATTERY_${Q38T}-a_OK n_ok=17"

echo "== NEG_SPEC_DRIFT: a posture without MTP reports a speculative config"
mk_state reference-model
canned_log "$Q4P-a" /models/qwen4-35b-a3b-fp8 False PIECEWISE auto mtp
run spec_drift
expect NEG_SPEC_DRIFT 1 "POSTURE_FLAGS_${Q4P}-a: FAIL enforce_eager=False expected=False kv_cache_dtype=auto expected=auto speculative=mtp:3 expected=none structured_outputs=auto expected=auto disable_any_whitespace=False expected=False" \
  'RUNNER_SUMMARY ok=120 fail=1' "NONTEXT_${Q4P}-a_OK n_ok=2 loop=0,0 same=0"

echo "== NEG_DOCKER_RUN: the container runtime refuses the boot"
mk_state reference-model
echo "$Q38P-a" >"$ST/run_fail"
run docker_run_refused
expect NEG_DOCKER_RUN 1 "BOOT_${Q38P}-a: FAIL docker_run_rc=125" 'RUNNER_SUMMARY ok=104 fail=1' \
  "!OUTPUT_BATTERY_${Q38P}-a" "!STOP_${Q38P}-a" "QUIESCE_${Q38P}-a_OK" "BOOT_${Q38T}-a_OK" 'REFERENCE_RESTORED_OK'

echo "== NEG_BOOT_TIMEOUT: the identity never answers"
mk_state reference-model
echo "$Q4P-a" >"$ST/boot_fail"
run boot_timeout
expect NEG_BOOT_TIMEOUT 1 "BOOT_${Q4P}-a: FAIL timeout" 'RUNNER_SUMMARY ok=104 fail=1' \
  "!OUTPUT_BATTERY_${Q4P}-a" "BOOT_${Q4T}-a_OK" 'REFERENCE_RESTORED_OK' "@!container.$Q4P-a"

echo "== NEG_BOOT_EXITED: boot a's container exits on its own"
mk_state reference-model
echo "$Q4T-a" >"$ST/exit_early"
run boot_exited
# both verdict forms of the posture are pinned absent: a boot that exited by
# itself generates nothing, and the leg continues with the next posture
expect NEG_BOOT_EXITED 1 "BOOT_${Q4T}-a: FAIL container_exited" 'RUNNER_SUMMARY ok=104 fail=1' \
  "!OUTPUT_BATTERY_${Q4T}-a: FAIL" "!OUTPUT_BATTERY_${Q4T}-a_OK" "BOOT_${GMP}-a_OK" 'REFERENCE_RESTORED_OK' "@!exited.$Q4T-a"

echo "== NEG_BOOT_EXITED_B: boot b's container exits on its own"
mk_state reference-model
echo "$Q4T-b" >"$ST/exit_early"
run boot_exited_b
expect NEG_BOOT_EXITED_B 1 "BOOT_${Q4T}-b: FAIL container_exited" 'RUNNER_SUMMARY ok=118 fail=1' \
  "!RATES_${Q4T}-b: FAIL" "!RATES_${Q4T}-b_OK" "!STOP_${Q4T}-b_OK" "OUTPUT_BATTERY_${Q4T}-a_OK n_ok=17" \
  "BOOT_${GMP}-a_OK" "@!exited.$Q4T-b"

echo "== NEG_BATTERY_EMPTY: a 200 with no text and no tokens"
mk_state reference-model
echo "$Q38T-a" >"$ST/gen_fail"
run battery_empty
expect NEG_BATTERY_EMPTY 1 "OUTPUT_BATTERY_${Q38T}-a: FAIL n_ok=0 of 17 first=prompt00_greedy.empty_text tokens=0" \
  "NONTEXT_${Q38T}-a: FAIL n_ok=0 of 2 image=empty_text tokens=0 video=empty_text tokens=0 loop=0,0 same=0" \
  'RUNNER_SUMMARY ok=119 fail=2' "POSTURE_FLAGS_${Q38T}-a_OK" "STOP_${Q38T}-a_OK" 'REFERENCE_RESTORED_OK'

echo "== NEG_SAMPLED_FAIL: the sampled face is refused"
mk_state reference-model
echo "$Q38P-a" >"$ST/sampled_fail"
run sampled_fail
expect NEG_SAMPLED_FAIL 1 "OUTPUT_BATTERY_${Q38P}-a: FAIL n_ok=9 of 17 first=prompt00_sampled.http_400" \
  'RUNNER_SUMMARY ok=120 fail=1' "NONTEXT_${Q38P}-a_OK n_ok=2 loop=0,0 same=0"

echo "== NEG_THINKING_EMPTY: the thinking face answers empty"
mk_state reference-model
echo "$Q38P-a" >"$ST/thinking_empty"
run thinking_empty
expect NEG_THINKING_EMPTY 1 "OUTPUT_BATTERY_${Q38P}-a: FAIL n_ok=16 of 17 first=prompt03_thinking.empty_text tokens=0" \
  'RUNNER_SUMMARY ok=120 fail=1' "NONTEXT_${Q38P}-a_OK n_ok=2 loop=0,0 same=0"

echo "== NEG_NONTEXT_IMAGE: the image request is refused; the server's reason kept"
# a knob on the qwen4 published engine refuses the image: the lane is red
# with the server's own answer, kept in the response file (the gemma
# postures' template route is DEFECT_NO_TEMPLATE's)
mk_state reference-model
echo "$Q4P-a" >"$ST/nontext_fail_image"
run nontext_image
expect NEG_NONTEXT_IMAGE 1 "NONTEXT_${Q4P}-a: FAIL n_ok=1 of 2 image=http_400 loop=0,0 same=0" 'RUNNER_SUMMARY ok=120 fail=1' \
  "OUTPUT_BATTERY_${Q4P}-a_OK n_ok=17"
if grep -q 'chat template' "$LEG/$Q4P/a/nontext/image_url_response.json"; then
  echo "NEG_NONTEXT_IMAGE_CAUSE: _OK"
  ok=$((ok + 1))
else
  echo "NEG_NONTEXT_IMAGE_CAUSE: FAIL -- the refused image response is not kept"
  bad=$((bad + 1))
fi

echo "== NEG_NONTEXT_VIDEO: the video request is refused"
mk_state reference-model
echo "$Q4P-a" >"$ST/nontext_fail_video"
run nontext_video
expect NEG_NONTEXT_VIDEO 1 "NONTEXT_${Q4P}-a: FAIL n_ok=1 of 2 video=http_400 loop=0,0 same=0" 'RUNNER_SUMMARY ok=120 fail=1'

echo "== NEG_SERVE_LOG: the serve log cannot be read"
mk_state reference-model
echo "$Q4P-a" >"$ST/logs_fail"
run serve_log
expect NEG_SERVE_LOG 1 "SERVE_LOG_${Q4P}-a: FAIL docker_logs_failed" \
  "POSTURE_FLAGS_${Q4P}-a: FAIL enforce_eager=na expected=False kv_cache_dtype=na expected=auto speculative=none expected=none structured_outputs=na expected=auto disable_any_whitespace=na expected=False" \
  "ENGINE_CONFIG_${Q4P}-a version=na enforce_eager=na cudagraph_mode=na use_breakable_cudagraph=na kv_cache_dtype=na speculative=none" \
  "STRUCTURED_OUTPUTS_${Q4P}-a backend=na disable_any_whitespace=na" \
  'RUNNER_SUMMARY ok=120 fail=2' "OUTPUT_BATTERY_${Q4P}-a_OK n_ok=17" 'REFERENCE_RESTORED_OK'

echo "== NEG_STOP_FAIL: the stop of a posture's container fails"
mk_state reference-model
echo "$Q4P-a" >"$ST/stop_fail"
run stop_fail
expect NEG_STOP_FAIL 1 "STOP_${Q4P}-a: FAIL rc=1" 'KERNEL_RINGS kept reason=fail' 'RUNNER_SUMMARY ok=120 fail=1' 'REFERENCE_RESTORED_OK' "@!container.$Q4P-a"

echo "== NEG_REF_STOP_FAIL: the reference engine does not stop"
mk_state reference-model
echo reference-stub >"$ST/stop_fail"
run ref_stop_fail
expect NEG_REF_STOP_FAIL 1 'REFERENCE_STOP: FAIL rc=1' "QUIESCE_${Q38P}-a: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' \
  'RUNNER_SUMMARY ok=11 fail=3' "!BOOT_${Q38P}-a" 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_QUIESCE_STUCK: a card never frees its memory"
mk_state reference-model
touch "$ST/mem_stuck"
run quiesce_stuck
expect NEG_QUIESCE_STUCK 1 "QUIESCE_${Q38P}-a: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=12 fail=2' \
  "!BOOT_${Q38P}-a" 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_MEM_UNREADABLE: the device monitor's memory read fails"
mk_state reference-model
touch "$ST/mem_unreadable"
run mem_unreadable
expect NEG_MEM_UNREADABLE 1 "QUIESCE_${Q38P}-a: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=12 fail=2' \
  "!BOOT_${Q38P}-a" 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_KERNEL_DELTA: a GPU fault in the kernel log during the leg"
# one unstamped line per engine start after the stamped buffer: eighteen
# boots in a full leg, every line counted as new
mk_state reference-model
touch "$ST/kern_delta"
run kernel_delta
expect NEG_KERNEL_DELTA 1 'KERNEL_EVENTS: FAIL window=18 before=0 after=18 start=1000000 end=1000000 reboot=0' 'KERNEL_RINGS kept reason=window' 'RUNNER_SUMMARY ok=120 fail=1' \
  'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'

echo "== NEG_DMESG_UNREADABLE: the kernel log cannot be read"
mk_state reference-model
touch "$ST/dmesg_unreadable"
run dmesg_unreadable
expect NEG_DMESG_UNREADABLE 1 'KERNEL_EVENTS: FAIL unreadable' 'KERNEL_RINGS kept reason=unreadable' 'RUNNER_SUMMARY ok=120 fail=1' 'REFERENCE_RESTORED_OK'

echo "== NEG_KERNEL_EMPTY: the buffer is empty at the preflight; the window is the whole buffer"
# the stubs hold no line before the leg; the hook's unstamped events are the
# whole buffer at the close, and the census counts them
mk_state reference-model
rm -f "$ST/dmesg_lines"
touch "$ST/kern_delta"
run kernel_empty
expect NEG_KERNEL_EMPTY 1 'KERNEL_EVENTS: FAIL window=18 before=0 after=18 start=none end=none reboot=1' \
  'RUNNER_SUMMARY ok=120 fail=1' 'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_RESET: a reset stamped after the preflight's last line"
# the sixth leg's own bytes: the last line of the buffer at the preflight
# and the reset the count read as none
mk_state reference-model
echo '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
printf '%s\n' '[1371459.975095] docker0: port 2(vethcae6c48) entered blocking state' \
  '[1376821.977322] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' > "$ST/kern_close"
run kernel_reset
expect NEG_KERNEL_RESET 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=1371459975095 end=1376821977322 reboot=0' \
  'RUNNER_SUMMARY ok=120 fail=1' '!KERNEL_EVENTS_OK'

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
  'RUNNER_SUMMARY ok=120 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_REBOOT: the end stamp is older than the start; the whole buffer is the window"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
run kernel_reboot
expect NEG_KERNEL_REBOOT 1 'KERNEL_EVENTS: FAIL window=1 before=0 after=1 start=5000000000 end=5000001 reboot=1' \
  'RUNNER_SUMMARY ok=120 fail=1' '!KERNEL_EVENTS_OK'

echo "== NEG_KERNEL_CLOSE_UNREADABLE: the close's read of the kernel log fails"
mk_state reference-model
touch "$ST/kern_close_unreadable"
run kernel_close_unreadable
expect NEG_KERNEL_CLOSE_UNREADABLE 1 'KERNEL_EVENTS: FAIL after_unreadable before=0' 'RUNNER_SUMMARY ok=120 fail=1' \
  'REFERENCE_RESTORED_OK' '!KERNEL_EVENTS_OK'

echo "== POS_KERNEL_REBOOT_CLEAN: a reboot into a clean ring is a green window with reboot=1"
mk_state reference-model
echo '[ 5000.000000] stub kernel: the buffer at the preflight' > "$ST/dmesg_lines"
echo '[    5.000001] Linux version 6.8.0-stub (gcc 13) #1 SMP' > "$ST/kern_close"
run kernel_reboot_clean
expect POS_KERNEL_REBOOT_CLEAN 0 'KERNEL_EVENTS_OK window=0 before=0 after=0 start=5000000000 end=5000001 reboot=1' 'RUNNER_SUMMARY ok=121 fail=0' 'REFERENCE_RESTORED_OK'

echo "== NEG_TOOLCHAIN: the toolchain listing fails"
mk_state reference-model
touch "$ST/toolchain_fail"
run toolchain
expect NEG_TOOLCHAIN 1 'TOOLCHAIN: FAIL' 'RUNNER_SUMMARY ok=121 fail=1' 'PREFLIGHT_OK' 'REFERENCE_RESTORED_OK'

echo "== NEG_RESTORE_FAIL: the restore command fails"
mk_state reference-model
touch "$ST/restore_fail"
run restore_fail
# The failed restore also withholds the reference generation: two green lines
# fewer than the healthy run.
expect NEG_RESTORE_FAIL 2 'REFERENCE_RESTORED: FAIL rc=1 id=none' 'RUNNER_SUMMARY ok=119 fail=1' '!REFERENCE_GENERATION' '@!reference_up'

echo "== NEG_RESTORE_ID: the restore returns 0 but the identity is absent"
mk_state reference-model
touch "$ST/restore_no_identity"
run restore_no_identity
expect NEG_RESTORE_ID 2 'REFERENCE_RESTORED: FAIL rc=0 id=none' 'RUNNER_SUMMARY ok=119 fail=1' '!REFERENCE_GENERATION'

echo "== NEG_REF_GEN_EMPTY: the restored reference answers an empty generation"
mk_state reference-model
touch "$ST/gen_fail_reference"
run ref_gen_empty
expect NEG_REF_GEN_EMPTY 1 'REFERENCE_GENERATION: FAIL empty_text tokens=0' 'RUNNER_SUMMARY ok=120 fail=1' 'REFERENCE_RESTORED_OK'
echo "== NEG_BENCH_FAIL: the client fails"
# one posture, so the rate lane is read alone: the client's failure is the
# run's red with the client's first words, and no cell yields a mean
mk_state reference-model
touch "$ST/bench_fail"
POSTURES=$Q38T
run bench_fail
expect NEG_BENCH_FAIL 1 "RATES_${Q38T}-b: FAIL n_ok=0 of 8 first=solo_run1 rc=1 err=stub bench client failed" \
  "RATE_${Q38T}_solo mean_tok_s=na runs=0" "RATE_${Q38T}_agg mean_tok_s=na runs=0" 'RUNNER_SUMMARY ok=28 fail=1' \
  "OUTPUT_BATTERY_${Q38T}-a_OK n_ok=17"

echo "== NEG_BENCH_NO_RESULT: the client ends without a result"
mk_state reference-model
touch "$ST/bench_no_result"
POSTURES=$Q38T
run bench_no_result
expect NEG_BENCH_NO_RESULT 1 "RATES_${Q38T}-b: FAIL n_ok=0 of 8 first=solo_run1 no_result err=stub bench client ended without a result" \
  'RUNNER_SUMMARY ok=28 fail=1'

echo "== NEG_BENCH_FAIL_ONE: the client completes one request short"
# the client exits 0 and its arrays yield a rate; the run is red because
# the client did not complete the cell, and every rates line names it
mk_state reference-model
touch "$ST/bench_fail_one"
POSTURES=$Q38T
run bench_fail_one
expect NEG_BENCH_FAIL_ONE 1 "RATES_${Q38T}-b: FAIL n_ok=0 of 8 first=solo_run1 completed=1 failed=1 rate=na err=Bad Request max_model_len=262144 input_len=64" \
  'RUNNER_SUMMARY ok=28 fail=1'
n_short=$(grep -c 'FAIL completed=' "$LEG/$Q38T/b/bench/rates.txt")
# a rated line is the runner's third-field form; the red lines name rate=na
n_rate=$(grep -c -E '^[a-z0-9]+ run=[0-9]+ rate=' "$LEG/$Q38T/b/bench/rates.txt")
if [ "$n_short" -eq 8 ] && [ "$n_rate" -eq 0 ]; then
  echo "NEG_BENCH_FAIL_ONE_LINES: _OK"
  ok=$((ok + 1))
else
  echo "NEG_BENCH_FAIL_ONE_LINES: FAIL -- $n_short short lines, $n_rate rated lines, expected 8 and 0"
  bad=$((bad + 1))
fi

echo "== NEG_BENCH_HANG: the client never returns"
# the bound is the run's red, never a wait; its status is kept per run
mk_state reference-model
touch "$ST/bench_hang"
BENCH_TIMEOUT=1
POSTURES=$Q38T
run bench_hang
expect NEG_BENCH_HANG 1 "RATES_${Q38T}-b: FAIL n_ok=0 of 8 first=solo_run1 rc=124 err=" 'RUNNER_SUMMARY ok=28 fail=1'
if grep -qx 124 "$LEG/$Q38T/b/bench/solo_run1_rc.txt" 2>/dev/null; then
  echo "NEG_BENCH_HANG_RC: _OK"
  ok=$((ok + 1))
else
  echo "NEG_BENCH_HANG_RC: FAIL -- the bounded run's status is not 124"
  bad=$((bad + 1))
fi

echo "== NEG_WINDOW_SMALL: the posture's window is shorter than a prefill cell"
# the identity names the window; both prefill cells are red with it, the
# decode cells stay green, and no mean is printed for a red cell
mk_state reference-model
echo 5120 >"$ST/window.$GMP"
POSTURES=$GMP
run window_small
expect NEG_WINDOW_SMALL 1 "RATES_${GMP}-b: FAIL n_ok=4 of 8 first=prefill8k_run1 completed=0 failed=2 rate=na err=Bad Request max_model_len=5120 input_len=8192" \
  "RATE_${GMP}_solo mean_tok_s=20 runs=2" "RATE_${GMP}_agg mean_tok_s=102.4 runs=2" \
  "RATE_${GMP}_prefill8k mean_tok_s=na runs=0" "RATE_${GMP}_prefill32k mean_tok_s=na runs=0" 'RUNNER_SUMMARY ok=28 fail=1'
if grep -q '"max_model_len":5120' "$LEG/$GMP/b/identity.json"; then
  echo "NEG_WINDOW_SMALL_IDENTITY: _OK"
  ok=$((ok + 1))
else
  echo "NEG_WINDOW_SMALL_IDENTITY: FAIL -- the identity does not name the window"
  bad=$((bad + 1))
fi

echo "== CHAIN_CONTINUE: the chain leaves the last posture's boot b up"
mk_state reference-model
CHAIN="continue"
run chain_continue
expect CHAIN_CONTINUE 0 "CHAIN_KEEP_${GMT}-b container=vllm-xpu-${GMT}-b" "CHAIN_CONTINUE_OK container=vllm-xpu-${GMT}-b" \
  'RUNNER_SUMMARY ok=118 fail=0' "!STOP_${GMT}-b" '!QUIESCE_CLOSE' '!REFERENCE_RESTORED' "OUTPUT_BATTERY_${GMT}-a_OK n_ok=16" \
  "RATES_${GMT}-b_OK n_ok=8" "@container.${GMT}-b" "@!container.${Q38P}-a" '@!reference_up'

echo "== POS_REASONING_FIELD: an answer whole in the reasoning field is a real generation"
# The chat protocol at the tag names the field "reasoning" and renames the
# deprecated "reasoning_content" on the way out: the fourth host launch's
# gemma answer came whole in it, and a reader of the other two names judged
# the generation empty.
mk_state reference-model
echo "$Q4P-a" >"$ST/gen_reasoning"
run reasoning_field
expect POS_REASONING_FIELD 0 "OUTPUT_BATTERY_${Q4P}-a_OK n_ok=17" "NONTEXT_${Q4P}-a_OK n_ok=2 loop=0,0 same=0" 'RUNNER_SUMMARY ok=121 fail=0'
echo "== POS_NOREF: the no-reference posture (D-27): no incumbent, the port free, the close stops the engine"
# The same single posture in both postures: the no-reference leg's green
# count is the reference leg's minus four (the identity, the stop, the
# restore, the generation) plus two (NO_REFERENCE, CHAIN_STOPPED).
mk_state reference-model
POSTURES=$Q38P
run ref_single
POSTURES=
ok_ref=$(grep -o -E 'RUNNER_SUMMARY ok=[0-9]+' <<<"$OUT" | grep -o -E '[0-9]+$')
mk_state reference-model
rm -f "$ST/reference_up"
NOREF=1
POSTURES=$Q38P
run noref_stop
NOREF='' POSTURES=''
ok_noref=$(grep -o -E 'RUNNER_SUMMARY ok=[0-9]+' <<<"$OUT" | grep -o -E '[0-9]+$')
if [ -n "$ok_ref" ] && [ -n "$ok_noref" ] && [ "$ok_noref" -eq $((ok_ref - 2)) ]; then
  echo "POS_NOREF_COUNT: _OK ref=$ok_ref noref=$ok_noref"
  ok=$((ok + 1))
else
  echo "POS_NOREF_COUNT: FAIL -- reference ok=$ok_ref, no-reference ok=$ok_noref, expected reference minus 2"
  bad=$((bad + 1))
fi
expect POS_NOREF 0 'NO_REFERENCE_OK port=free' '!REFERENCE_IDENTITY' '!REFERENCE_STOP' '!REFERENCE_RESTORED' \
  'CHAIN_STOPPED_OK device=free' "RUNNER_SUMMARY ok=$ok_noref fail=0" "@!container.$Q38P-b" '@!reference_up'

echo "== NEG_NOREF_PORT: no reference named, but an engine answers the port"
mk_state reference-model
NOREF=1
POSTURES=$Q38P
run noref_port_held
NOREF='' POSTURES=''
expect NEG_NOREF_PORT 3 'PREFLIGHT: FAIL port_held_by_reference-model' 'RUNNER_SUMMARY ok=3 fail=1' '!PREFLIGHT_OK' \
  '@reference_up' "@!container.$Q38P-a" '!NO_REFERENCE'

echo "== NEG_REF_PARTIAL: one of the three reference inputs alone"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_REFERENCE_CONTAINER=reference-stub)
NOREF=1
run noref_partial
EXTRA_ENV=() NOREF=''
expect NEG_REF_PARTIAL 3 'PREFLIGHT: FAIL reference_contract_partial_1' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' \
  '@reference_up' "@!container.$Q38P-a"

echo "== NEG_CHAIN_RESTORE_NOREF: CHAIN=restore without a reference engine"
mk_state reference-model
rm -f "$ST/reference_up"
NOREF=1 NOREF_CHAIN=restore
run noref_chain_restore
NOREF='' NOREF_CHAIN=''
expect NEG_CHAIN_RESTORE_NOREF 3 'PREFLIGHT: FAIL CHAIN_restore_needs_reference' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' \
  "@!container.$Q38P-a"

echo "== NEG_CHAIN_STOP_REF: CHAIN=stop with a reference engine"
mk_state reference-model
CHAIN=stop
run ref_chain_stop
CHAIN=restore
expect NEG_CHAIN_STOP_REF 3 'PREFLIGHT: FAIL CHAIN_stop_with_reference' 'RUNNER_SUMMARY ok=0 fail=1' '!PREFLIGHT_OK' \
  '@reference_up' "@!container.$Q38P-a"

echo "== DEFECT_NOREF_GATE: a runner without the free-port refusal passes the preflight beside an unnamed engine"
# The copy drops the free-port refusal; the count assertion pins the deletion
# to exactly that line. Over the stubs the copy then passes the preflight
# dishonestly (NO_REFERENCE port=free while the unnamed engine answers) and
# stops at the pre-boot device wait: the stub xpu-smi reports the device
# held while that engine stands, and nothing stops it. No posture boots; the
# close stops nothing and reports the device free. The arm expects exactly
# that shape -- the refusal absent, the leg past the preflight -- which the
# gated runner never shows (it refuses at the preflight: rc=3, ok=3 fail=1).
# shellcheck disable=SC2016
grep -v -F -x -- '    [ -z "$id" ] || refuse "port_held_by_${id}"' "$REPO_RUNNER" >"$WORK/no_port_gate.sh"
n_port=$(( $(grep -c '' "$REPO_RUNNER") - $(grep -c '' "$WORK/no_port_gate.sh") ))
if cmp -s "$REPO_RUNNER" "$WORK/no_port_gate.sh" || [ "$n_port" -ne 1 ]; then
  echo "DEFECT_NOREF_GATE: FAIL -- the copy differs by $n_port lines, expected 1"
  bad=$((bad + 1))
else
  SCRIPT="$WORK/no_port_gate.sh"
  mk_state reference-model
  NOREF=1
  POSTURES=$Q38P
  run noref_port_gate_defect
  NOREF='' POSTURES=''
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NOREF_GATE_CENSUS 1 'NO_REFERENCE_OK port=free' 'PREFLIGHT_OK' \
    "QUIESCE_${Q38P}-a: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'CHAIN_STOPPED_OK device=free' \
    'RUNNER_SUMMARY ok=8 fail=2' '!port_held_by' "@!container.${Q38P}-a" '@reference_up'
fi

echo "== POS_REFERENCE: the three gemma postures in one leg; the -it posture's answers are descriptions"
# The posture outside the table runs only when it is named. Its two answers
# are no loop and not one text, so its lane is green with their shape on the
# verdict line; every gemma posture takes the text-only control. The exact
# stdout of the leg, then the records the bank will hold.
mk_state reference-model
POSTURES="$GMP $GMT $GMI"
run reference
REFERENCE_EXPECTED=$(cat <<EOF
BENCH_CLIENT_OK
NONTEXT_ASSETS_OK
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
FACES battery nontext census guided bench
MODEL_gemma4-31b_OK
MODEL_gemma4-31b-it_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
QUIESCE_${GMP}-a_OK
BOOT_${GMP}-a_OK
BATTERY_REPEAT_${GMP}-a greedy_same=8/8 differs=-
OUTPUT_BATTERY_${GMP}-a_OK n_ok=16
NONTEXT_${GMP}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${GMP}-a image_same=1 video_same=1
POSTURE_FLAGS_${GMP}-a_OK
ENGINE_CONFIG_${GMP}-a version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=none
STRUCTURED_OUTPUTS_${GMP}-a backend=auto disable_any_whitespace=False
STOP_${GMP}-a_OK
QUIESCE_${GMP}-c_OK
BOOT_${GMP}-c_OK
GUIDED_JSON_${GMP}-c_OK
GUIDED_REGEX_${GMP}-c_OK
GUIDED_CHOICE_${GMP}-c_OK
GUIDED_COMPACT_${GMP}-c_OK
POSTURE_FLAGS_${GMP}-c_OK
ENGINE_CONFIG_${GMP}-c version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=none
STRUCTURED_OUTPUTS_${GMP}-c backend=xgrammar disable_any_whitespace=True
STOP_${GMP}-c_OK
QUIESCE_${GMP}-b_OK
BOOT_${GMP}-b_OK
RATES_${GMP}-b_OK n_ok=8
RATE_${GMP}_solo mean_tok_s=20 runs=2
RATE_${GMP}_agg mean_tok_s=102.4 runs=2
RATE_${GMP}_prefill8k mean_tok_s=1000 runs=2
RATE_${GMP}_prefill32k mean_tok_s=1000 runs=2
STOP_${GMP}-b_OK
QUIESCE_${GMT}-a_OK
BOOT_${GMT}-a_OK
BATTERY_REPEAT_${GMT}-a greedy_same=8/8 differs=-
OUTPUT_BATTERY_${GMT}-a_OK n_ok=16
NONTEXT_${GMT}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${GMT}-a image_same=1 video_same=1
POSTURE_FLAGS_${GMT}-a_OK
ENGINE_CONFIG_${GMT}-a version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=none
STRUCTURED_OUTPUTS_${GMT}-a backend=auto disable_any_whitespace=False
STOP_${GMT}-a_OK
QUIESCE_${GMT}-c_OK
BOOT_${GMT}-c_OK
GUIDED_JSON_${GMT}-c_OK
GUIDED_REGEX_${GMT}-c_OK
GUIDED_CHOICE_${GMT}-c_OK
GUIDED_COMPACT_${GMT}-c_OK
POSTURE_FLAGS_${GMT}-c_OK
ENGINE_CONFIG_${GMT}-c version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=fp8 speculative=none
STRUCTURED_OUTPUTS_${GMT}-c backend=xgrammar disable_any_whitespace=True
STOP_${GMT}-c_OK
QUIESCE_${GMT}-b_OK
BOOT_${GMT}-b_OK
RATES_${GMT}-b_OK n_ok=8
RATE_${GMT}_solo mean_tok_s=20 runs=2
RATE_${GMT}_agg mean_tok_s=102.4 runs=2
RATE_${GMT}_prefill8k mean_tok_s=1000 runs=2
RATE_${GMT}_prefill32k mean_tok_s=1000 runs=2
STOP_${GMT}-b_OK
QUIESCE_${GMI}-a_OK
BOOT_${GMI}-a_OK
BATTERY_REPEAT_${GMI}-a greedy_same=9/9 differs=-
OUTPUT_BATTERY_${GMI}-a_OK n_ok=17
NONTEXT_${GMI}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${GMI}-a image_same=1 video_same=1
POSTURE_FLAGS_${GMI}-a_OK
ENGINE_CONFIG_${GMI}-a version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=none
STRUCTURED_OUTPUTS_${GMI}-a backend=auto disable_any_whitespace=False
STOP_${GMI}-a_OK
QUIESCE_${GMI}-c_OK
BOOT_${GMI}-c_OK
GUIDED_JSON_${GMI}-c_OK
GUIDED_REGEX_${GMI}-c_OK
GUIDED_CHOICE_${GMI}-c_OK
GUIDED_COMPACT_${GMI}-c_OK
POSTURE_FLAGS_${GMI}-c_OK
ENGINE_CONFIG_${GMI}-c version=v0.36.0rc1 enforce_eager=True cudagraph_mode=${NONE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=none
STRUCTURED_OUTPUTS_${GMI}-c backend=xgrammar disable_any_whitespace=True
STOP_${GMI}-c_OK
QUIESCE_${GMI}-b_OK
BOOT_${GMI}-b_OK
RATES_${GMI}-b_OK n_ok=8
RATE_${GMI}_solo mean_tok_s=20 runs=2
RATE_${GMI}_agg mean_tok_s=102.4 runs=2
RATE_${GMI}_prefill8k mean_tok_s=1000 runs=2
RATE_${GMI}_prefill32k mean_tok_s=1000 runs=2
STOP_${GMI}-b_OK
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
KERNEL_RINGS dropped reason=clean
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=66 fail=0
EOF
)
expect_exact POS_REFERENCE 0 "$REFERENCE_EXPECTED"
ref_ok=1
ref_check() {  # ref_check <label> <want> <got>
  if [ "$2" != "$3" ]; then echo "POS_REFERENCE_FILES: FAIL -- $1: got $3, expected $2"; ref_ok=0; fi
}
ref_check "the -it checkpoint's chat template census" file "$(sed -n 's/^chat_template=//p' "$LEG/preflight/model_gemma4-31b-it.txt")"
ref_check "the base checkpoint's chat template census" none "$(sed -n 's/^chat_template=//p' "$LEG/preflight/model_gemma4-31b.txt")"
ref_check "the -it image shape" "image chars=32 period=32 loop=0 tokens=8 finish=none" "$(sed -n '1p' "$LEG/$GMI/a/nontext/answers.txt")"
ref_check "the -it video shape" "video chars=30 period=30 loop=0 tokens=7 finish=none" "$(sed -n '2p' "$LEG/$GMI/a/nontext/answers.txt")"
ref_check "the -it control shape" "control chars=13 period=13 loop=0 tokens=8 finish=none" "$(sed -n '3p' "$LEG/$GMI/a/nontext/answers.txt")"
ref_check "the published base posture's control shape" "control chars=13 period=13 loop=0 tokens=8 finish=none" "$(sed -n '3p' "$LEG/$GMP/a/nontext/answers.txt")"
ref_check "the target base posture's control shape" "control chars=13 period=13 loop=0 tokens=8 finish=none" "$(sed -n '3p' "$LEG/$GMT/a/nontext/answers.txt")"
ref_check "the -it battery's thinking requests" 1 "$(find "$LEG/$GMI/a/battery" -maxdepth 1 -name '*_thinking_request.json' 2>/dev/null | wc -l)"
ref_check "the -it sampled requests at the gemma card's recipe" 8 "$(recipe_count "$GMI" gemma)"
ref_check "the -it client's runs with trust-remote-code" 8 "$(grep -l -F -- '--trust-remote-code' "$LEG/$GMI/b/bench/"*_cmd.txt 2>/dev/null | wc -l)"
it_args=$(sed -n '/^args:$/,/^env:$/p' "$LEG/$GMI/posture.txt" | tr '\n' ' ')
for want in '--tensor-parallel-size 2 --quantization fp8_per_tensor' '--enable-auto-tool-choice --tool-call-parser gemma4 --reasoning-parser gemma4' '--max-model-len 5120 --chat-template examples/tool_chat_template_gemma4.jinja'; do
  case "$it_args" in *"$want"*) ;; *) echo "POS_REFERENCE_FILES: FAIL -- the -it posture is served without: $want"; ref_ok=0 ;; esac
done
if [ "$ref_ok" = 1 ]; then
  echo "POS_REFERENCE_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_MXONLINE: the two online-quantization postures, named through VLLM_TEST_XPU_POSTURES"
# The off-leg postures of the quantization lanes (the plan's P5 table): the
# base checkpoint served at the tag's own shorthands, the serving shape of
# the target posture with the weights axis alone. Both run in one named leg;
# the model census sees the one checkpoint both serve, and every posture
# records the arguments its name claims -- the shorthand present, the KV
# override, the linear-backend pin and the eager override absent (a posture
# that drifted off the stock shape would boot green over these stubs and
# measure the wrong lane on the hardware).
mk_state reference-model
POSTURES="$Q38M8 $Q38M4"
run mxonline
mx_segment() {  # mx_segment <posture>: the exact lines of one online posture's leg
  cat <<EOF
QUIESCE_${1}-a_OK
BOOT_${1}-a_OK
BATTERY_REPEAT_${1}-a greedy_same=9/9 differs=-
OUTPUT_BATTERY_${1}-a_OK n_ok=17
NONTEXT_${1}-a_OK n_ok=2 loop=0,0 same=0
NONTEXT_REPEAT_${1}-a image_same=1 video_same=1
POSTURE_FLAGS_${1}-a_OK
ENGINE_CONFIG_${1}-a version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=mtp:3
STRUCTURED_OUTPUTS_${1}-a backend=auto disable_any_whitespace=False
STOP_${1}-a_OK
QUIESCE_${1}-c_OK
BOOT_${1}-c_OK
GUIDED_JSON_${1}-c_OK
GUIDED_REGEX_${1}-c_OK
GUIDED_CHOICE_${1}-c_OK
GUIDED_COMPACT_${1}-c_OK
POSTURE_FLAGS_${1}-c_OK
ENGINE_CONFIG_${1}-c version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=auto speculative=mtp:3
STRUCTURED_OUTPUTS_${1}-c backend=xgrammar disable_any_whitespace=True
STOP_${1}-c_OK
QUIESCE_${1}-b_OK
BOOT_${1}-b_OK
RATES_${1}-b_OK n_ok=8
RATE_${1}_solo mean_tok_s=20 runs=2
RATE_${1}_agg mean_tok_s=102.4 runs=2
RATE_${1}_prefill8k mean_tok_s=1000 runs=2
RATE_${1}_prefill32k mean_tok_s=1000 runs=2
STOP_${1}-b_OK
EOF
}
MXONLINE_EXPECTED=$(cat <<EOF
BENCH_CLIENT_OK
NONTEXT_ASSETS_OK
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
FACES battery nontext census guided bench
MODEL_qwen3.8-27b_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
$(mx_segment "$Q38M8")
$(mx_segment "$Q38M4")
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
KERNEL_RINGS dropped reason=clean
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=47 fail=0
EOF
)
expect_exact POS_MXONLINE 0 "$MXONLINE_EXPECTED"
mx_ok=1
mx_check() {  # mx_check <label> <want> <got>
  if [ "$2" != "$3" ]; then echo "POS_MXONLINE_FILES: FAIL -- $1: got $3, expected $2"; mx_ok=0; fi
}
mx_posture_args() {  # mx_posture_args <posture> <shorthand>: the posture's recorded arguments
  local name=$1 shorthand=$2 args
  args=$(sed -n '/^args:$/,/^env:$/p' "$LEG/$name/posture.txt" | tr '\n' ' ')
  # The model name is the posture file's own header line -- the runner
  # prints model= there (run_battery.sh:1397, the posture write); the MX
  # postures' serve arguments carry no --model, so the want reads the
  # whole file, never the args slice alone.
  if ! grep -qxF -- 'model=/models/qwen3.8-27b' "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_MXONLINE_FILES: FAIL -- $name is served without: model=/models/qwen3.8-27b"
    mx_ok=0
  fi
  for want in "--tensor-parallel-size 2 --quantization $shorthand" \
    '--enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3' \
    '--mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64' \
    '--speculative-config {"method":"mtp","num_speculative_tokens":3}'; do
    case "$args" in *"$want"*) ;; *) echo "POS_MXONLINE_FILES: FAIL -- $name is served without: $want"; mx_ok=0 ;; esac
  done
  for absent in --kv-cache-dtype --linear-backend --enforce-eager --trust-remote-code --chat-template; do
    if grep -qxF -- "$absent" "$LEG/$name/posture.txt" 2>/dev/null; then
      echo "POS_MXONLINE_FILES: FAIL -- $name is served with: $absent"
      mx_ok=0
    fi
  done
  if ! grep -qxF -- 'VLLM_USE_RUST_FRONTEND=1' "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_MXONLINE_FILES: FAIL -- $name is served without its environment entry"
    mx_ok=0
  fi
  if [ "$(recipe_count "$name" qwen)" -ne 8 ]; then
    echo "POS_MXONLINE_FILES: FAIL -- $name sampled requests at the Qwen card's non-thinking recipe: $(recipe_count "$name" qwen), expected 8"
    mx_ok=0
  fi
  n_trc=$(grep -l -F -- '--trust-remote-code' "$LEG/$name/b/bench/"*_cmd.txt 2>/dev/null | wc -l)
  if [ "$n_trc" -ne 0 ]; then
    echo "POS_MXONLINE_FILES: FAIL -- $name's client carries --trust-remote-code in $n_trc runs"
    mx_ok=0
  fi
}
mx_posture_args "$Q38M8" mxfp8
mx_posture_args "$Q38M4" mxfp4
mx_check "the base checkpoint's chat template census" file "$(sed -n 's/^chat_template=//p' "$LEG/preflight/model_qwen3.8-27b.txt")"
mx_check "the base checkpoint's quantization-config census" none "$(sed -n 's/^quant_method=//p' "$LEG/preflight/model_qwen3.8-27b.txt")"
if [ "$mx_ok" = 1 ]; then
  echo "POS_MXONLINE_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_MXKV: the two MX-KV on-leg postures, named through VLLM_TEST_XPU_POSTURES"
# The XP-09 lane's on-leg postures: the FP8 checkpoint served at the
# lane's own KV dtypes, the target posture's serving shape with the
# KV axis alone changed. Both run in one named leg at the on-leg face
# set battery,census,bench (the on-leg question: the greedy
# generations, the config census, the rate lanes; no non-text, no
# guided); the model census sees the one checkpoint both serve, and
# every posture records the arguments its name claims -- the KV dtype
# present with the lane's value, the target's own arguments
# byte-carried, the eager override and the weights axis absent (a
# posture that drifted off the target shape would boot green over
# these stubs and measure the wrong lane on the hardware).
mk_state reference-model
POSTURES="$Q38KV8 $Q38KV4"
FACES=battery,census,bench
run mxkv
mxkv_segment() {  # mxkv_segment <posture> <dtype>: the exact lines of one MX-KV posture's leg
  cat <<EOF
QUIESCE_${1}-a_OK
BOOT_${1}-a_OK
BATTERY_REPEAT_${1}-a greedy_same=9/9 differs=-
OUTPUT_BATTERY_${1}-a_OK n_ok=17
POSTURE_FLAGS_${1}-a_OK
ENGINE_CONFIG_${1}-a version=v0.36.0rc1 enforce_eager=False cudagraph_mode=${PIECEWISE} use_breakable_cudagraph=None kv_cache_dtype=${2} speculative=mtp:3
STRUCTURED_OUTPUTS_${1}-a backend=auto disable_any_whitespace=False
STOP_${1}-a_OK
QUIESCE_${1}-b_OK
BOOT_${1}-b_OK
RATES_${1}-b_OK n_ok=8
RATE_${1}_solo mean_tok_s=20 runs=2
RATE_${1}_agg mean_tok_s=102.4 runs=2
RATE_${1}_prefill8k mean_tok_s=1000 runs=2
RATE_${1}_prefill32k mean_tok_s=1000 runs=2
STOP_${1}-b_OK
EOF
}
MXONLINE_EXPECTED=$(cat <<EOF
BENCH_CLIENT_OK
NONTEXT_ASSETS_OK
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
FACES battery census bench
MODEL_qwen3.8-27b-fp8_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
$(mxkv_segment "$Q38KV8" mxfp8)
$(mxkv_segment "$Q38KV4" mxfp4)
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
KERNEL_RINGS dropped reason=clean
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=29 fail=0
EOF
)
expect_exact POS_MXKV 0 "$MXONLINE_EXPECTED"
mxkv_ok=1
mxkv_posture_args() {  # mxkv_posture_args <posture> <dtype>: the posture's recorded arguments
  local name=$1 dtype=$2 args
  args=$(sed -n '/^args:$/,/^env:$/p' "$LEG/$name/posture.txt" | tr '\n' ' ')
  # The model name is the posture file's own header line -- the runner
  # prints model= there (run_battery.sh:1397, the posture write); the MX
  # postures' serve arguments carry no --model, so the want reads the
  # whole file, never the args slice alone.
  if ! grep -qxF -- 'model=/models/qwen3.8-27b-fp8' "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_MXKV_FILES: FAIL -- $name is served without: model=/models/qwen3.8-27b-fp8"
    mxkv_ok=0
  fi
  for want in '--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3' \
    "--mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype $dtype" \
    '--speculative-config {"method":"mtp","num_speculative_tokens":3}'; do
    case "$args" in *"$want"*) ;; *) echo "POS_MXKV_FILES: FAIL -- $name is served without: $want"; mxkv_ok=0 ;; esac
  done
  # the drift-catch the seat census owes the stock rows: the f32-head knob
  # belongs to the _headf32 postures alone; a stock row that ever carries
  # it would change the certified lanes' serving bytes
  for absent in --enforce-eager --trust-remote-code --chat-template --quantization --linear-backend --hf-overrides; do
    if grep -qxF -- "$absent" "$LEG/$name/posture.txt" 2>/dev/null; then
      echo "POS_MXKV_FILES: FAIL -- $name is served with: $absent"
      mxkv_ok=0
    fi
  done
  if ! grep -qxF -- 'VLLM_USE_RUST_FRONTEND=1' "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_MXKV_FILES: FAIL -- $name is served without its environment entry"
    mxkv_ok=0
  fi
  if [ "$(recipe_count "$name" qwen)" -ne 8 ]; then
    echo "POS_MXKV_FILES: FAIL -- $name sampled requests at the Qwen card's non-thinking recipe: $(recipe_count "$name" qwen), expected 8"
    mxkv_ok=0
  fi
  n_trc=$(grep -l -F -- '--trust-remote-code' "$LEG/$name/b/bench/"*_cmd.txt 2>/dev/null | wc -l)
  if [ "$n_trc" -ne 0 ]; then
    echo "POS_MXKV_FILES: FAIL -- $name's client carries --trust-remote-code in $n_trc runs"
    mxkv_ok=0
  fi
}
mxkv_posture_args "$Q38KV8" mxfp8
mxkv_posture_args "$Q38KV4" mxfp4
if [ "$mxkv_ok" = 1 ]; then
  echo "POS_MXKV_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_HEADF32: the two head-f32 measurement postures, named through VLLM_TEST_XPU_POSTURES"
# The XP-09 seat census's arms (.scratch/xp09_headf32_plan.md): the two
# MX-KV rows with upstream's f32-head knob (PR 107a03ba63) appended. The
# same on-leg face set as POS_MXKV over the same stub shape -- the
# engine's config line carries no head field, so the override's real-leg
# proof is the data itself (the grid census over the responses), never a
# boot-time census line. The args census pins the knob present on BOTH
# measurement rows; the stock arm above pins it absent from the stock
# rows -- the drift-catch both ways.
mk_state reference-model
POSTURES="$Q38KV8H $Q38KV4H"
FACES=battery,census,bench
run headf32
HEADF32_EXPECTED=$(cat <<EOF
BENCH_CLIENT_OK
NONTEXT_ASSETS_OK
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
FACES battery census bench
MODEL_qwen3.8-27b-fp8_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
$(mxkv_segment "$Q38KV8H" mxfp8)
$(mxkv_segment "$Q38KV4H" mxfp4)
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
KERNEL_RINGS dropped reason=clean
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=29 fail=0
EOF
)
expect_exact POS_HEADF32 0 "$HEADF32_EXPECTED"
headf32_ok=1
headf32_posture_args() {  # headf32_posture_args <posture> <dtype>: the measurement row's arguments
  local name=$1 dtype=$2 args
  args=$(sed -n '/^args:$/,/^env:$/p' "$LEG/$name/posture.txt" | tr '\n' ' ')
  # The model name is the posture file's own header line -- the runner
  # prints model= there (run_battery.sh's posture write); the MX
  # postures' serve arguments carry no --model, so the want reads the
  # whole file, never the args slice alone.
  if ! grep -qxF -- 'model=/models/qwen3.8-27b-fp8' "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_HEADF32_FILES: FAIL -- $name is served without: model=/models/qwen3.8-27b-fp8"
    headf32_ok=0
  fi
  for want in '--tensor-parallel-size 2 --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3' \
    "--mm-encoder-tp-mode data --max-model-len auto --max-num-seqs 64 --kv-cache-dtype $dtype" \
    '--speculative-config {"method":"mtp","num_speculative_tokens":3}' \
    '--hf-overrides {"head_dtype": "float32"}'; do
    case "$args" in *"$want"*) ;; *) echo "POS_HEADF32_FILES: FAIL -- $name is served without: $want"; headf32_ok=0 ;; esac
  done
  for absent in --enforce-eager --trust-remote-code --chat-template --quantization --linear-backend; do
    if grep -qxF -- "$absent" "$LEG/$name/posture.txt" 2>/dev/null; then
      echo "POS_HEADF32_FILES: FAIL -- $name is served with: $absent"
      headf32_ok=0
    fi
  done
  if ! grep -qxF -- 'VLLM_USE_RUST_FRONTEND=1' "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_HEADF32_FILES: FAIL -- $name is served without its environment entry"
    headf32_ok=0
  fi
  if [ "$(recipe_count "$name" qwen)" -ne 8 ]; then
    echo "POS_HEADF32_FILES: FAIL -- $name sampled requests at the Qwen card's non-thinking recipe: $(recipe_count "$name" qwen), expected 8"
    headf32_ok=0
  fi
  n_trc=$(grep -l -F -- '--trust-remote-code' "$LEG/$name/b/bench/"*_cmd.txt 2>/dev/null | wc -l)
  if [ "$n_trc" -ne 0 ]; then
    echo "POS_HEADF32_FILES: FAIL -- $name's client carries --trust-remote-code in $n_trc runs"
    headf32_ok=0
  fi
}
headf32_posture_args "$Q38KV8H" mxfp8
headf32_posture_args "$Q38KV4H" mxfp4
if [ "$headf32_ok" = 1 ]; then
  echo "POS_HEADF32_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_DHQ: the XP-18 draft-head-quantization measurement posture, named through VLLM_TEST_XPU_POSTURES"
# The XP-18 measurement arm (.scratch/xp18_plan.md): the stock qwen4
# target row with upstream's draft_lm_head_quantization fp8 knob
# appended to the speculative config -- the one-variable question
# against the banked XP-15 off leg. The same face set as POS_HEADF32
# over the qwen4 target's own stub shape: the engine's config line
# carries no draft-head field, so the knob's proof is the recorded
# arguments (the posture file's own --speculative-config line), never
# a boot-time census line; the args census pins the knob present on
# the measurement row and POS_GREEN_ARGS pins it absent from the
# stock rows -- the drift-catch both ways.
mk_state reference-model
POSTURES=$Q4DHQ
FACES=battery,census,bench
run dhq
DHQ_EXPECTED=$(cat <<EOF
BENCH_CLIENT_OK
NONTEXT_ASSETS_OK
GPU_COUNT_OK n=2
REFERENCE_IDENTITY_OK
FACES battery census bench
MODEL_qwen4-35b-a3b-fp8_OK
PREFLIGHT_OK
REFERENCE_STOP_OK
$(mxkv_segment "$Q4DHQ" fp8)
KERNEL_EVENTS_OK window=0 before=0 after=0 start=1000000 end=1000000 reboot=0
KERNEL_RINGS dropped reason=clean
QUIESCE_CLOSE_OK
REFERENCE_RESTORED_OK
REFERENCE_GENERATION_OK n_ok=1
RUNNER_SUMMARY ok=20 fail=0
EOF
)
expect_exact POS_DHQ 0 "$DHQ_EXPECTED"
dhq_ok=1
dhq_posture_args() {  # dhq_posture_args: the measurement row's recorded arguments
  local name=$1 args
  args=$(sed -n '/^args:$/,/^env:$/p' "$LEG/$name/posture.txt" | tr '\n' ' ')
  if ! grep -qxF -- 'model=/models/qwen4-35b-a3b-fp8' "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_DHQ_FILES: FAIL -- $name is served without: model=/models/qwen4-35b-a3b-fp8"
    dhq_ok=0
  fi
  for want in '--tensor-parallel-size 2 --trust-remote-code --enable-prefix-caching --max-model-len auto' \
    '--gpu-memory-utilization 0.96 --max-num-seqs 32 --enable-auto-tool-choice --tool-call-parser qwen4 --reasoning-parser qwen4' \
    '--kv-cache-dtype fp8' \
    '--speculative-config {"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true,"draft_lm_head_quantization":"fp8"}'; do
    case "$args" in *"$want"*) ;; *) echo "POS_DHQ_FILES: FAIL -- $name is served without: $want"; dhq_ok=0 ;; esac
  done
  for absent in --enforce-eager --hf-overrides --chat-template --quantization --linear-backend; do
    if grep -qxF -- "$absent" "$LEG/$name/posture.txt" 2>/dev/null; then
      echo "POS_DHQ_FILES: FAIL -- $name is served with: $absent"
      dhq_ok=0
    fi
  done
  if ! grep -qxF -- 'VLLM_USE_RUST_FRONTEND=1' "$LEG/$name/posture.txt" 2>/dev/null; then
    echo "POS_DHQ_FILES: FAIL -- $name is served without its environment entry"
    dhq_ok=0
  fi
  if [ "$(recipe_count "$name" qwen)" -ne 8 ]; then
    echo "POS_DHQ_FILES: FAIL -- $name sampled requests at the Qwen card's non-thinking recipe: $(recipe_count "$name" qwen), expected 8"
    dhq_ok=0
  fi
  n_trc=$(grep -l -F -- '--trust-remote-code' "$LEG/$name/b/bench/"*_cmd.txt 2>/dev/null | wc -l)
  if [ "$n_trc" -ne 8 ]; then
    echo "POS_DHQ_FILES: FAIL -- $name's client carries --trust-remote-code in $n_trc of 8 runs"
    dhq_ok=0
  fi
}
dhq_posture_args "$Q4DHQ"
if [ "$dhq_ok" = 1 ]; then
  echo "POS_DHQ_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== POS_CONTROL_LOOP: a base gemma posture's text-only control answers a loop"
# The fourth host leg's finding: the base checkpoint under the recipe's
# template answers the lane's prompt with a loop. The control is a record,
# never a verdict: the lane stays green and the loop is in answers.txt.
mk_state reference-model
POSTURES=$GMP
echo "$GMP-a" >"$ST/control_loop"
run control_loop
expect POS_CONTROL_LOOP 0 "NONTEXT_${GMP}-a_OK n_ok=2 loop=0,0 same=0" 'RUNNER_SUMMARY ok=29 fail=0'
if grep -qxF 'control chars=387 period=9 loop=1 tokens=128 finish=length' "$LEG/$GMP/a/nontext/answers.txt" \
  && grep -qxF 'chars=387 period=9 loop=1 tokens=128 finish=length' "$LEG/$GMP/a/nontext/control.txt"; then
  echo "POS_CONTROL_LOOP_RECORD: _OK"
  ok=$((ok + 1))
else
  echo "POS_CONTROL_LOOP_RECORD: FAIL -- the control's loop is not recorded: $(tr '\n' '|' <"$LEG/$GMP/a/nontext/answers.txt")"
  bad=$((bad + 1))
fi

echo "== NEG_DESCRIBE_LOOP: the -it posture's image answer is a loop"
# The judgement the reference posture exists for: a base-model loop behind
# the recipe's template is no description, whatever the status of its two
# requests. The lane is red with the shape and the word; the leg continues
# (a counting gate).
mk_state reference-model
POSTURES=$GMI
echo "$GMI-a" >"$ST/nontext_loop"
run describe_loop
expect NEG_DESCRIBE_LOOP 1 "NONTEXT_${GMI}-a: FAIL n_ok=2 of 2 loop=1,0 same=0 loop" "OUTPUT_BATTERY_${GMI}-a_OK n_ok=17" \
  'RUNNER_SUMMARY ok=28 fail=1' 'REFERENCE_RESTORED_OK' "@!container.${GMI}-b"
if grep -qxF 'image chars=387 period=9 loop=1 tokens=128 finish=length' "$LEG/$GMI/a/nontext/answers.txt" \
  && grep -qxF 'video chars=30 period=30 loop=0 tokens=7 finish=none' "$LEG/$GMI/a/nontext/answers.txt"; then
  echo "NEG_DESCRIBE_LOOP_SHAPE: _OK"
  ok=$((ok + 1))
else
  echo "NEG_DESCRIBE_LOOP_SHAPE: FAIL -- the shapes are not recorded: $(tr '\n' '|' <"$LEG/$GMI/a/nontext/answers.txt")"
  bad=$((bad + 1))
fi

echo "== NEG_DESCRIBE_SAME: the -it posture's two answers are one text"
# The fourth host leg's other shape, the image and the video byte for byte
# the same answer: two answers that do not differ describe no two assets.
mk_state reference-model
POSTURES=$GMI
echo "$GMI-a" >"$ST/nontext_same"
run describe_same
expect NEG_DESCRIBE_SAME 1 "NONTEXT_${GMI}-a: FAIL n_ok=2 of 2 loop=0,0 same=1 same" "OUTPUT_BATTERY_${GMI}-a_OK n_ok=17" \
  'RUNNER_SUMMARY ok=28 fail=1' 'REFERENCE_RESTORED_OK'

echo "== DEFECT_BATTERY: a runner without the answer gates' checks is seen"
# The copy deletes the two lines that judge an answer, in each of the three
# functions that issue a request (generate, battery_request, nontext_request):
# the line count must drop by exactly six, or the proof is about other
# bytes. Under the empty answer of NEG_BATTERY_EMPTY the copy passes it.
# shellcheck disable=SC2016
sed -e '/if \[ -z "\$text" \]; then echo "empty_text tokens=\$tokens"; return 1; fi/d' \
  -e '/if ! is_uint "\$tokens" || ! \[ "\$tokens" -gt 0 \]; then echo "tokens_\$tokens"; return 1; fi/d' \
  "$REPO_RUNNER" >"$WORK/defective.sh"
n_defect=$(( $(wc -l <"$REPO_RUNNER") - $(wc -l <"$WORK/defective.sh") ))
if [ "$n_defect" -ne 6 ]; then
  echo "DEFECT_BATTERY: FAIL -- the copy dropped $n_defect lines, not 6"
  bad=$((bad + 1))
else
  mk_state reference-model
  echo "$Q38T-a" >"$ST/gen_fail"
  POSTURES=$Q38T
  SCRIPT="$WORK/defective.sh"
  run defective
  SCRIPT=$REPO_RUNNER
  expect DEFECT_BATTERY 0 "OUTPUT_BATTERY_${Q38T}-a_OK n_ok=17" "NONTEXT_${Q38T}-a_OK n_ok=2 loop=0,0 same=0" 'RUNNER_SUMMARY ok=29 fail=0'
fi

echo "== DEFECT_BENCH: a runner that rates a run the client did not complete is seen"
# The copy lifts the completion condition off the rate: the arrays of a run
# the client ended one request short still yield a rate. The line count must
# hold, the gated form must be gone and the ungated form present once, or
# the proof is about other bytes. Under NEG_BENCH_FAIL_ONE's state the copy
# passes the short run.
# shellcheck disable=SC2016
sed -e 's|^      if \[ "\$completed" = "\$n" \] && \[ "\$failed" = 0 \]; then rate=\$(bench_rate "\$dir/\$stem\.json" "\$cell"); fi$|      rate=$(bench_rate "$dir/$stem.json" "$cell")|' \
  "$REPO_RUNNER" >"$WORK/ungated.sh"
# shellcheck disable=SC2016
n_ungated=$(grep -cF '  rate=$(bench_rate' "$WORK/ungated.sh")
# shellcheck disable=SC2016
n_gated=$(grep -cF 'then rate=$(bench_rate' "$WORK/ungated.sh")
if cmp -s "$REPO_RUNNER" "$WORK/ungated.sh" || [ "$n_ungated" -ne 1 ] || [ "$n_gated" -ne 0 ] \
  || [ "$(wc -l <"$REPO_RUNNER")" -ne "$(wc -l <"$WORK/ungated.sh")" ]; then
  echo "DEFECT_BENCH: FAIL -- the copy ungated $n_ungated lines and kept $n_gated, expected 1 and 0"
  bad=$((bad + 1))
else
  mk_state reference-model
  touch "$ST/bench_fail_one"
  POSTURES=$Q38T
  SCRIPT="$WORK/ungated.sh"
  run ungated
  SCRIPT=$REPO_RUNNER
  expect DEFECT_BENCH 0 "RATES_${Q38T}-b_OK n_ok=8" 'RUNNER_SUMMARY ok=29 fail=0'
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
  mk_state reference-model
  SCRIPT="$WORK/untruncated.sh"
  run mem_float
  SCRIPT=$REPO_RUNNER
  expect DEFECT_MEM_FLOAT 1 "QUIESCE_${Q38P}-a: FAIL timeout" 'QUIESCE_CLOSE: FAIL timeout' 'RUNNER_SUMMARY ok=12 fail=2'
fi

echo "== DEFECT_NO_MOUNT: a runner that serves a model path no mount covers is seen"
# The copy deletes the engine's container-line model mount (the one array
# element, not the benchmark client's own mount on its line); the line count
# must drop by exactly one, or the proof is about other bytes. The stub
# runtime gives the container its view: a model path no mount covers exits
# at once, so every posture's first boot is red.
# shellcheck disable=SC2016
sed -e '/^  --volume "\$MODEL_ROOT:\$MODEL_MOUNT:ro"$/d' "$REPO_RUNNER" >"$WORK/unmounted.sh"
n_mount=$(( $(wc -l <"$REPO_RUNNER") - $(wc -l <"$WORK/unmounted.sh") ))
if cmp -s "$REPO_RUNNER" "$WORK/unmounted.sh" || [ "$n_mount" -ne 1 ]; then
  echo "DEFECT_NO_MOUNT: FAIL -- the copy dropped $n_mount lines, not 1"
  bad=$((bad + 1))
else
  mk_state reference-model
  SCRIPT="$WORK/unmounted.sh"
  run unmounted
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_MOUNT 1 "QUIESCE_${Q38P}-a_OK" "BOOT_${Q38P}-a: FAIL container_exited" "BOOT_${Q38T}-a: FAIL container_exited" \
    "BOOT_${Q4P}-a: FAIL container_exited" "BOOT_${Q4T}-a: FAIL container_exited" "BOOT_${GMP}-a: FAIL container_exited" \
    "BOOT_${GMT}-a: FAIL container_exited" 'RUNNER_SUMMARY ok=19 fail=6' 'REFERENCE_RESTORED_OK' 'REFERENCE_GENERATION_OK n_ok=1'
  n_mounted=$(grep -l -F -- "--volume $MODELS:/models:ro" "$LEG"/*/a/docker_run.txt 2>/dev/null | wc -l)
  if [ "$n_mounted" -eq 0 ]; then
    echo "DEFECT_NO_MOUNT_LINE: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_MOUNT_LINE: FAIL -- $n_mounted container lines carry the model mount"
    bad=$((bad + 1))
  fi
fi

echo "== DEFECT_REASONING_FIELD: a runner that reads content and reasoning_content only is seen"
# The copy restores the earlier text filter in each of the three request
# functions; the count assertions pin the substitution to exactly those
# lines, or the proof is about other bytes. Under POS_REASONING_FIELD's
# answer the copy judges the battery empty.
# shellcheck disable=SC2016
sed -e 's/(.choices\[0\].message.reasoning \/\/ "") + //' "$REPO_RUNNER" >"$WORK/oldfilter.sh"
# shellcheck disable=SC2016
n_oldfilter=$(grep -c 'message\.reasoning //' "$WORK/oldfilter.sh")
n_newfilter=$(grep -cF '(.choices[0].message.content // "") + (.choices[0].message.reasoning_content // "")' "$WORK/oldfilter.sh")
if cmp -s "$REPO_RUNNER" "$WORK/oldfilter.sh" || [ "$n_oldfilter" -ne 0 ] || [ "$n_newfilter" -ne 3 ]; then
  echo "DEFECT_REASONING_FIELD: FAIL -- the copy still reads the reasoning field in $n_oldfilter lines and carries the old filter in $n_newfilter, expected 0 and 3"
  bad=$((bad + 1))
else
  mk_state reference-model
  echo "$Q4P-a" >"$ST/gen_reasoning"
  SCRIPT="$WORK/oldfilter.sh"
  run oldfilter
  SCRIPT=$REPO_RUNNER
  expect DEFECT_REASONING_FIELD 1 "OUTPUT_BATTERY_${Q4P}-a: FAIL n_ok=0 of 17 first=prompt00_greedy.empty_text tokens=8" \
    'RUNNER_SUMMARY ok=120 fail=1' 'REFERENCE_RESTORED_OK'
fi

echo "== DEFECT_NO_LOOP_CHECK: a runner whose description verdict never names a loop is seen"
# The copy empties the one assignment that names a looping answer; the counts
# pin the substitution to exactly that line. Under NEG_DESCRIBE_LOOP's state
# the copy prints the looping answer green, its loop on the verdict line.
# shellcheck disable=SC2016
sed -e 's/NONTEXT_VERDICT=loop$/NONTEXT_VERDICT=/' "$REPO_RUNNER" >"$WORK/noloopcheck.sh"
# shellcheck disable=SC2016
n_loopcopy=$(grep -c 'NONTEXT_VERDICT=loop' "$WORK/noloopcheck.sh")
if cmp -s "$REPO_RUNNER" "$WORK/noloopcheck.sh" || [ "$n_loopcopy" -ne 0 ] || [ "$(grep -c 'NONTEXT_VERDICT=loop' "$REPO_RUNNER")" -ne 1 ] \
  || [ "$(diff "$REPO_RUNNER" "$WORK/noloopcheck.sh" | grep -c '^<')" -ne 1 ] || ! bash -n "$WORK/noloopcheck.sh"; then
  echo "DEFECT_NO_LOOP_CHECK: FAIL -- the copy is not the runner without the loop verdict"
  bad=$((bad + 1))
else
  mk_state reference-model
  POSTURES=$GMI
  echo "$GMI-a" >"$ST/nontext_loop"
  SCRIPT="$WORK/noloopcheck.sh"
  run noloopcheck
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_LOOP_CHECK 0 "NONTEXT_${GMI}-a_OK n_ok=2 loop=1,0 same=0" 'RUNNER_SUMMARY ok=29 fail=0' \
    '!NONTEXT_'"${GMI}"'-a: FAIL'
fi

echo "== DEFECT_SPELLING: a runner that assigns a name its readers spell otherwise is seen"
# The first twin run's defect, kept as the proof of the variable census: the
# copy spells the two asset assignments the way those first bytes did, two
# letters apart from every reader, under a name the top of the script
# initialises empty (so nounset never fires and the redirect opens the
# empty string). The copy must differ in exactly those two lines and the
# census must name exactly those two names; the runner itself, none.
# shellcheck disable=SC2016
sed -e 's/^  NONTEXT_IMAGE=\$OUT\/preflight\/nontext_image.png$/  NONENTEXT_IMAGE=$OUT\/preflight\/nontext_image.png/' \
  -e 's/^  NONTEXT_VIDEO=\$OUT\/preflight\/nontext_video.mp4$/  NONENTEXT_VIDEO=$OUT\/preflight\/nontext_video.mp4/' \
  "$REPO_RUNNER" >"$WORK/misspelled.sh"
n_misspelled=$(grep -c -E '^  NONENTEXT_(IMAGE|VIDEO)=' "$WORK/misspelled.sh")
if cmp -s "$REPO_RUNNER" "$WORK/misspelled.sh" || [ "$n_misspelled" -ne 2 ]; then
  echo "DEFECT_SPELLING: FAIL -- the copy misspells $n_misspelled assignment lines, expected 2"
  bad=$((bad + 1))
else
  got=$(var_census "$WORK/misspelled.sh")
  if [ "$got" = "NONENTEXT_IMAGE
NONENTEXT_VIDEO" ]; then
    echo "DEFECT_SPELLING: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_SPELLING: FAIL -- the census names [$got] in the misspelled copy, expected the two asset names"
    bad=$((bad + 1))
  fi
fi
got=$(var_census "$REPO_RUNNER")
if [ -z "$got" ]; then
  echo "VAR_CENSUS: _OK"
  ok=$((ok + 1))
else
  echo "VAR_CENSUS: FAIL -- the runner assigns and never reads: $got"
  bad=$((bad + 1))
fi

# The copy drops one flag from the preflight's list while the command still
# passes it: the census must name that flag alone
sed -e 's/^  --percentile-metrics --trust-remote-code$/  --trust-remote-code/' "$REPO_RUNNER" >"$WORK/shortlist.sh"
if cmp -s "$REPO_RUNNER" "$WORK/shortlist.sh"; then
  echo "DEFECT_FLAG_SYNC: FAIL -- the copy did not change"
  bad=$((bad + 1))
else
  got=$(flag_sync "$WORK/shortlist.sh")
  if [ "$got" = "--percentile-metrics" ]; then
    echo "DEFECT_FLAG_SYNC: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_FLAG_SYNC: FAIL -- the census names [$got] in the short-list copy, expected --percentile-metrics"
    bad=$((bad + 1))
  fi
fi
got=$(flag_sync "$REPO_RUNNER")
if [ -z "$got" ]; then
  echo "FLAG_SYNC: _OK"
  ok=$((ok + 1))
else
  echo "FLAG_SYNC: FAIL -- bench_cell passes flags the list lacks: $got"
  bad=$((bad + 1))
fi

# The copy restores the second host leg's defect: the generator imports a
# class the tag never had (three sites of one literal); the census must name
# that one module.name alone, and the runner itself none
sed -e 's/RandomMultiModalDataset/RandomDatasetForMultimodal/g' "$REPO_RUNNER" >"$WORK/phantomname.sh"
n_phantom=$(grep -c 'RandomDatasetForMultimodal' "$WORK/phantomname.sh")
if cmp -s "$REPO_RUNNER" "$WORK/phantomname.sh" || [ "$n_phantom" -ne 3 ]; then
  echo "DEFECT_EMBEDDED_NAME: FAIL -- the copy carries the phantom name in $n_phantom lines, expected 3"
  bad=$((bad + 1))
else
  got=$(embed_census "$WORK/phantomname.sh")
  if [ "$got" = "vllm.benchmarks.datasets.datasets.RandomDatasetForMultimodal" ]; then
    echo "DEFECT_EMBEDDED_NAME: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_EMBEDDED_NAME: FAIL -- the census names [$got] in the phantom-name copy"
    bad=$((bad + 1))
  fi
fi
got=$(embed_census "$REPO_RUNNER")
n_embed=$(sed -n "/^[A-Z_]*_PROGRAM='/,/^'/p" "$REPO_RUNNER" | grep -c -E '^[[:space:]]*from vllm[A-Za-z0-9_.]* import [A-Za-z0-9_]+')
if [ -z "$got" ] && [ "$n_embed" -ge 3 ]; then
  echo "EMBEDDED_IMPORTS: _OK n=$n_embed"
  ok=$((ok + 1))
else
  echo "EMBEDDED_IMPORTS: FAIL -- the embedded programs import, and this tree lacks: $got (of $n_embed imports)"
  bad=$((bad + 1))
fi

echo "== DEFECT_NO_WINDOW: a copy of the runner whose published posture names no window is seen"
# The third host leg: the recipe's command names no window, upstream
# validated it on four cards, and on two cards at the default utilization the
# MTP head leaves 8.79 GiB against the 9.01 GiB one 262144-token sequence
# needs, so the stock engine refuses to start. The stub runtime models no
# memory: the copy boots green here, and only the argument census sees the
# missing window. The copy drops the one argument from the published
# posture's line; the count pins the edit to that line.
# shellcheck disable=SC2016
sed -e '/^    qwen3.8-27b-fp8_tp2_published)$/,/^      ;;$/ s/ --max-model-len auto//' "$REPO_RUNNER" >"$WORK/nowindow.sh"
n_window=$(( $(grep -o -F -- '--max-model-len' "$REPO_RUNNER" | wc -l) - $(grep -o -F -- '--max-model-len' "$WORK/nowindow.sh" | wc -l) ))
if cmp -s "$REPO_RUNNER" "$WORK/nowindow.sh" || [ "$n_window" -ne 1 ]; then
  echo "DEFECT_NO_WINDOW: FAIL -- the copy dropped $n_window window flags, expected 1"
  bad=$((bad + 1))
else
  mk_state reference-model
  SCRIPT="$WORK/nowindow.sh"
  run nowindow
  SCRIPT=$REPO_RUNNER
  expect_exact DEFECT_NO_WINDOW 0 "$GREEN_EXPECTED"
  got=$(pos_args_census "$LEG")
  if [ "$got" = "POS_GREEN_ARGS: FAIL -- $Q38P is served without: --max-model-len" ]; then
    echo "DEFECT_NO_WINDOW_CENSUS: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_WINDOW_CENSUS: FAIL -- the census says [$got] over the no-window leg"
    bad=$((bad + 1))
  fi
fi

echo "== DEFECT_NO_SEQS: a copy of the runner whose target posture names no sequence bound is seen"
# The same leg, one posture later: with the MTP graphs the capture leaves
# 3.32 GiB and 127 Mamba blocks against the default max_num_seqs of 256, and
# the engine raises under full decode graphs. The copy drops the one argument
# from the target posture's line; the stubs boot it green, and only the
# argument census sees it.
# shellcheck disable=SC2016
sed -e '/^    qwen3.8-27b-fp8_tp2_target)$/,/^      ;;$/ s/ --max-num-seqs 64//' "$REPO_RUNNER" >"$WORK/noseqs.sh"
n_seqs=$(( $(grep -o -F -- '--max-num-seqs' "$REPO_RUNNER" | wc -l) - $(grep -o -F -- '--max-num-seqs' "$WORK/noseqs.sh" | wc -l) ))
if cmp -s "$REPO_RUNNER" "$WORK/noseqs.sh" || [ "$n_seqs" -ne 1 ]; then
  echo "DEFECT_NO_SEQS: FAIL -- the copy dropped $n_seqs sequence bounds, expected 1"
  bad=$((bad + 1))
else
  mk_state reference-model
  SCRIPT="$WORK/noseqs.sh"
  run noseqs
  SCRIPT=$REPO_RUNNER
  expect_exact DEFECT_NO_SEQS 0 "$GREEN_EXPECTED"
  got=$(pos_args_census "$LEG")
  if [ "$got" = "POS_GREEN_ARGS: FAIL -- $Q38T is served without: --max-num-seqs" ]; then
    echo "DEFECT_NO_SEQS_CENSUS: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_SEQS_CENSUS: FAIL -- the census says [$got] over the no-seqs leg"
    bad=$((bad + 1))
  fi
fi

echo "== DEFECT_ARG_ASSET: a copy of the runner whose asset rides jq's argument list is seen"
# The third host leg: the video's base64 (197756 bytes) rode jq's command
# line, Linux caps one argument at 128 KiB, jq died with "Argument list too
# long", the request file was one byte and the server answered 400. The copy
# carries the construction the leg ran, over the stubs' real asset sizes: the
# class reproduces here, every posture's video lane reds with the leg's own
# line, and the image lanes stay green (5496 bytes fit). The old lines are
# passed through the environment: awk -v would expand their backslashes.
OLD_BODY=$(cat <<'EOF'
  body=$(jq -nc --arg m "$model" --arg part "$part" --arg url "data:$mime;base64,$(base64 < "$asset" | tr -d '\n')" \
    '{model: $m, messages: [{role: "user", content: [{type: "text", text: "Describe what you see in one sentence."}, ({type: $part} + {($part): {url: $url}})]}], max_tokens: 128, temperature: 0, chat_template_kwargs: {enable_thinking: false}}')
EOF
)
if ! OLD_BODY=$OLD_BODY awk '
  /^  body=\$\(base64 < "\$asset" \| jq -Rnc/ { print ENVIRON["OLD_BODY"]; skip = 1; next }
  skip == 1 { skip = 0; if ($0 !~ /^    .\{model: \$m, messages: /) off = 1; next }
  { print }
  END { exit off }
' "$REPO_RUNNER" >"$WORK/argasset.sh" || cmp -s "$REPO_RUNNER" "$WORK/argasset.sh" \
  || [ "$(grep -c -F -- '--arg url "data:' "$WORK/argasset.sh")" -ne 1 ] \
  || [ "$(grep -c -F '[inputs]' "$WORK/argasset.sh")" -ne 0 ] || ! bash -n "$WORK/argasset.sh"; then
  echo "DEFECT_ARG_ASSET: FAIL -- the copy is not the runner with the argument-list construction"
  bad=$((bad + 1))
else
  mk_state reference-model
  SCRIPT="$WORK/argasset.sh"
  run argasset
  SCRIPT=$REPO_RUNNER
  expect DEFECT_ARG_ASSET 1 \
    "NONTEXT_$Q38P-a: FAIL n_ok=1 of 2 video=http_400 loop=0,0 same=0" \
    "NONTEXT_$Q38T-a: FAIL n_ok=1 of 2 video=http_400 loop=0,0 same=0" \
    "NONTEXT_$Q4P-a: FAIL n_ok=1 of 2 video=http_400 loop=0,0 same=0" \
    "NONTEXT_$Q4T-a: FAIL n_ok=1 of 2 video=http_400 loop=0,0 same=0" \
    "NONTEXT_$GMP-a: FAIL n_ok=1 of 2 video=http_400 loop=0,0 same=0" \
    "NONTEXT_$GMT-a: FAIL n_ok=1 of 2 video=http_400 loop=0,0 same=0"
  n_e2big=$(printf '%s\n' "$OUT" | grep -c 'Argument list too long')
  # every non-text request of a posture refuses once: the lane's first pass
  # and its D-35 in-boot repeat build the body at the same jq site, and
  # the repeat is a record, never a lane -- the summary counts the six
  # lanes alone; the multiplier is the copy's own request sites
  n_nt=$(grep -c -E '^[[:space:]]*run_nontext ' "$WORK/argasset.sh")
  read -r g_ok g_fail < <(printf '%s\n' "$GREEN_EXPECTED" | sed -n 's/^RUNNER_SUMMARY ok=\([0-9]*\) fail=\([0-9]*\)$/\1 \2/p')
  # each video request of the copy is the write site's newline alone -- one
  # byte, the third host leg's own size, never an empty file
  if [ "$n_e2big" -eq $((6 * n_nt)) ] && printf '%s\n' "$OUT" | grep -qxF "RUNNER_SUMMARY ok=$((g_ok - 6)) fail=$((g_fail + 6))" \
    && [ "$(wc -c <"$LEG/$Q4T/a/nontext/video_url_request.json")" -eq 1 ] \
    && [ "$(wc -c <"$LEG/$Q4T/a/nontext_repeat/video_url_request.json")" -eq 1 ] \
    && asset_whole "$LEG/$Q4T/a/nontext/image_url_request.json" 'data:image/png;base64,' "$LEG/preflight/nontext_image.png" \
    && ! asset_whole "$LEG/$Q4T/a/nontext/video_url_request.json" 'data:video/mp4;base64,' "$LEG/preflight/nontext_video.mp4"; then
    echo "DEFECT_ARG_ASSET_CLASS: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_ARG_ASSET_CLASS: FAIL -- jq's refusals $n_e2big of $((6 * n_nt)); the summary [$(printf '%s\n' "$OUT" | grep '^RUNNER_SUMMARY')]; the video requests $(wc -c <"$LEG/$Q4T/a/nontext/video_url_request.json" 2>/dev/null) and $(wc -c <"$LEG/$Q4T/a/nontext_repeat/video_url_request.json" 2>/dev/null) bytes"
    bad=$((bad + 1))
  fi
fi

echo "== DEFECT_NO_TEMPLATE: a copy of the runner whose gemma postures name no template is seen"
# The third host leg: the base release ships no chat template and no posture
# passed one, so the stock server refused its image request with its own
# 400. The copy drops the flag from the two gemma postures; over the stubs'
# stock rule both base gemma lanes red with that answer and the four Qwen
# lanes stay green; the third line that passes a template is the -it
# posture's, outside the default battery.
sed -e '/^      P_ARGS=(/s| --chat-template examples/tool_chat_template_gemma4.jinja||' "$REPO_RUNNER" >"$WORK/notemplate.sh"
if [ "$(diff "$REPO_RUNNER" "$WORK/notemplate.sh" | grep -c '^<')" -ne 3 ] \
  || [ "$(grep -c -E '^      P_ARGS=\(.*--chat-template' "$WORK/notemplate.sh")" -ne 0 ] || ! bash -n "$WORK/notemplate.sh"; then
  echo "DEFECT_NO_TEMPLATE: FAIL -- the copy is not the runner without the three template flags"
  bad=$((bad + 1))
else
  mk_state reference-model
  SCRIPT="$WORK/notemplate.sh"
  run notemplate
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_TEMPLATE 1 \
    "NONTEXT_${GMP}-a: FAIL n_ok=0 of 2 image=http_400 video=http_400 loop=0,0 same=0" \
    "NONTEXT_${GMT}-a: FAIL n_ok=0 of 2 image=http_400 video=http_400 loop=0,0 same=0" \
    "NONTEXT_${Q38P}-a_OK n_ok=2 loop=0,0 same=0" "NONTEXT_${Q38T}-a_OK n_ok=2 loop=0,0 same=0" "NONTEXT_${Q4P}-a_OK n_ok=2 loop=0,0 same=0" "NONTEXT_${Q4T}-a_OK n_ok=2 loop=0,0 same=0" \
    "GUIDED_JSON_${GMP}-c: FAIL http_400" "GUIDED_REGEX_${GMT}-c: FAIL http_400" \
    'RUNNER_SUMMARY ok=111 fail=10'
  if grep -q 'As of transformers v4.44, default chat template is no longer allowed' "$LEG/$GMP/a/nontext/image_url_response.json" \
    && grep -q 'As of transformers v4.44, default chat template is no longer allowed' "$LEG/$GMT/a/nontext/video_url_response.json"; then
    echo "DEFECT_NO_TEMPLATE_CLASS: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_TEMPLATE_CLASS: FAIL -- the gemma responses do not carry the stock server's own message"
    bad=$((bad + 1))
  fi
fi
# the repository's runner: the flag on exactly the three gemma postures
n_tpl=$(grep -c -E '^      P_ARGS=\(.*--chat-template examples/tool_chat_template_gemma4.jinja\)$' "$REPO_RUNNER")
n_tpl_gemma=$(grep -B1 -E '^      P_ARGS=\(.*--chat-template' "$REPO_RUNNER" | grep -c 'MODEL_MOUNT/gemma4-31b')
if [ "$n_tpl" = 3 ] && [ "$n_tpl_gemma" = 3 ]; then
  echo "DEFECT_NO_TEMPLATE_CENSUS: _OK"
  ok=$((ok + 1))
else
  echo "DEFECT_NO_TEMPLATE_CENSUS: FAIL -- the flag closes $n_tpl posture lines and follows $n_tpl_gemma gemma models, expected 3 and 3"
  bad=$((bad + 1))
fi

echo "== NEG_GUIDED_SCHEMA: the guided JSON answer breaks the schema"
# the qwen4 target's guided engine answers outside the enum: the schema
# check is red with the answer, the compact check with the same reason; the
# expression and the choice answers stay green
mk_state reference-model
echo "$Q4T-c" >"$ST/guided_schema_bad"
run guided_schema
expect NEG_GUIDED_SCHEMA 1 "GUIDED_JSON_${Q4T}-c: FAIL bad_answer {\"verdict\":\"maybe\",\"tone\":\"formal\"}" \
  "GUIDED_COMPACT_${Q4T}-c: FAIL bad_answer" "GUIDED_REGEX_${Q4T}-c_OK" "GUIDED_CHOICE_${Q4T}-c_OK" \
  'RUNNER_SUMMARY ok=119 fail=2' 'REFERENCE_RESTORED_OK'

echo "== NEG_GUIDED_HTTP: the guided request is refused; the server's reason kept"
mk_state reference-model
echo "$Q38P-c" >"$ST/guided_http"
run guided_http
expect NEG_GUIDED_HTTP 1 "GUIDED_JSON_${Q38P}-c: FAIL http_500 grammar compile failed on the stub engine" \
  "GUIDED_REGEX_${Q38P}-c: FAIL http_500" "GUIDED_CHOICE_${Q38P}-c: FAIL http_500" "GUIDED_COMPACT_${Q38P}-c: FAIL http_500" \
  'RUNNER_SUMMARY ok=117 fail=4' "OUTPUT_BATTERY_${Q38P}-a_OK n_ok=17" 'REFERENCE_RESTORED_OK'
if grep -q 'grammar compile failed' "$LEG/$Q38P/c/guided/json_response.json" 2>/dev/null; then
  echo "NEG_GUIDED_HTTP_CAUSE: _OK"
  ok=$((ok + 1))
else
  echo "NEG_GUIDED_HTTP_CAUSE: FAIL -- the refused guided response is not kept"
  bad=$((bad + 1))
fi

echo "== NEG_GUIDED_LENGTH: the guided answers end at the token bound"
mk_state reference-model
echo "$Q38T-c" >"$ST/guided_length"
run guided_length
expect NEG_GUIDED_LENGTH 1 "GUIDED_JSON_${Q38T}-c: FAIL finish_length" "GUIDED_REGEX_${Q38T}-c: FAIL finish_length" \
  "GUIDED_CHOICE_${Q38T}-c: FAIL finish_length" "GUIDED_COMPACT_${Q38T}-c: FAIL finish_length" 'RUNNER_SUMMARY ok=117 fail=4'

echo "== NEG_GUIDED_COMPACT: the guided JSON answer carries whitespace"
mk_state reference-model
echo "$Q38T-c" >"$ST/guided_spaced"
run guided_compact
expect NEG_GUIDED_COMPACT 1 "GUIDED_JSON_${Q38T}-c_OK" \
  "GUIDED_COMPACT_${Q38T}-c: FAIL bad_answer { \"verdict\": \"yes\", \"tone\": \"formal\" }" 'RUNNER_SUMMARY ok=120 fail=1'

echo "== NEG_GUIDED_FORMS: the expression and the choice answers are off their grammars"
mk_state reference-model
echo "$GMT-c" >"$ST/guided_regex_bad"
echo "$GMT-c" >"$ST/guided_choice_bad"
run guided_forms
expect NEG_GUIDED_FORMS 1 "GUIDED_REGEX_${GMT}-c: FAIL bad_answer The answer is 391." \
  "GUIDED_CHOICE_${GMT}-c: FAIL bad_answer C++" "GUIDED_JSON_${GMT}-c_OK" "GUIDED_COMPACT_${GMT}-c_OK" \
  'RUNNER_SUMMARY ok=119 fail=2'

echo "== NEG_GUIDED_BOOT: the guided boot's container exits; the rate lanes still run"
mk_state reference-model
echo "$Q4T-c" >"$ST/exit_early"
run guided_boot
expect NEG_GUIDED_BOOT 1 "BOOT_${Q4T}-c: FAIL container_exited" "RATES_${Q4T}-b_OK n_ok=8" \
  "!GUIDED_JSON_${Q4T}-c" "!POSTURE_FLAGS_${Q4T}-c" 'RUNNER_SUMMARY ok=114 fail=1' "@!exited.$Q4T-c" 'REFERENCE_RESTORED_OK'

echo "== NEG_SO_DRIFT: the guided boot reports the stock backend, not xgrammar"
# the engine was started with the configuration and prints the stock
# defaults: the guided answers are served, the census alone is red
mk_state reference-model
echo "$Q4T-c" >"$ST/so_drift"
run so_drift
expect NEG_SO_DRIFT 1 "POSTURE_FLAGS_${Q4T}-c: FAIL enforce_eager=False expected=False kv_cache_dtype=fp8 expected=fp8 speculative=mtp:3 expected=mtp:3 structured_outputs=auto expected=xgrammar disable_any_whitespace=False expected=True" \
  "STRUCTURED_OUTPUTS_${Q4T}-c backend=auto disable_any_whitespace=False" "GUIDED_JSON_${Q4T}-c_OK" \
  'RUNNER_SUMMARY ok=120 fail=1'

echo "== DEFECT_GUIDED_CHECKS: a runner without the JSON and compact checks is seen"
# The copy replaces the two programs that judge the JSON answer -- its
# schema, its whitespace -- with jq's true; the count pins the substitution
# to exactly those two lines. Under the schema-breaking answer the copy
# passes both checks.
# shellcheck disable=SC2016
sed -E -e 's|^  GUIDED_JSON=\$\(guided_content "\$dir" json \x27.*\x27\)$|  GUIDED_JSON=$(guided_content "$dir" json true)|' \
  -e 's|^    GUIDED_COMPACT=\$\(guided_content "\$dir" json \x27.*\x27\)$|    GUIDED_COMPACT=$(guided_content "$dir" json true)|' \
  "$REPO_RUNNER" >"$WORK/unguided.sh"
n_true=$(grep -c -F 'json true)' "$WORK/unguided.sh")
n_fromjson=$(grep -c -F 'fromjson' "$WORK/unguided.sh")
if cmp -s "$REPO_RUNNER" "$WORK/unguided.sh" || [ "$n_true" -ne 2 ] || [ "$n_fromjson" -ne 0 ] \
  || [ "$(wc -l <"$REPO_RUNNER")" -ne "$(wc -l <"$WORK/unguided.sh")" ] || ! bash -n "$WORK/unguided.sh"; then
  echo "DEFECT_GUIDED_CHECKS: FAIL -- the copy carries jq's true in $n_true lines and fromjson in $n_fromjson, expected 2 and 0"
  bad=$((bad + 1))
else
  mk_state reference-model
  echo "$Q4T-c" >"$ST/guided_schema_bad"
  POSTURES=$Q4T
  SCRIPT="$WORK/unguided.sh"
  run unguided
  SCRIPT=$REPO_RUNNER
  expect DEFECT_GUIDED_CHECKS 0 "GUIDED_JSON_${Q4T}-c_OK" "GUIDED_COMPACT_${Q4T}-c_OK" 'RUNNER_SUMMARY ok=29 fail=0'
fi

echo "== DEFECT_NO_SO_FLAG: a runner whose guided boot names no configuration is seen"
# The copy drops the serve argument from the guided boot's call; the line
# count holds and the name is read nowhere but assigned. Over the stubs the
# stock engine answers: the JSON spaced, so every compact check reds, and
# the stock configuration printed, so every guided census reds; the schema,
# expression and choice answers stay green.
# shellcheck disable=SC2016
sed -e 's| --structured-outputs-config "\$GUIDED_SO_CONFIG"||' "$REPO_RUNNER" >"$WORK/nosoflag.sh"
n_so=$(grep -c 'GUIDED_SO_CONFIG' "$WORK/nosoflag.sh")
if cmp -s "$REPO_RUNNER" "$WORK/nosoflag.sh" || [ "$n_so" -ne 1 ] || [ "$(grep -c 'GUIDED_SO_CONFIG' "$REPO_RUNNER")" -ne 2 ] \
  || [ "$(wc -l <"$REPO_RUNNER")" -ne "$(wc -l <"$WORK/nosoflag.sh")" ] || ! bash -n "$WORK/nosoflag.sh"; then
  echo "DEFECT_NO_SO_FLAG: FAIL -- the copy is not the runner without the guided boot's argument"
  bad=$((bad + 1))
else
  mk_state reference-model
  SCRIPT="$WORK/nosoflag.sh"
  run nosoflag
  SCRIPT=$REPO_RUNNER
  expect DEFECT_NO_SO_FLAG 1 \
    "GUIDED_COMPACT_${Q38P}-c: FAIL bad_answer { \"verdict\": \"yes\", \"tone\": \"formal\" }" \
    "POSTURE_FLAGS_${Q38P}-c: FAIL enforce_eager=True expected=True kv_cache_dtype=auto expected=auto speculative=mtp:3 expected=mtp:3 structured_outputs=auto expected=xgrammar disable_any_whitespace=False expected=True" \
    "STRUCTURED_OUTPUTS_${Q4T}-c backend=auto disable_any_whitespace=False" \
    "GUIDED_JSON_${GMT}-c_OK" "GUIDED_REGEX_${GMT}-c_OK" "GUIDED_CHOICE_${GMT}-c_OK" \
    'RUNNER_SUMMARY ok=109 fail=12' 'REFERENCE_RESTORED_OK'
fi

echo "== DEFECT_SAMPLE_RECIPE: a runner whose gemma postures sample at the Qwen recipe is seen"
# The copy replaces the gemma card's recipe with the Qwen card's on the
# three gemma posture lines; the counts pin the substitution to exactly
# those lines. Everything else stays green: the recipe is the sampled face's
# own property, and the recipe census alone reads it.
# shellcheck disable=SC2016
sed -e 's|P_SAMPLE=\x27[{]"temperature":1\.0,"top_p":0\.95,"top_k":64}\x27|P_SAMPLE=\x27{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}\x27|' "$REPO_RUNNER" >"$WORK/swaprecipe.sh"
n_pen_c=$(grep -c 'presence_penalty' "$WORK/swaprecipe.sh")
n_pen_r=$(grep -c 'presence_penalty' "$REPO_RUNNER")
n_g64_c=$(grep -c '"top_k":64}' "$WORK/swaprecipe.sh")
n_g64_r=$(grep -c '"top_k":64}' "$REPO_RUNNER")
if cmp -s "$REPO_RUNNER" "$WORK/swaprecipe.sh" || [ "$n_pen_c" -ne $((n_pen_r + 3)) ] || [ "$n_g64_c" -ne 0 ] || [ "$n_g64_r" -ne 3 ] \
  || [ "$(wc -l <"$REPO_RUNNER")" -ne "$(wc -l <"$WORK/swaprecipe.sh")" ] || ! bash -n "$WORK/swaprecipe.sh"; then
  echo "DEFECT_SAMPLE_RECIPE: FAIL -- the copy is not the runner with the gemma recipe swapped: presence_penalty lines $n_pen_c against $n_pen_r, top_k 64 lines $n_g64_c against $n_g64_r"
  bad=$((bad + 1))
else
  mk_state reference-model
  SCRIPT="$WORK/swaprecipe.sh"
  run swaprecipe
  SCRIPT=$REPO_RUNNER
  # The runner's own output stays whole and green: it judges answers, never
  # its own requests; the recipe census below is the only reader.
  expect DEFECT_SAMPLE_RECIPE 0 'RUNNER_SUMMARY ok=121 fail=0' 'REFERENCE_RESTORED_OK'
  got=$(recipe_census)
  want="POS_GREEN_RECIPE: FAIL -- $GMP sampled requests at the gemma card's recipe: 0, expected 8
POS_GREEN_RECIPE: FAIL -- $GMT sampled requests at the gemma card's recipe: 0, expected 8"
  if [ "$got" = "$want" ]; then
    echo "DEFECT_SAMPLE_RECIPE_CENSUS: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_SAMPLE_RECIPE_CENSUS: FAIL -- the census reads differently:"
    echo "$got"
    bad=$((bad + 1))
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
  mk_state reference-model
  printf '%s\n' '[    1.000000] stub kernel: the buffer at the preflight' \
    '[    2.000000] xe 0000:b1:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=26' \
    '[    3.000000] docker0: port 2(vethcae6c48) entered blocking state' > "$ST/dmesg_lines"
  printf '%s\n' '[    9.000000] docker0: port 3(vethcae6c49) entered blocking state' \
    '[   10.000000] xe 0000:da:00.0: [drm] Tile0: GT0: Engine reset: engine_class=bcs, logical_mask: 0x1, guc_id=22' > "$ST/kern_close"
  SCRIPT="$WORK/counting.sh"
  run kernel_counting
  SCRIPT=$REPO_RUNNER
  expect DEFECT_KERNEL_COUNT 0 'KERNEL_EVENTS_OK window=0 before=1 after=1 start=3000000 end=10000000 reboot=0' 'RUNNER_SUMMARY ok=121 fail=0' 'REFERENCE_RESTORED_OK'
fi


echo "== DEFECT_ENGINE_ENV: a runner that drops the extra engine environment is seen"
# The copy deletes the posture_spec append block (eight lines); the line
# count must drop by exactly eight, or the proof is about other bytes. The
# input parse stays: the knob is accepted and silently does nothing, which
# is the defect class -- an input that changes no byte of a boot. The same
# census as POS_ENGINE_ENV goes red; the runner itself stays green.
# shellcheck disable=SC2016
sed -e '/^  # The on\/off knob (VLLM_TEST_XPU_ENGINE_ENV)/,/^  fi$/d' "$REPO_RUNNER" >"$WORK/no_engine_env.sh"
n_engine_env=$(( $(wc -l <"$REPO_RUNNER") - $(wc -l <"$WORK/no_engine_env.sh") ))
# shellcheck disable=SC2016
n_parse=$(grep -cF 'ENGINE_ENV=${VLLM_TEST_XPU_ENGINE_ENV:-}' "$WORK/no_engine_env.sh")
if cmp -s "$REPO_RUNNER" "$WORK/no_engine_env.sh" || [ "$n_engine_env" -ne 8 ] || [ "$n_parse" -ne 1 ]; then
  echo "DEFECT_ENGINE_ENV: FAIL -- the copy dropped $n_engine_env lines (expected 8), the input parse kept $n_parse times (expected 1)"
  bad=$((bad + 1))
else
  mk_state reference-model
  POSTURES=$Q38T
  EXTRA_ENV=("VLLM_TEST_XPU_ENGINE_ENV=VLLM_XPU_UVA_KERNEL_COPY=1 VLLM_TEST_XPU_ENGINE_ENV_PROBE=7")
  SCRIPT="$WORK/no_engine_env.sh"
  run no_engine_env
  SCRIPT=$REPO_RUNNER
  POSTURES=
  EXTRA_ENV=()
  if engine_env_census "$LEG" "$Q38T"; then
    echo "DEFECT_ENGINE_ENV: FAIL -- the copy without the append passes the knob's census"
    bad=$((bad + 1))
  else
    echo "DEFECT_ENGINE_ENV_CENSUS: _OK"
    ok=$((ok + 1))
  fi
  expect DEFECT_ENGINE_ENV 0 'PREFLIGHT_OK' 'RUNNER_SUMMARY'
fi

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
