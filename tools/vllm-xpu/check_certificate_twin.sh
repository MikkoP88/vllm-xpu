#!/bin/bash
# tools/vllm-xpu/check_certificate_twin.sh -- whole-tool twin of
# check_certificate.py.  It runs the real gate over scratch JSON-lines
# evidence and never touches a container, device, repository bank or git
# state.  --script <path> selects a defect copy for the both-way proof.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/check_certificate.py
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
PYTHON=${PYTHON:-python}
[ -f "$SCRIPT" ] || { echo "SCRIPT: FAIL -- $SCRIPT not found"; exit 2; }
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
ok=0
bad=0
ALL="$WORK/all.jsonl"
EVIDENCE="$WORK/evidence.log"
: >"$EVIDENCE"
MODELS=(qwen3.8-27b-fp8 qwen4-35b-a3b-fp8 gemma-4-31b)
POSTURES=(
  fp8_checkpoint fp8_online mxfp8_online mxfp4_online fp8_kv
  mxfp8_kv mxfp4_kv fp8_checkpoint_fp8_kv
  mxfp8_online_mxfp8_kv mxfp4_online_mxfp4_kv
)
BASE_LANES=(boot serve output_battery prefill_decode nontext guided resource_proof)

record() {  # record <model> <lane> [status]
  local model=$1 lane=$2 status=${3:-green}
  printf '{"model":"%s","lane":"%s","status":"%s","evidence":"evidence.log","image":"sha256:test","checkpoint":"/models/test","argv":["--tensor-parallel-size","2"],"boot":"green","oracle":"oracle","canary":"canary","kv_transfer_config":{"kv_connector":"LMCacheMPConnector"},"connector":"LMCacheMPConnector","store":1,"lookup":1,"hit":1,"warm_equals_cold":true,"identity":"model","generation":"ok","repeat":"same","greedy_reference":"same","prefill8k":"ok","prefill32k":"ok","solo":"ok","aggregate":"ok","image_generation":"ok","video_generation":"ok","textonly_control":"ok","json_schema":"ok","regex":"ok","choice_list":"ok","compact_whitespace":"ok","kernel_events":"ok","gpu_memory":"ok","draft_tokens":3,"acceptance":"ok","greedy_byte_identical":true}\n' \
    "$model" "$lane" "$status" >>"$ALL"
}

make_all() {
  : >"$ALL"
  local model posture lane
  for model in "${MODELS[@]}"; do
    for posture in "${POSTURES[@]}"; do
      record "$model" "posture:$posture"
      record "$model" "lmcache:$posture"
    done
    for lane in "${BASE_LANES[@]}"; do record "$model" "$lane"; done
    if [ "$model" != gemma-4-31b ]; then record "$model" mtp; fi
  done
}

run() {  # run [gate args...]: output in OUT, status in RC
  OUT=$("$PYTHON" "$SCRIPT" --root "$WORK" "$@" 2>&1)
  RC=$?
}

show_out() {
  local l
  while IFS= read -r l; do echo "    | $l"; done <<<"$OUT"
}

expect() {  # expect <label> <status> <fixed line>...; ! prefix means absent
  local label=$1 want=$2 line miss=0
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

make_all
run --matrix
expect POS_MATRIX 0 \
  "POSTURE qwen3.8-27b-fp8 fp8_checkpoint" \
  "LMCACHE gemma-4-31b mxfp4_online_mxfp4_kv" \
  "MTP gemma-4-31b not_applicable" "!CERT_CUT_ALLOWED"

run --evidence "$ALL" --image sha256:test
expect POS_GREEN 0 \
  "CERT_LANES=83 CERT_GREEN=83" "CERT_CUT_ALLOWED" "!CERT_HOLD"
FIRST=$OUT
run --evidence "$ALL" --image sha256:test
if [ "$RC" -eq 0 ] && [ "$FIRST" = "$OUT" ]; then
  echo "STABLE: _OK"
  ok=$((ok + 1))
else
  echo "STABLE: FAIL -- green output is not byte-stable"
  bad=$((bad + 1))
fi

MISSING="$WORK/missing.jsonl"
grep -v '"model":"qwen3.8-27b-fp8","lane":"boot"' "$ALL" >"$MISSING"
run --evidence "$MISSING" --image sha256:test
expect NEG_MISSING 1 \
  "LANE qwen3.8-27b-fp8 boot missing" "CERT_MISSING=1" "CERT_HOLD" "!CERT_CUT_ALLOWED"

RED="$WORK/red.jsonl"
sed 's/"model":"qwen3.8-27b-fp8","lane":"boot","status":"green"/"model":"qwen3.8-27b-fp8","lane":"boot","status":"red"/' \
  "$ALL" >"$RED"
run --evidence "$RED" --image sha256:test
expect NEG_RED 1 "LANE qwen3.8-27b-fp8 boot red" "CERT_RED=1" "CERT_HOLD"

REFUSED="$WORK/refused.jsonl"
sed 's/"model":"qwen3.8-27b-fp8","lane":"posture:mxfp8_online","status":"green"/"model":"qwen3.8-27b-fp8","lane":"posture:mxfp8_online","status":"refused"/' \
  "$ALL" >"$REFUSED"
run --evidence "$REFUSED" --image sha256:test
expect NEG_REFUSED 1 \
  "LANE qwen3.8-27b-fp8 posture:mxfp8_online refused" "CERT_REFUSED=1" "CERT_HOLD"

RETIRED="$WORK/retired.jsonl"
sed 's/"model":"gemma-4-31b","lane":"lmcache:mxfp4_kv","status":"green"/"model":"gemma-4-31b","lane":"lmcache:mxfp4_kv","status":"retired"/' \
  "$ALL" >"$RETIRED"
run --evidence "$RETIRED" --image sha256:test
expect NEG_RETIRED 1 \
  "LANE gemma-4-31b lmcache:mxfp4_kv retired" "CERT_RETIRED=1" "CERT_HOLD"

DUP="$WORK/duplicate.jsonl"
head -n 1 "$ALL" >"$DUP"
cat "$ALL" >>"$DUP"
run --evidence "$DUP" --image sha256:test
expect NEG_DUPLICATE 1 "duplicate" "CERT_HOLD"

UNKNOWN="$WORK/unknown.jsonl"
cp "$ALL" "$UNKNOWN"
record qwen3.8-27b-fp8 posture:not_a_lane >>"$UNKNOWN"
# record writes to ALL; append the unknown record to the actual fixture too.
tail -n 1 "$ALL" >>"$UNKNOWN"
run --evidence "$UNKNOWN" --image sha256:test
expect NEG_UNKNOWN 1 "unknown model/lane" "CERT_HOLD"
make_all

MALFORMED="$WORK/malformed.jsonl"
printf '{not json}\n' >"$MALFORMED"
run --evidence "$MALFORMED" --image sha256:test
expect NEG_MALFORMED 1 "invalid JSON" "CERT_HOLD"

BADSTATUS="$WORK/bad-status.jsonl"
sed 's/"model":"qwen3.8-27b-fp8","lane":"boot","status":"green"/"model":"qwen3.8-27b-fp8","lane":"boot","status":[]/' \
  "$ALL" >"$BADSTATUS"
run --evidence "$BADSTATUS" --image sha256:test
expect NEG_STATUS_TYPE 1 "invalid status" "CERT_HOLD"

NOEVIDENCE="$WORK/no-evidence.jsonl"
sed '0,/"evidence":"evidence.log"/s/"evidence":"evidence.log"/"evidence":"missing.log"/' "$ALL" >"$NOEVIDENCE"
run --evidence "$NOEVIDENCE" --image sha256:test
expect NEG_EVIDENCE 1 "evidence must name an existing file below root" "CERT_HOLD"

NOFIELD="$WORK/no-field.jsonl"
sed '0,/"checkpoint":"\/models\/test"/s/"checkpoint":"\/models\/test"/"checkpoint":""/' "$ALL" >"$NOFIELD"
run --evidence "$NOFIELD" --image sha256:test
expect NEG_FIELD 1 "green record lacks checkpoint" "CERT_HOLD"

run --evidence "$ALL" --image sha256:other
expect NEG_IMAGE 1 "does not match" "CERT_HOLD" "!CERT_CUT_ALLOWED"

run --nope
expect BADOPTION 2 "usage:"

# DEFECT_NO_HOLD: a copy that makes the cut decision unconditional must be
# caught by the missing-lane arm.  This is the both-way proof of the gate.
DEFECT="$WORK/defect.py"
sed 's/if not blockers and counts\["green"\] == len(all_required_lanes()):/if True:/' \
  "$SCRIPT" >"$DEFECT"
if ! grep -qF 'if True:' "$DEFECT"; then
  echo "DEFECT_NO_HOLD: FAIL -- defect copy was not emitted"
  bad=$((bad + 1))
else
  ORIGINAL=$SCRIPT
  SCRIPT=$DEFECT
  run --evidence "$MISSING" --image sha256:test
  SCRIPT=$ORIGINAL
  if [ "$RC" -eq 0 ] && grep -qF 'CERT_CUT_ALLOWED' <<<"$OUT"; then
    echo "DEFECT_NO_HOLD: _OK (the twin caught a false cut)"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_HOLD: FAIL -- defective copy did not expose a false cut"
    show_out
    bad=$((bad + 1))
  fi
fi

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
