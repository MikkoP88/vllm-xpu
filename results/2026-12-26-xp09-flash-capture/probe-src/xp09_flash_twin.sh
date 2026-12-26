#!/bin/bash
# The XP-09 flash-path whole-runner twin (the standing pre-rig-
# runner-validation directive; D-35/36/37) -- the flash capture ladder
# driven END-TO-END over stub docker, a stub runner, and stub compare
# fixtures, the driver derived from the EXACT emitted bytes by
# count-asserted needle edits (never a retype), the class relay, the
# refusal arms, and the env/caps/mount seams asserted from the
# stubs' own records.
#
# The compare's torch math is IN-IMAGE by design (the host carries no
# torch): this twin proves the DRIVER's plumbing, the reservation
# seams (MIN_Q/MAX_STORE=0/MAX_PREFILL=16, faces battery,bench), and
# the hook's structural laws incl. the min-q ordering (an excluded
# call never spends budget). The rig's compare phase is retryable on
# the persisted caps -- a compare defect never burns a boot.
#
# D-37: mode serial runs the arms in order; mode parallel runs the
# same self-contained arms concurrently; mode full runs BOTH and
# byte-compares the verdict lines (EQUIVALENT). No timestamps, pids,
# or randomness in verdict lines (the stability law: two full runs
# byte-comparable).
set -u
REPO=/mnt/c/Projects/vllm-xpu
SRC=$REPO/.scratch
DRIVER_B=$SRC/xp09_flash_ladder.sh
HOOK_B=$SRC/xp09_probe_hook.py
SITE_B=$SRC/xp09_sitecustomize.py
CMP_B=$SRC/xp09_flash_compare.py
CMP0_B=$SRC/xp09_probe_compare.py
MODE=${1:-full}
BASE=${2:-/tmp/xp09twin}

ARMS="buildrefused green newclass metared nodata noreport runnerred facered"

emit() { printf 'TWIN %s\n' "$*"; }

# ------------------------------------------------------------------ #
# Static pins over the exact authored bytes                           #
# ------------------------------------------------------------------ #
static_pins() {
  local ok=0 red=""
  # SP1: the parse gates over the exact emitted bytes
  bash -n "$DRIVER_B" && python3 -m py_compile "$HOOK_B" "$CMP_B" "$CMP0_B" "$SITE_B" \
    || red="$red SP1parse"
  # SP1b: the CR census (byte count, never a line-grep)
  for f in "$DRIVER_B" "$HOOK_B" "$CMP_B" "$CMP0_B" "$SITE_B"; do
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
  # SP5: the flash compare's own law -- the declared gate, the verdict
  # assigns, the newline law, the population pins: the double-cast
  # model present, the base-import present (DRY over the probe
  # compare), and the OPPOSITE-population pin -- the flash compare
  # must NEVER roundtrip the fresh chunk (the S2B reference defect's
  # class, forbidden on this path by the plan's population law).
  [ "$(grep -c 'FLASH_REL_GATE = 1e-2' "$CMP_B")" = "1" ] || red="$red SP5gate"
  for v in 'verdict = "CONFIRMED"' 'verdict = "NEW-CLASS"' \
           'verdict = "INSTRUMENT-FAIL"'; do
    [ "$(grep -cF "$v" "$CMP_B")" = "1" ] || red="$red SP5v"
  done
  [ "$(grep -c 'VERDICT: NO-DATA' "$CMP_B")" = "1" ] || red="$red SP5nodata"
  grep -q 'newline="\\n"' "$CMP_B" || red="$red SP5newline"
  grep -q 'to(torch.float16).to(torch.bfloat16)' "$CMP_B" \
    || red="$red SP5castmodel"
  grep -q 'import xp09_probe_compare as base' "$CMP_B" \
    || red="$red SP5baseimport"
  [ "$(grep -c 'encode_mxfp' "$CMP_B")" = "0" ] || red="$red SP5popwrong"
  # SP6: the driver's seam literals (the env knobs + the faces)
  grep -q 'XP09_PROBE_MAX_STORE=0 XP09_PROBE_MAX_PREFILL=16 XP09_PROBE_MIN_Q=128' "$DRIVER_B" \
    || red="$red SP6env"
  grep -q 'VLLM_TEST_XPU_FACES=battery,bench' "$DRIVER_B" \
    || red="$red SP6faces"
  # SP7: every fixture's emitted form exists in the compare's own bytes
  # (the fixtures mirror the compare, never invent forms)
  for fx in "$BASE"/fixtures/*.md; do
    for tok in $(grep -oE 'XP09_FLASH_[A-Z0-9_]+' "$fx" | sort -u); do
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
  # SP9: the reservation gate's own bytes -- the env default (inert
  # without the knob), and the ORDERING law inside _begin: the min-q
  # gate must PRECEDE the budget check (an excluded call never spends
  # budget -- the probe-era lesson this leg exists to fix).
  grep -q 'XP09_PROBE_MIN_Q", "0"' "$HOOK_B" || red="$red SP9default"
  local mq bud
  mq=$(awk '/def _begin/,/return _COUNTS\[kind\]/' "$HOOK_B" | grep -n 'if n_tok <= _MIN_Q:' | head -1 | cut -d: -f1)
  bud=$(awk '/def _begin/,/return _COUNTS\[kind\]/' "$HOOK_B" | grep -n 'if _COUNTS\[kind\] >= _BUDGET\[kind\]' | head -1 | cut -d: -f1)
  [ -n "$mq" ] && [ -n "$bud" ] && [ "$mq" -lt "$bud" ] || red="$red SP9order"
  # SP10: the face-gate routing law -- the NO-COMPARE gate is the
  # refusal class ALONE (rc=3); a face red (rc=1) must still reach
  # the compare (the caps bank either way; root-caused live
  # 2026-12-26 from the m8flash battery repeat-divergence).
  grep -q 'runner rc=3 refusal' "$DRIVER_B" || red="$red SP10refusalgate"
  [ "$(grep -c 'NO-COMPARE (runner rc=\$rc' "$DRIVER_B")" = "0" ] || red="$red SP10oldgate"
  if [ -n "$red" ]; then
    emit "STATIC RED$red"
    return 1
  fi
  emit "STATIC GREEN (parse+cr+eagerorder+row0+site+flashlaw+seams+minqorder+routing)"
  return 0
}

# ------------------------------------------------------------------ #
# The derive: count-asserted needle edits of the exact driver bytes   #
# ------------------------------------------------------------------ #
derive_driver() { # $1 out, $2 legs, $3 hf, $4 src, $5 runner
  local out=$1 legs=$2 hf=$3 src=$4 runner=$5 needle n
  for needle in '^LEGS=' '^RUNNER=' '^SRC=' '^HF_PROBE=' '^IMG=' '^FLASH_IMG='; do
    n=$(grep -cE "$needle" "$DRIVER_B") || true
    [ "$n" = "1" ] || { emit "DERIVE RED $needle count=$n"; return 1; }
  done
  sed -e "s|^LEGS=.*|LEGS=$legs|" \
      -e "s|^RUNNER=.*|RUNNER=$runner|" \
      -e "s|^SRC=.*|SRC=$src|" \
      -e "s|^HF_PROBE=.*|HF_PROBE=$hf|" \
      -e "s|^IMG=.*|IMG=twin-img|" \
      -e "s|^FLASH_IMG=.*|FLASH_IMG=twin-img-xp09flash|" \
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
XP09_FLASH_META_OK: usable_census usable=8/8 rows=384 rel_max=2.860e-03 gate=0.01 abs_max=1.1e-01 fp16_delta_max=0.000e+00 shapes=[cap_prefill_001_p1.pt: q_len=832 cached=832]
XP09_FLASH_OK
XP09_FLASH_VERDICT: CONFIRMED
EOF
  cat >"$d/newclass.md" <<'EOF'
XP09_FLASH_META_OK: usable_census usable=8/8 rows=384 rel_max=3.100e-01 gate=0.01 abs_max=9.9e+00 fp16_delta_max=0.000e+00 shapes=[cap_prefill_001_p1.pt: q_len=832 cached=832]
XP09_FLASH_OK: FAIL
XP09_FLASH_VERDICT: NEW-CLASS
EOF
  cat >"$d/metared.md" <<'EOF'
XP09_FLASH_META: FAIL usable=3/8 rows=144 rel_max=0.000e+00 gate=0.01 abs_max=0.0e+00 fp16_delta_max=0.000e+00 shapes=[cap_prefill_001_p1.pt: covered=False distinct=True cont=True q_len=4]
XP09_FLASH_OK: FAIL
XP09_FLASH_VERDICT: INSTRUMENT-FAIL
EOF
  cat >"$d/nodata.md" <<'EOF'
XP09_FLASH_META: NOT_CENSUSED (no prefill captures)
XP09_FLASH_OK: NO-DATA
XP09_FLASH_VERDICT: NO-DATA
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
      for f in sitecustomize.py xp09_probe_hook.py xp09_probe_compare.py xp09_flash_compare.py; do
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
      cp "$T_FIX/report" "$work/flash_report.md" || exit 1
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
capsh="$T_HF/xp09flash-$leg"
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
  cp "$CMP_B" "$A/src/xp09_flash_compare.py"
  cp "$CMP0_B" "$A/src/xp09_probe_compare.py"
  # stale caps seeds prove the rm -rf + mkdir -p freshness law
  mkdir -p "$A/hf/xp09flash-m8flash" "$A/hf/xp09flash-m4flash"
  echo stale >"$A/hf/xp09flash-m8flash/stale"
  echo stale >"$A/hf/xp09flash-m4flash/stale"
  write_stubs "$A"
  derive_driver "$A/driver.sh" "$A/legs" "$A/hf" "$A/src" "$A/stub_runner.sh" \
    || { printf 'TWIN %s RED derive\n' "$kind" >"$vfile"; return 1; }
  case "$kind" in
    buildrefused) : >"$A/fix/build_fail"; echo 0 >"$A/fix/runner_rc" ;;
    green)   echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/allgreen.md" "$A/fix/report"; echo 0 >"$A/fix/cmp_rc" ;;
    newclass) echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/newclass.md" "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    metared) echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/metared.md" "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    facered) echo 1 >"$A/fix/runner_rc"; cp "$BASE/fixtures/allgreen.md" "$A/fix/report"; echo 0 >"$A/fix/cmp_rc" ;;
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
  dlog="$A/legs/xp09flash-ladder.driver.log"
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
    for leg in m8flash m4flash; do
      vc "env_$leg" 1 "$(grep -c "^ENGINE_ENV=XP09_PROBE_DIR=/root/.cache/huggingface/xp09flash-$leg XP09_PROBE_MAX_STORE=0 XP09_PROBE_MAX_PREFILL=16 XP09_PROBE_MIN_Q=128$" "$rlog")"
      vc "caps_$leg" 1 "$(grep -c "^CAPS_OK $A/hf/xp09flash-$leg$" "$rlog")"
      vc "faces_$leg" 2 "$(grep -c '^FACES=battery,bench$' "$rlog")"
    done
    vc postures_m8 1 "$(grep -c '^POSTURES=qwen3.8-27b-fp8_tp2_target_mxfp8kv$' "$rlog")"
    vc postures_m4 1 "$(grep -c '^POSTURES=qwen3.8-27b-fp8_tp2_target_mxfp4kv$' "$rlog")"
    vc image 2 "$(grep -c '^IMAGE=twin-img-xp09flash$' "$rlog")"
  fi
  # --- per-kind asserts ---
  case "$kind" in
    buildrefused)
      [ "$rc" = "3" ] || red="$red rc=$rc"
      grep -q '^LADDER refuse flash_image_build_failed$' "$dlog" || red="$red refuse-line"
      vc legs_ran 0 "$(grep -c '^LADDER leg' "$dlog")"
      v="$v refuse-path-proven"
      ;;
    green)
      [ "$rc" = "0" ] || red="$red rc=$rc"
      vc flash_lines 6 "$(grep -c '^FLASH ' "$dlog")"
      vc confirmed2 2 "$(grep -c 'XP09_FLASH_VERDICT: CONFIRMED' "$dlog")"
      vc crc0 2 "$(grep -c 'compare_rc=0' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=0$' "$dlog" || red="$red summary"
      ;;
    newclass|metared)
      # the class-as-data law: a red class is the leg's deliverable
      # -- the leg is operationally green, the class is in the log.
      [ "$rc" = "0" ] || red="$red rc=$rc"
      case "$kind" in
        newclass) cls='NEW-CLASS' ;;
        metared)  cls='INSTRUMENT-FAIL' ;;
      esac
      vc cls 2 "$(grep -c "XP09_FLASH_VERDICT: $cls" "$dlog")"
      vc crc1 2 "$(grep -c 'compare_rc=1' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=0$' "$dlog" || red="$red summary"
      ;;
    nodata)
      [ "$rc" = "2" ] || red="$red rc=$rc"
      vc nodata 2 "$(grep -c 'XP09_FLASH_VERDICT: NO-DATA' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=2$' "$dlog" || red="$red summary"
      ;;
    noreport)
      [ "$rc" = "2" ] || red="$red rc=$rc"
      vc noreport 2 "$(grep -c 'NO-REPORT (compare rc=1)' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=2$' "$dlog" || red="$red summary"
      ;;
    facered)
      # the face-gate routing law: a runner rc=1 (the battery's
      # quality red) still runs the compare over the banked caps --
      # the verdict banks, the leg is operationally green.
      [ "$rc" = "0" ] || red="$red rc=$rc"
      vc rcred 2 "$(grep -c '^LADDER leg m[48]flash rc=1 ' "$dlog")"
      vc confirmed2 2 "$(grep -c 'XP09_FLASH_VERDICT: CONFIRMED' "$dlog")"
      vc crc0 2 "$(grep -c 'compare_rc=0' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=0$' "$dlog" || red="$red summary"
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
  # /opt/xp09probe/xp09_flash_compare.py /caps /work/flash_report.md)
  case "$kind" in
    green|newclass|metared|nodata|noreport|facered)
      for leg in m8flash m4flash; do
        vc "mount_$leg" 1 "$(grep -c "^RUN caps=$A/hf/xp09flash-$leg work=$A/legs/$leg argv=--rm .*xp09_flash_compare\.py /caps /work/flash_report\.md$" "$klog")"
      done
      vc dockerfile 1 "$(grep -c '^FROM twin-img$' "$klog")"
      vc ctx4 4 "$(grep -c '^CTX_OK ' "$klog")"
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
