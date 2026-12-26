#!/bin/bash
# The XP-09 probe whole-runner twin (the standing pre-rig-runner-
# validation directive; D-35/36/37) -- the probe ladder driven
# END-TO-END over stub docker, a stub runner, and stub compare
# fixtures, the driver derived from the EXACT emitted bytes by
# count-asserted needle edits (never a retype), the class relay, the
# refusal arms, and the env/caps/mount seams asserted from the
# stubs' own records.
#
# The compare's torch math is IN-IMAGE by design (the host carries no
# torch): this twin proves the DRIVER's plumbing, the class-map bytes
# (static pins), and the hook's structural laws. The rig's compare
# phase is retryable on the persisted caps -- a compare defect never
# burns a boot.
#
# D-37: mode serial runs the arms in order; mode parallel runs the
# same self-contained arms concurrently; mode full runs BOTH and
# byte-compares the verdict lines (EQUIVALENT). No timestamps, pids,
# or randomness in verdict lines (the stability law: two full runs
# byte-comparable).
set -u
REPO=/mnt/c/Projects/vllm-xpu
SRC=$REPO/.scratch
DRIVER_B=$SRC/xp09_probe_ladder.sh
HOOK_B=$SRC/xp09_probe_hook.py
SITE_B=$SRC/xp09_sitecustomize.py
CMP_B=$SRC/xp09_probe_compare.py
MODE=${1:-full}
BASE=${2:-/tmp/xp09twin}

ARMS="buildrefused green s1red readred v5red metared nodata noreport runnerred"

emit() { printf 'TWIN %s\n' "$*"; }

# ------------------------------------------------------------------ #
# Static pins over the exact authored bytes                           #
# ------------------------------------------------------------------ #
static_pins() {
  local ok=0 red=""
  # SP1: the parse gates over the exact emitted bytes
  bash -n "$DRIVER_B" && python3 -m py_compile "$HOOK_B" "$CMP_B" "$SITE_B" \
    || red="$red SP1parse"
  # SP1b: the CR census (byte count, never a line-grep)
  for f in "$DRIVER_B" "$HOOK_B" "$CMP_B" "$SITE_B"; do
    [ "$(tr -cd '\r' <"$f" | wc -c)" = "0" ] || red="$red SP1cr:$(basename "$f")"
  done
  # SP2: the hook's eager-gate ordering law -- in the store wrapper
  # the _eager( gate must precede the first device read.
  local a b
  a=$(awk '/def _store_kv/,/^    return _store_kv/' "$HOOK_B" | grep -n '_eager(' | head -1 | cut -d: -f1)
  b=$(awk '/def _store_kv/,/^    return _store_kv/' "$HOOK_B" | grep -n 'to("cpu")' | head -1 | cut -d: -f1)
  [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ] || red="$red SP2eagerorder"
  # SP3: the row-0 gate -- defined once, called in the prefill wrapper
  [ "$(grep -c 'def _row0_cont' "$HOOK_B")" = "1" ] \
    && [ "$(awk '/def _prefill_attention/,/^    return _prefill_attention/' "$HOOK_B" | grep -c '_row0_cont(')" -ge 1 ] \
    || red="$red SP3row0"
  # SP3b: the never-raise law (every capture path guarded)
  [ "$(grep -c 'except Exception' "$HOOK_B")" -ge 6 ] || red="$red SP3b"
  # SP4: the sitecustomize gate + the guarded import
  grep -q 'os.environ.get("XP09_PROBE_DIR")' "$SITE_B" \
    && grep -q 'import xp09_probe_hook' "$SITE_B" \
    || red="$red SP4site"
  # SP5: the compare's class map -- each class string exactly once,
  # the NO-DATA forms, the newline law, the declared gates.
  for cls in 'S-SCALE (the store/E8M0 path at real distributions)' \
             'S-READ (the unpack/dequant walk at real geometry)' \
             "S-V5 (the verify lane's fp16 packed lanes)" \
             'S-META (the TQ metadata/reorder/limits integration)' \
             'S-INHERENT (all stages green at real geometry)'; do
    [ "$(grep -cF "$cls" "$CMP_B")" = "1" ] || red="$red SP5cls"
  done
  [ "$(grep -c 'VERDICT: NO-DATA' "$CMP_B")" = "2" ] || red="$red SP5nodata"
  grep -q 'newline="\\n"' "$CMP_B" || red="$red SP5newline"
  grep -q 'V5_GATE = 2e-3' "$CMP_B" || red="$red SP5gate"
  # SP6: the driver's seam literals (the env knobs + the faces)
  grep -q 'XP09_PROBE_MAX_STORE=40 XP09_PROBE_MAX_PREFILL=8' "$DRIVER_B" \
    || red="$red SP6env"
  grep -q 'VLLM_TEST_XPU_FACES=battery,census,bench' "$DRIVER_B" \
    || red="$red SP6faces"
  # SP7: every fixture's emitted form exists in the compare's own bytes
  # (the fixtures mirror the compare, never invent forms)
  for fx in "$BASE"/fixtures/*.md; do
    for tok in $(grep -oE 'XP09_PROBE_[A-Z0-9_]+' "$fx" | sort -u); do
      grep -qF "$tok" "$CMP_B" || red="$red SP7form"
    done
  done
  # SP8: the env-prefix block is an unbroken continuation chain -- no
  # comment lines inside it. A comment breaks the backslash chain, the
  # assignments go standalone, and bash -n is blind to the class (the
  # twin's own first red proved it from the stub runner's unbound-
  # variable death).
  awk '/VLLM_TEST_XPU_IMAGE=/,/bash .*RUNNER/' "$DRIVER_B" \
    | grep -qE '^[[:space:]]*#' && red="$red SP8prefixcomment"
  if [ -n "$red" ]; then
    emit "STATIC RED$red"
    return 1
  fi
  emit "STATIC GREEN (parse+cr+eagerorder+row0+site+classes+seams)"
  return 0
}

# ------------------------------------------------------------------ #
# The derive: count-asserted needle edits of the exact driver bytes   #
# ------------------------------------------------------------------ #
derive_driver() { # $1 out, $2 legs, $3 hf, $4 src, $5 runner
  local out=$1 legs=$2 hf=$3 src=$4 runner=$5 needle n
  for needle in '^LEGS=' '^RUNNER=' '^PROBE_SRC=' '^HF_PROBE=' '^IMG=' '^PROBE_IMG='; do
    n=$(grep -cE "$needle" "$DRIVER_B") || true
    [ "$n" = "1" ] || { emit "DERIVE RED $needle count=$n"; return 1; }
  done
  sed -e "s|^LEGS=.*|LEGS=$legs|" \
      -e "s|^RUNNER=.*|RUNNER=$runner|" \
      -e "s|^PROBE_SRC=.*|PROBE_SRC=$src|" \
      -e "s|^HF_PROBE=.*|HF_PROBE=$hf|" \
      -e "s|^IMG=.*|IMG=twin-img|" \
      -e "s|^PROBE_IMG=.*|PROBE_IMG=twin-img-xp09probe|" \
      "$DRIVER_B" >"$out" || return 1
  bash -n "$out" || { emit "DERIVE RED parse"; return 1; }
  return 0
}

# ------------------------------------------------------------------ #
# The fixtures (deterministic, mirrored from the compare's forms)     #
# ------------------------------------------------------------------ #
write_fixtures() { # $1 dir
  local d=$1
  mkdir -p "$d"
  cat >"$d/allgreen.md" <<'EOF'
XP09_PROBE_LOAD captures store=40 prefill=8
XP09_PROBE_S1_STORE_OK slots=1 mismatched=0 first=
XP09_PROBE_S2_DEQUANT_OK elems=1 nonzero=0 maxdiff=0.0
XP09_PROBE_S2B_CONT_OK rows=1 maxdiff=0.0 atol=0.05
XP09_PROBE_S3_V2_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S3_V5_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S4_META_OK OK (captures=1)
XP09_PROBE_VERDICT: S-INHERENT (all stages green at real geometry)
EOF
  cat >"$d/s1red.md" <<'EOF'
XP09_PROBE_LOAD captures store=40 prefill=8
XP09_PROBE_S1_STORE: FAIL slots=1 mismatched=1 first=tok=0
XP09_PROBE_S2_DEQUANT_OK elems=1 nonzero=0 maxdiff=0.0
XP09_PROBE_S2B_CONT_OK rows=1 maxdiff=0.0 atol=0.05
XP09_PROBE_S3_V2_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S3_V5_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S4_META_OK OK (captures=1)
XP09_PROBE_VERDICT: S-SCALE (the store/E8M0 path at real distributions)
EOF
  cat >"$d/readred.md" <<'EOF'
XP09_PROBE_LOAD captures store=40 prefill=8
XP09_PROBE_S1_STORE_OK slots=1 mismatched=0 first=
XP09_PROBE_S2_DEQUANT: FAIL elems=1 nonzero=1 maxdiff=1.0
XP09_PROBE_S2B_CONT_OK rows=1 maxdiff=0.0 atol=0.05
XP09_PROBE_S3_V2: FAIL captures=1 v2_maxdiff=1.000e-01 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S3_V5_OK captures=1 v2_maxdiff=1.000e-01 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S4_META_OK OK (captures=1)
XP09_PROBE_VERDICT: S-READ (the unpack/dequant walk at real geometry)
EOF
  cat >"$d/v5red.md" <<'EOF'
XP09_PROBE_LOAD captures store=40 prefill=8
XP09_PROBE_S1_STORE_OK slots=1 mismatched=0 first=
XP09_PROBE_S2_DEQUANT_OK elems=1 nonzero=0 maxdiff=0.0
XP09_PROBE_S2B_CONT_OK rows=1 maxdiff=0.0 atol=0.05
XP09_PROBE_S3_V2_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S3_V5: FAIL captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=1.000e+00 (gate 0.002)
XP09_PROBE_S4_META_OK OK (captures=1)
XP09_PROBE_VERDICT: S-V5 (the verify lane's fp16 packed lanes)
EOF
  cat >"$d/metared.md" <<'EOF'
XP09_PROBE_LOAD captures store=40 prefill=8
XP09_PROBE_S1_STORE_OK slots=1 mismatched=0 first=
XP09_PROBE_S2_DEQUANT_OK elems=1 nonzero=0 maxdiff=0.0
XP09_PROBE_S2B_CONT: FAIL rows=1 maxdiff=1.0 atol=0.05
XP09_PROBE_S3_V2_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S3_V5_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S4_META: FAIL FAIL (bt_covered=False)
XP09_PROBE_VERDICT: S-META (the TQ metadata/reorder/limits integration)
EOF
  cat >"$d/nodata.md" <<'EOF'
XP09_PROBE_LOAD captures store=0 prefill=0
XP09_PROBE_VERDICT: NO-DATA (no store captures)
EOF
}

# ------------------------------------------------------------------ #
# The stubs (static text; env-read at run time)                       #
# ------------------------------------------------------------------ #
write_stubs() { # $1 arm dir
  local A=$1
  cat >"$A/bin/docker" <<'EOF'
#!/bin/bash
set -u
case "${1:-}" in
  build)
    shift
    tag="" src=""
    while [ $# -gt 0 ]; do
      case "$1" in
        -t) tag=$2; shift 2 ;;
        -q) shift ;;
        *) src=$1; shift ;;
      esac
    done
    {
      echo "BUILD tag=$tag src=$src"
      echo "DOCKERFILE_BEGIN"
      cat "$src/Dockerfile" 2>/dev/null || echo NO_DOCKERFILE
      echo "DOCKERFILE_END"
      for f in sitecustomize.py xp09_probe_hook.py xp09_probe_compare.py; do
        if [ -f "$src/$f" ]; then echo "CTX_OK $f"; else echo "CTX_MISSING $f"; fi
      done
    } >>"$T_LOG/docker.log"
    if [ -f "$T_FIX/build_fail" ]; then exit 1; fi
    echo "sha256:twinlayer"
    exit 0
    ;;
  run)
    shift
    caps="" work="" args="$*"
    while [ $# -gt 0 ]; do
      case "$1" in
        -v)
          case "$2" in
            *:/caps:ro) caps=${2%:/caps:ro} ;;
            *:/work) work=${2%:/work} ;;
          esac
          shift 2 ;;
        *) shift ;;
      esac
    done
    echo "RUN caps=$caps work=$work argv=$args" >>"$T_LOG/docker.log"
    if [ -f "$T_FIX/no_report" ]; then exit 1; fi
    if [ -f "$T_FIX/report" ]; then
      cp "$T_FIX/report" "$work/probe_report.md" || exit 1
      exit "$(cat "$T_FIX/cmp_rc" 2>/dev/null || echo 1)"
    fi
    exit 1
    ;;
  *)
    echo "STUB_RED unknown docker cmd: $*" >>"$T_LOG/docker.log"
    exit 64
    ;;
esac
EOF
  cat >"$A/stub_runner.sh" <<'EOF'
#!/bin/bash
set -u
mkdir -p "$VLLM_TEST_XPU_OUT"
{
  echo "OUT=$VLLM_TEST_XPU_OUT"
  echo "POSTURES=$VLLM_TEST_XPU_POSTURES"
  echo "FACES=$VLLM_TEST_XPU_FACES"
  echo "IMAGE=$VLLM_TEST_XPU_IMAGE"
  echo "ENGINE_ENV=$VLLM_TEST_XPU_ENGINE_ENV"
} >>"$T_LOG/runner.log"
leg=${VLLM_TEST_XPU_OUT##*/}
capsh="$T_HF/xp09probe-$leg"
if [ -d "$capsh" ] && [ -z "$(ls -A "$capsh")" ]; then
  echo "CAPS_OK $capsh" >>"$T_LOG/runner.log"
else
  echo "CAPS_RED $capsh" >>"$T_LOG/runner.log"
fi
exit "$(cat "$T_FIX/runner_rc" 2>/dev/null || echo 0)"
EOF
  chmod +x "$A/bin/docker" "$A/stub_runner.sh"
}

# ------------------------------------------------------------------ #
# One self-contained arm                                              #
# ------------------------------------------------------------------ #
run_arm() { # $1 kind, $2 vfile
  local kind=$1 vfile=$2 A rc dlog rlog klog v="" red=""
  A=$BASE/$kind
  rm -rf "$A"
  mkdir -p "$A/bin" "$A/src" "$A/hf" "$A/legs" "$A/fix" "$A/log"
  cp "$SITE_B" "$A/src/sitecustomize.py"
  cp "$HOOK_B" "$A/src/xp09_probe_hook.py"
  cp "$CMP_B" "$A/src/xp09_probe_compare.py"
  # stale caps seeds prove the rm -rf + mkdir -p freshness law
  mkdir -p "$A/hf/xp09probe-m8probe" "$A/hf/xp09probe-m4probe"
  echo stale >"$A/hf/xp09probe-m8probe/stale"
  echo stale >"$A/hf/xp09probe-m4probe/stale"
  write_stubs "$A"
  derive_driver "$A/driver.sh" "$A/legs" "$A/hf" "$A/src" "$A/stub_runner.sh" \
    || { printf 'TWIN %s RED derive\n' "$kind" >"$vfile"; return 1; }
  case "$kind" in
    buildrefused) : >"$A/fix/build_fail"; echo 0 >"$A/fix/runner_rc" ;;
    green)   echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/allgreen.md" "$A/fix/report"; echo 0 >"$A/fix/cmp_rc" ;;
    s1red)   echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/s1red.md"   "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    readred) echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/readred.md" "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    v5red)   echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/v5red.md"   "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    metared) echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/metared.md" "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    nodata)  echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/nodata.md"  "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    noreport) echo 0 >"$A/fix/runner_rc"; : >"$A/fix/no_report" ;;
    runnerred) echo 3 >"$A/fix/runner_rc" ;;
    *) printf 'TWIN %s RED unknown-kind\n' "$kind" >"$vfile"; return 1 ;;
  esac
  (
    export PATH="$A/bin:$PATH" T_LOG="$A/log" T_FIX="$A/fix" T_HF="$A/hf"
    bash "$A/driver.sh"
  ) >"$A/driver_stdout.log" 2>&1
  rc=$?
  dlog="$A/legs/xp09probe-ladder.driver.log"
  rlog="$A/log/runner.log"
  klog="$A/log/docker.log"
  # every count is GATED (an existence-only green gate reds nothing --
  # the mount=0-green class this twin's own first run exposed)
  vc() { # $1 label, $2 expected, $3 actual
    v="$v $1=$3"
    [ "$3" = "$2" ] || red="$red $1"
  }
  # --- common asserts for every arm that reaches the legs ---
  if [ "$kind" != "buildrefused" ]; then
    for leg in m8probe m4probe; do
      vc "env_$leg" 1 "$(grep -c "^ENGINE_ENV=XP09_PROBE_DIR=/root/.cache/huggingface/xp09probe-$leg XP09_PROBE_MAX_STORE=40 XP09_PROBE_MAX_PREFILL=8$" "$rlog")"
      vc "caps_$leg" 1 "$(grep -c "^CAPS_OK $A/hf/xp09probe-$leg$" "$rlog")"
      vc "faces_$leg" 2 "$(grep -c '^FACES=battery,census,bench$' "$rlog")"
    done
    vc postures_m8 1 "$(grep -c '^POSTURES=qwen3.8-27b-fp8_tp2_target_mxfp8kv$' "$rlog")"
    vc postures_m4 1 "$(grep -c '^POSTURES=qwen3.8-27b-fp8_tp2_target_mxfp4kv$' "$rlog")"
    vc image 2 "$(grep -c '^IMAGE=twin-img-xp09probe$' "$rlog")"
  fi
  # --- per-kind asserts ---
  case "$kind" in
    buildrefused)
      [ "$rc" = "3" ] || red="$red rc=$rc"
      grep -q '^LADDER refuse probe_image_build_failed$' "$dlog" || red="$red refuse-line"
      vc legs_ran 0 "$(grep -c '^LADDER leg' "$dlog")"
      v="$v refuse-path-proven"
      ;;
    green)
      [ "$rc" = "0" ] || red="$red rc=$rc"
      vc probe_lines 16 "$(grep -c '^PROBE ' "$dlog")"
      vc inh2 2 "$(grep -c 'XP09_PROBE_VERDICT: S-INHERENT (all stages green at real geometry)' "$dlog")"
      vc crc0 2 "$(grep -c 'compare_rc=0' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=0$' "$dlog" || red="$red summary"
      ;;
    s1red|readred|v5red|metared)
      # the class-as-data law: a red class is the probe's deliverable
      # -- the leg is operationally green, the class is in the log.
      [ "$rc" = "0" ] || red="$red rc=$rc"
      case "$kind" in
        s1red)   cls='S-SCALE (the store/E8M0 path at real distributions)' ;;
        readred) cls='S-READ (the unpack/dequant walk at real geometry)' ;;
        v5red)   cls="S-V5 (the verify lane's fp16 packed lanes)" ;;
        metared) cls='S-META (the TQ metadata/reorder/limits integration)' ;;
      esac
      vc cls 2 "$(grep -c "XP09_PROBE_VERDICT: $cls" "$dlog")"
      vc crc1 2 "$(grep -c 'compare_rc=1' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=0$' "$dlog" || red="$red summary"
      ;;
    nodata)
      [ "$rc" = "2" ] || red="$red rc=$rc"
      vc nodata 2 "$(grep -c 'XP09_PROBE_VERDICT: NO-DATA' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=2$' "$dlog" || red="$red summary"
      ;;
    noreport)
      [ "$rc" = "2" ] || red="$red rc=$rc"
      vc noreport 2 "$(grep -c 'NO-REPORT (compare rc=1)' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=2$' "$dlog" || red="$red summary"
      ;;
    runnerred)
      [ "$rc" = "2" ] || red="$red rc=$rc"
      vc nocompare 2 "$(grep -c 'NO-COMPARE (runner rc=3' "$dlog")"
      vc noruns 0 "$(grep -c '^RUN ' "$klog")"
      grep -q '^LADDER summary legs=2 report_failures=2$' "$dlog" || red="$red summary"
      ;;
  esac
  # the mount/argv seams for every arm whose compare phase ran (the
  # argv pins the REAL compare invocation bytes: python3
  # /opt/xp09probe/xp09_probe_compare.py /caps /work/probe_report.md)
  case "$kind" in
    green|s1red|readred|v5red|metared|nodata|noreport)
      for leg in m8probe m4probe; do
        vc "mount_$leg" 1 "$(grep -c "^RUN caps=$A/hf/xp09probe-$leg work=$A/legs/$leg argv=--rm .*xp09_probe_compare\.py /caps /work/probe_report\.md$" "$klog")"
      done
      vc dockerfile 1 "$(grep -c '^FROM twin-img$' "$klog")"
      vc ctx3 3 "$(grep -c '^CTX_OK ' "$klog")"
      ;;
  esac
  if [ -n "$red" ]; then
    printf 'TWIN %s RED%s%s\n' "$kind" "$red" "$v" >"$vfile"
    return 1
  fi
  printf 'TWIN %s GREEN %s\n' "$kind" "$v" >"$vfile"
  return 0
}

# ------------------------------------------------------------------ #
# The modes                                                           #
# ------------------------------------------------------------------ #
mkdir -p "$BASE"
write_fixtures "$BASE/fixtures"

if [ "$MODE" = "serial" ]; then
  static_pins || exit 1
  fails=0
  for a in $ARMS; do
    run_arm "$a" "$BASE/v.$a" || fails=$((fails + 1))
  done
  for a in $ARMS; do cat "$BASE/v.$a"; done
  emit "SERIAL arms=$(echo $ARMS | wc -w) fails=$fails"
  exit "$fails"
fi

if [ "$MODE" = "parallel" ]; then
  static_pins || exit 1
  fails=0
  for a in $ARMS; do
    run_arm "$a" "$BASE/vp.$a" &
  done
  wait
  for a in $ARMS; do
    cat "$BASE/vp.$a"
    grep -q ' GREEN ' "$BASE/vp.$a" || fails=$((fails + 1))
  done
  emit "PARALLEL arms=$(echo $ARMS | wc -w) fails=$fails"
  exit "$fails"
fi

# mode full: serial + parallel, byte-compared (the D-37 EQUIVALENT)
s=$BASE/serial.out p=$BASE/parallel.out
bash "$0" serial "$BASE.s" >"$s" 2>&1; src=$?
bash "$0" parallel "$BASE.p" >"$p" 2>&1; prc=$?
# the two runs' arm verdict lines must be byte-identical
sed -i '/^TWIN SERIAL/d;/^TWIN PARALLEL/d' "$s"
sed -i '/^TWIN SERIAL/d;/^TWIN PARALLEL/d' "$p"
if cmp -s "$s" "$p" && [ "$src" = "0" ] && [ "$prc" = "0" ]; then
  emit "FULL GREEN serial=$src parallel=$prc EQUIVALENT"
  cat "$s"
  exit 0
fi
emit "FULL RED serial=$src parallel=$prc EQUIVALENCE-BROKEN"
diff "$s" "$p" | head -20
exit 1
