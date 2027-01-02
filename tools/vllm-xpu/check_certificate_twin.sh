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
  local checkpoint_method=none requested=checkpoint resolved=null
  local runtime_model=null runtime_kv='"auto"' posture=${lane#*:}
  case "$posture" in
    fp8_checkpoint|fp8_checkpoint_fp8_kv)
      checkpoint_method=fp8
      resolved='"fp8"'
      runtime_model='"fp8"'
      ;;
    fp8_online) requested=fp8_per_tensor; resolved='"fp8_per_tensor"'; runtime_model='"fp8_per_tensor"' ;;
    mxfp8_online|mxfp8_online_mxfp8_kv) requested=mxfp8; resolved='"mxfp8"'; runtime_model='"mxfp8"' ;;
    mxfp4_online|mxfp4_online_mxfp4_kv) requested=mxfp4; resolved='"mxfp4"'; runtime_model='"mxfp4"' ;;
  esac
  case "$posture" in
    fp8_kv|fp8_checkpoint_fp8_kv) runtime_kv='"fp8"' ;;
    mxfp8_kv|mxfp8_online_mxfp8_kv) runtime_kv='"mxfp8"' ;;
    mxfp4_kv|mxfp4_online_mxfp4_kv) runtime_kv='"mxfp4"' ;;
  esac
  printf '{"model":"%s","lane":"%s","status":"%s","evidence":"evidence.log","image":"sha256:test","checkpoint":"/models/test","checkpoint_quant_method":"%s","dispatch":{"requested":"%s","resolved":%s,"evidence":"evidence.log"},"runtime_quantization":{"model_quantization":%s,"kv_cache_dtype":%s,"evidence":"evidence.log"},"argv":["--tensor-parallel-size","2"],"boot":"green","oracle":"oracle","canary":"canary","kv_transfer_config":{"kv_connector":"LMCacheMPConnector"},"connector":"LMCacheMPConnector","connector_resolution":{"module":"lmcache.integration.vllm.lmcache_mp_connector","class":"LMCacheMPConnector","supports_hma":true,"hma_enabled":true,"evidence":"evidence.log"},"store":1,"lookup":1,"hit":1,"warm_equals_cold":true,"identity":"model","generation":"ok","repeat":"same","greedy_reference":"same","prefill8k":"ok","prefill32k":"ok","solo":"ok","aggregate":"ok","image_generation":"ok","video_generation":"ok","textonly_control":"ok","json_schema":"ok","regex":"ok","choice_list":"ok","compact_whitespace":"ok","kernel_events":"ok","gpu_memory":"ok","draft_tokens":3,"acceptance":"ok","greedy_byte_identical":true}\n' \
    "$model" "$lane" "$status" "$checkpoint_method" "$requested" "$resolved" "$runtime_model" "$runtime_kv" >>"$ALL"
}

make_all() {
  : >"$ALL"
  local model posture lane
  for model in "${MODELS[@]}"; do
    for posture in "${POSTURES[@]}"; do
      # The four Gemma FP8-checkpoint lanes are not applicable upstream, so
      # no evidence record can exist for them; the fixture stays at 79.
      case "$model:$posture" in
        gemma-4-31b:fp8_checkpoint|gemma-4-31b:fp8_checkpoint_fp8_kv) ;;
        *)
          record "$model" "posture:$posture"
          record "$model" "lmcache:$posture"
          ;;
      esac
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
  "POSTURE gemma-4-31b fp8_checkpoint not_applicable no_fp8_checkpoint_upstream" \
  "LMCACHE gemma-4-31b fp8_checkpoint_fp8_kv not_applicable no_fp8_checkpoint_upstream" \
  "MTP gemma-4-31b not_applicable" "!CERT_CUT_ALLOWED"

run --evidence "$ALL" --image sha256:test
expect POS_GREEN 0 \
  "CERT_LANES=79 CERT_GREEN=79" "CERT_NOT_APPLICABLE=4" \
  "LANE gemma-4-31b posture:fp8_checkpoint not_applicable reason=no_fp8_checkpoint_upstream" \
  "CERT_CUT_ALLOWED" "!CERT_HOLD"
FIRST=$OUT
run --evidence "$ALL" --image sha256:test
if [ "$RC" -eq 0 ] && [ "$FIRST" = "$OUT" ]; then
  echo "STABLE: _OK"
  ok=$((ok + 1))
else
  echo "STABLE: FAIL -- green output is not byte-stable"
  bad=$((bad + 1))
fi

COMPOSITION="$WORK/composition.jsonl"
sed -e "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:mxfp4_online\"/s/\"checkpoint_quant_method\":\"none\"/\"checkpoint_quant_method\":\"modelopt_fp4\"/" \
    -e "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:mxfp4_online\"/s/\"dispatch\":{\"requested\":\"mxfp4\",\"resolved\":\"mxfp4\",\"evidence\":\"evidence.log\"}/\"dispatch\":{\"requested\":\"mxfp4\",\"resolved\":\"modelopt_fp4\",\"evidence\":\"evidence.log\",\"composition\":{\"online_overlay\":\"mxfp4\",\"evidence\":\"evidence.log\"}}/" \
    -e "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:mxfp4_online\"/s/\"model_quantization\":\"mxfp4\"/\"model_quantization\":\"modelopt_fp4\"/" \
  "$ALL" >"$COMPOSITION"
run --evidence "$COMPOSITION" --image sha256:test
expect POS_COMPOSITION 0 "CERT_CUT_ALLOWED" "!CERT_HOLD"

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

# A record for a not-applicable lane is refused with the honest message, for
# both the posture row and its LMCache seat.  record() writes to ALL; the
# tail line carries the extra record into each fixture.
NA_POSTURE="$WORK/na-posture.jsonl"
cp "$ALL" "$NA_POSTURE"
record gemma-4-31b posture:fp8_checkpoint
tail -n 1 "$ALL" >>"$NA_POSTURE"
run --evidence "$NA_POSTURE" --image sha256:test
expect NEG_NA_POSTURE 1 \
  "not-applicable lane (no_fp8_checkpoint_upstream) accepts no evidence record" \
  "CERT_HOLD" "!CERT_CUT_ALLOWED"
make_all

NA_LMCACHE="$WORK/na-lmcache.jsonl"
cp "$ALL" "$NA_LMCACHE"
record gemma-4-31b lmcache:fp8_checkpoint_fp8_kv
tail -n 1 "$ALL" >>"$NA_LMCACHE"
run --evidence "$NA_LMCACHE" --image sha256:test
expect NEG_NA_LMCACHE 1 \
  "not-applicable lane (no_fp8_checkpoint_upstream) accepts no evidence record" \
  "CERT_HOLD" "!CERT_CUT_ALLOWED"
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

ONLINE_CHECKPOINT="$WORK/online-checkpoint.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:mxfp8_online\"/s/\"checkpoint_quant_method\":\"none\"/\"checkpoint_quant_method\":\"fp8\"/" \
  "$ALL" >"$ONLINE_CHECKPOINT"
run --evidence "$ONLINE_CHECKPOINT" --image sha256:test
expect NEG_ONLINE_CHECKPOINT 1 \
  "online quantization is incompatible with checkpoint_quant_method=fp8" \
  "CERT_HOLD" "!CERT_CUT_ALLOWED"

NO_COMPOSITION="$WORK/no-composition.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:mxfp4_online\"/s/\"checkpoint_quant_method\":\"none\"/\"checkpoint_quant_method\":\"modelopt_fp4\"/" \
  "$ALL" >"$NO_COMPOSITION"
run --evidence "$NO_COMPOSITION" --image sha256:test
expect NEG_COMPOSITION 1 \
  "requires an evidenced upstream mxfp4/modelopt_fp4 composition object" "CERT_HOLD"

NO_DISPATCH="$WORK/no-dispatch.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:mxfp8_online\"/s/\"dispatch\":{[^}]*}/\"dispatch\":{}/" \
  "$ALL" >"$NO_DISPATCH"
run --evidence "$NO_DISPATCH" --image sha256:test
expect NEG_DISPATCH 1 \
  "dispatch.requested must be a non-empty string" \
  "dispatch.evidence must name an existing file below root" "CERT_HOLD"

BAD_DISPATCH_TYPE="$WORK/bad-dispatch-type.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:fp8_checkpoint\"/s/\"requested\":\"checkpoint\"/\"requested\":[]/" \
  "$ALL" >"$BAD_DISPATCH_TYPE"
run --evidence "$BAD_DISPATCH_TYPE" --image sha256:test
expect NEG_DISPATCH_TYPE 1 \
  "dispatch.requested must be a non-empty string" "CERT_HOLD" "!Traceback"

BAD_KV_RESOLVED="$WORK/bad-kv-resolved.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:fp8_kv\"/s/\"resolved\":null/\"resolved\":\"none\"/" \
  "$ALL" >"$BAD_KV_RESOLVED"
run --evidence "$BAD_KV_RESOLVED" --image sha256:test
expect NEG_KV_RESOLVED 1 \
  "dispatch.resolved must be null for fp8_kv" "CERT_HOLD" "!CERT_CUT_ALLOWED"

NO_RUNTIME="$WORK/no-runtime.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:fp8_kv\"/s/,\"runtime_quantization\":{[^}]*}//" \
  "$ALL" >"$NO_RUNTIME"
run --evidence "$NO_RUNTIME" --image sha256:test
expect NEG_RUNTIME_MISSING 1 \
  "green record lacks runtime_quantization" "runtime_quantization must be an object" "CERT_HOLD"

BAD_RUNTIME="$WORK/bad-runtime.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:fp8_checkpoint\"/s/\"model_quantization\":\"fp8\"/\"model_quantization\":null/" \
  "$ALL" >"$BAD_RUNTIME"
run --evidence "$BAD_RUNTIME" --image sha256:test
expect NEG_RUNTIME_NULL 1 \
  "runtime_quantization.model_quantization must be 'fp8'" "CERT_HOLD" "!CERT_CUT_ALLOWED"

BAD_KV="$WORK/bad-kv.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"posture:fp8_online\"/s/\"kv_cache_dtype\":\"auto\"/\"kv_cache_dtype\":null/" \
  "$ALL" >"$BAD_KV"
run --evidence "$BAD_KV" --image sha256:test
expect NEG_RUNTIME_KV 1 \
  "runtime_quantization.kv_cache_dtype must be 'auto'" "CERT_HOLD" "!CERT_CUT_ALLOWED"

NO_CONNECTOR_PROOF="$WORK/no-connector-proof.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"lmcache:fp8_checkpoint\"/s/\"connector_resolution\":{[^}]*}/\"connector_resolution\":{}/" \
  "$ALL" >"$NO_CONNECTOR_PROOF"
run --evidence "$NO_CONNECTOR_PROOF" --image sha256:test
expect NEG_CONNECTOR_PROOF 1 \
  "connector_resolution.module must be a non-empty string" \
  "connector_resolution.evidence must name an existing file below root" "CERT_HOLD"

BAD_HMA="$WORK/bad-hma.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"lmcache:fp8_checkpoint\"/s/\"supports_hma\":true/\"supports_hma\":false/" \
  "$ALL" >"$BAD_HMA"
run --evidence "$BAD_HMA" --image sha256:test
expect NEG_HMA 1 \
  "connector_resolution.hma_enabled requires supports_hma=true" "CERT_HOLD"

BAD_CONNECTOR="$WORK/bad-connector.jsonl"
sed "/\"model\":\"qwen3.8-27b-fp8\",\"lane\":\"lmcache:fp8_checkpoint\"/s/\"kv_connector\":\"LMCacheMPConnector\"/\"kv_connector\":\"other\"/" \
  "$ALL" >"$BAD_CONNECTOR"
run --evidence "$BAD_CONNECTOR" --image sha256:test
expect NEG_CONNECTOR_MATCH 1 \
  "kv_transfer_config.kv_connector must match connector" "CERT_HOLD"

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

# Removing either new validator must make its negative fixture expose a false
# cut; otherwise the corresponding negative arm is vacuous.
DEFECT_NO_DISPATCH="$WORK/defect-no-dispatch.py"
sed 's/        validate_dispatch(root, lane, record, errors)/        pass/' \
  "$SCRIPT" >"$DEFECT_NO_DISPATCH"
if grep -qF 'validate_dispatch(root, lane, record, errors)' "$DEFECT_NO_DISPATCH"; then
  echo "DEFECT_NO_DISPATCH: FAIL -- defect copy was not emitted"
  bad=$((bad + 1))
else
  ORIGINAL=$SCRIPT
  SCRIPT=$DEFECT_NO_DISPATCH
  run --evidence "$ONLINE_CHECKPOINT" --image sha256:test
  SCRIPT=$ORIGINAL
  if [ "$RC" -eq 0 ] && grep -qF 'CERT_CUT_ALLOWED' <<<"$OUT"; then
    echo "DEFECT_NO_DISPATCH: _OK (the twin caught a false cut)"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_DISPATCH: FAIL -- defective copy did not expose a false cut"
    show_out
    bad=$((bad + 1))
  fi
fi

DEFECT_NO_CONNECTOR="$WORK/defect-no-connector.py"
sed 's/        validate_connector(root, record, errors)/        pass/' \
  "$SCRIPT" >"$DEFECT_NO_CONNECTOR"
if grep -qF 'validate_connector(root, record, errors)' "$DEFECT_NO_CONNECTOR"; then
  echo "DEFECT_NO_CONNECTOR: FAIL -- defect copy was not emitted"
  bad=$((bad + 1))
else
  ORIGINAL=$SCRIPT
  SCRIPT=$DEFECT_NO_CONNECTOR
  run --evidence "$BAD_HMA" --image sha256:test
  SCRIPT=$ORIGINAL
  if [ "$RC" -eq 0 ] && grep -qF 'CERT_CUT_ALLOWED' <<<"$OUT"; then
    echo "DEFECT_NO_CONNECTOR: _OK (the twin caught a false cut)"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_CONNECTOR: FAIL -- defective copy did not expose a false cut"
    show_out
    bad=$((bad + 1))
  fi
fi

DEFECT_NO_RUNTIME="$WORK/defect-no-runtime.py"
sed 's/        validate_runtime_quantization(root, lane, record, errors)/        pass/' \
  "$SCRIPT" >"$DEFECT_NO_RUNTIME"
if grep -qF 'validate_runtime_quantization(root, lane, record, errors)' "$DEFECT_NO_RUNTIME"; then
  echo "DEFECT_NO_RUNTIME: FAIL -- defect copy was not emitted"
  bad=$((bad + 1))
else
  ORIGINAL=$SCRIPT
  SCRIPT=$DEFECT_NO_RUNTIME
  run --evidence "$BAD_RUNTIME" --image sha256:test
  SCRIPT=$ORIGINAL
  if [ "$RC" -eq 0 ] && grep -qF 'CERT_CUT_ALLOWED' <<<"$OUT"; then
    echo "DEFECT_NO_RUNTIME: _OK (the twin caught a false cut)"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_RUNTIME: FAIL -- defective copy did not expose a false cut"
    show_out
    bad=$((bad + 1))
  fi
fi

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
