# The flash twin derive: xp09_probe_twin.sh -> xp09_flash_twin.sh by
# count-asserted needle edits (never a retype; the standing law).
# Every needle is asserted to occur exactly EXPECT times in the
# proven bytes before the replace; a count mismatch refuses the
# derive (the equal-prefix invisible-diff class this asserts away).
from __future__ import annotations

SRC = r"C:\Projects\vllm-xpu\.scratch\xp09_probe_twin.sh"
DST = r"C:\Projects\vllm-xpu\.scratch\xp09_flash_twin.sh"

data = open(SRC, encoding="utf-8", newline="").read()


def rep(old: str, new: str, n: int = 1) -> None:
    got = data.count(old)
    assert got == n, f"needle count {got} != {n}: {old[:72]!r}"
    globals()["data"] = data.replace(old, new)


# 1. The header block (lines 2-20 of the proven bytes).
rep(
    """# The XP-09 probe whole-runner twin (the standing pre-rig-runner-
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
# burns a boot.""",
    """# The XP-09 flash-path whole-runner twin (the standing pre-rig-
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
# the persisted caps -- a compare defect never burns a boot.""",
)

# 2. The file vars (the flash driver + the flash compare; the probe
# compare STAYS as CMP0_B -- the flash compare imports it).
rep(
    'DRIVER_B=$SRC/xp09_probe_ladder.sh\n',
    'DRIVER_B=$SRC/xp09_flash_ladder.sh\n',
)
rep(
    'CMP_B=$SRC/xp09_probe_compare.py\n',
    'CMP_B=$SRC/xp09_flash_compare.py\nCMP0_B=$SRC/xp09_probe_compare.py\n',
)

# 3. The arm set (the flash classes replace the probe class arms;
# facered proves the face-gate routing law -- a runner rc=1 still
# reaches the compare).
rep(
    'ARMS="buildrefused green s1red readred v5red metared nodata noreport runnerred"',
    'ARMS="buildrefused green newclass metared nodata noreport runnerred facered"',
)

# 4. SP1/SP1b: the compile + CR set covers both compares.
rep(
    'bash -n "$DRIVER_B" && python3 -m py_compile "$HOOK_B" "$CMP_B" "$SITE_B" \\',
    'bash -n "$DRIVER_B" && python3 -m py_compile "$HOOK_B" "$CMP_B" "$CMP0_B" "$SITE_B" \\',
)
rep(
    'for f in "$DRIVER_B" "$HOOK_B" "$CMP_B" "$SITE_B"; do',
    'for f in "$DRIVER_B" "$HOOK_B" "$CMP_B" "$CMP0_B" "$SITE_B"; do',
)

# 5. SP5: the compare pins -- the flash law replaces the class map.
rep(
    """  # SP5: the compare's class map -- each class string exactly once,
  # the NO-DATA forms, the newline law, the declared gates.
  for cls in 'S-SCALE (the store/E8M0 path at real distributions)' \\
             'S-READ (the unpack/dequant walk at real geometry)' \\
             "S-V5 (the verify lane's fp16 packed lanes)" \\
             'S-META (the TQ metadata/reorder/limits integration)' \\
             'S-INHERENT (all stages green at real geometry)'; do
    [ "$(grep -cF "$cls" "$CMP_B")" = "1" ] || red="$red SP5cls"
  done
  [ "$(grep -c 'VERDICT: NO-DATA' "$CMP_B")" = "2" ] || red="$red SP5nodata"
  grep -q 'newline="\\\\n"' "$CMP_B" || red="$red SP5newline"
  grep -q 'V5_GATE = 2e-3' "$CMP_B" || red="$red SP5gate"
""",
    """  # SP5: the flash compare's own law -- the declared gate, the verdict
  # assigns, the newline law, the population pins: the double-cast
  # model present, the base-import present (DRY over the probe
  # compare), and the OPPOSITE-population pin -- the flash compare
  # must NEVER roundtrip the fresh chunk (the S2B reference defect's
  # class, forbidden on this path by the plan's population law).
  [ "$(grep -c 'FLASH_REL_GATE = 1e-2' "$CMP_B")" = "1" ] || red="$red SP5gate"
  for v in 'verdict = "CONFIRMED"' 'verdict = "NEW-CLASS"' \\
           'verdict = "INSTRUMENT-FAIL"'; do
    [ "$(grep -cF "$v" "$CMP_B")" = "1" ] || red="$red SP5v"
  done
  [ "$(grep -c 'VERDICT: NO-DATA' "$CMP_B")" = "1" ] || red="$red SP5nodata"
  grep -q 'newline="\\\\n"' "$CMP_B" || red="$red SP5newline"
  grep -q 'to(torch.float16).to(torch.bfloat16)' "$CMP_B" \\
    || red="$red SP5castmodel"
  grep -q 'import xp09_probe_compare as base' "$CMP_B" \\
    || red="$red SP5baseimport"
  [ "$(grep -c 'encode_mxfp' "$CMP_B")" = "0" ] || red="$red SP5popwrong"
""",
)

# 6. SP6: the reservation seams.
rep(
    "grep -q 'XP09_PROBE_MAX_STORE=40 XP09_PROBE_MAX_PREFILL=8' \"$DRIVER_B\" \\",
    "grep -q 'XP09_PROBE_MAX_STORE=0 XP09_PROBE_MAX_PREFILL=16 XP09_PROBE_MIN_Q=128' \"$DRIVER_B\" \\",
)
rep(
    "grep -q 'VLLM_TEST_XPU_FACES=battery,census,bench' \"$DRIVER_B\" \\",
    "grep -q 'VLLM_TEST_XPU_FACES=battery,bench' \"$DRIVER_B\" \\",
)

# 7. SP7: the fixture token family.
rep(
    "grep -oE 'XP09_PROBE_[A-Z0-9_]+'",
    "grep -oE 'XP09_FLASH_[A-Z0-9_]+'",
)

# 8. SP9 (NEW, before the static_pins red exit): the min-q pins --
# the env default (inert without the knob) and the ORDERING law
# inside _begin: the min-q gate PRECEDES the budget check.
rep(
    """  if [ -n "$red" ]; then
    emit "STATIC RED$red"
    return 1
  fi
  emit "STATIC GREEN (parse+cr+eagerorder+row0+site+classes+seams)\"""",
    """  # SP9: the reservation gate's own bytes -- the env default (inert
  # without the knob), and the ORDERING law inside _begin: the min-q
  # gate must PRECEDE the budget check (an excluded call never spends
  # budget -- the probe-era lesson this leg exists to fix).
  grep -q 'XP09_PROBE_MIN_Q", "0"' "$HOOK_B" || red="$red SP9default"
  local mq bud
  mq=$(awk '/def _begin/,/return _COUNTS\\[kind\\]/' "$HOOK_B" | grep -n 'if n_tok <= _MIN_Q:' | head -1 | cut -d: -f1)
  bud=$(awk '/def _begin/,/return _COUNTS\\[kind\\]/' "$HOOK_B" | grep -n 'if _COUNTS\\[kind\\] >= _BUDGET\\[kind\\]' | head -1 | cut -d: -f1)
  [ -n "$mq" ] && [ -n "$bud" ] && [ "$mq" -lt "$bud" ] || red="$red SP9order"
  # SP10: the face-gate routing law -- the NO-COMPARE gate is the
  # refusal class ALONE (rc=3); a face red (rc=1) must still reach
  # the compare (the caps bank either way; root-caused live
  # 2026-12-26 from the m8flash battery repeat-divergence).
  grep -q 'runner rc=3 refusal' "$DRIVER_B" || red="$red SP10refusalgate"
  [ "$(grep -c 'NO-COMPARE (runner rc=\\$rc' "$DRIVER_B")" = "0" ] || red="$red SP10oldgate"
  if [ -n "$red" ]; then
    emit "STATIC RED$red"
    return 1
  fi
  emit "STATIC GREEN (parse+cr+eagerorder+row0+site+flashlaw+seams+minqorder+routing)\"""",
)

# 9. derive_driver: the flash driver's var names.
rep(
    """for needle in '^LEGS=' '^RUNNER=' '^PROBE_SRC=' '^HF_PROBE=' '^IMG=' '^PROBE_IMG='; do""",
    """for needle in '^LEGS=' '^RUNNER=' '^SRC=' '^HF_PROBE=' '^IMG=' '^FLASH_IMG='; do""",
)
rep(
    '      -e "s|^PROBE_SRC=.*|PROBE_SRC=$src|" \\\n',
    '      -e "s|^SRC=.*|SRC=$src|" \\\n',
)
rep(
    '      -e "s|^PROBE_IMG=.*|PROBE_IMG=twin-img-xp09probe|" \\\n',
    '      -e "s|^FLASH_IMG=.*|FLASH_IMG=twin-img-xp09flash|" \\\n',
)

# 10. The fixtures block: the flash report forms.
rep(
    """  cat >"$d/allgreen.md" <<'EOF'
XP09_PROBE_LOAD captures store=40 prefill=8
XP09_PROBE_S1_STORE_OK slots=1 mismatched=0 first=
XP09_PROBE_S2_DEQUANT_OK elems=1 nonzero=0 maxdiff=0.0
XP09_PROBE_S2B_CONT_OK rows=1 maxdiff=0.0 atol=0.05
XP09_PROBE_S3_V2_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S3_V5_OK captures=1 v2_maxdiff=0.000e+00 (allclose 0.001/0.0001) v5_vs_v2=0.000e+00 (gate 0.002)
XP09_PROBE_S4_META_OK OK (captures=1)
XP09_PROBE_VERDICT: S-INHERENT (all stages green at real geometry)
EOF""",
    """  cat >"$d/allgreen.md" <<'EOF'
XP09_FLASH_META_OK: usable_census usable=8/8 rows=384 rel_max=2.860e-03 gate=0.01 abs_max=1.1e-01 fp16_delta_max=0.000e+00 shapes=[cap_prefill_001_p1.pt: q_len=832 cached=832]
XP09_FLASH_OK
XP09_FLASH_VERDICT: CONFIRMED
EOF""",
)
rep(
    """  cat >"$d/s1red.md" <<'EOF'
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
}""",
    """  cat >"$d/newclass.md" <<'EOF'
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
}""",
)

# 11. The docker stub: the ctx list + the report target.
rep(
    "for f in sitecustomize.py xp09_probe_hook.py xp09_probe_compare.py; do",
    "for f in sitecustomize.py xp09_probe_hook.py xp09_probe_compare.py xp09_flash_compare.py; do",
)
rep(
    'cp "$T_FIX/report" "$work/probe_report.md" || exit 1',
    'cp "$T_FIX/report" "$work/flash_report.md" || exit 1',
)

# 12. The stub runner's caps prefix.
rep(
    'capsh="$T_HF/xp09probe-$leg"',
    'capsh="$T_HF/xp09flash-$leg"',
)

# 13. run_arm: both compares ship to the arm src.
rep(
    '  cp "$CMP_B" "$A/src/xp09_probe_compare.py"\n',
    '  cp "$CMP_B" "$A/src/xp09_flash_compare.py"\n'
    '  cp "$CMP0_B" "$A/src/xp09_probe_compare.py"\n',
)

# 14. The stale-caps seeds (the freshness law, flash names).
rep(
    'mkdir -p "$A/hf/xp09probe-m8probe" "$A/hf/xp09probe-m4probe"',
    'mkdir -p "$A/hf/xp09flash-m8flash" "$A/hf/xp09flash-m4flash"',
)
rep('echo stale >"$A/hf/xp09probe-m8probe/stale"',
    'echo stale >"$A/hf/xp09flash-m8flash/stale"')
rep('echo stale >"$A/hf/xp09probe-m4probe/stale"',
    'echo stale >"$A/hf/xp09flash-m4flash/stale"')

# 15. The leg loops (both sites: the env loop + the mount loop).
rep("for leg in m8probe m4probe; do", "for leg in m8flash m4flash; do", 2)

# 16. The common env/caps/faces/image asserts.
rep(
    'vc "env_$leg" 1 "$(grep -c "^ENGINE_ENV=XP09_PROBE_DIR=/root/.cache/huggingface/xp09probe-$leg XP09_PROBE_MAX_STORE=40 XP09_PROBE_MAX_PREFILL=8$" "$rlog")"',
    'vc "env_$leg" 1 "$(grep -c "^ENGINE_ENV=XP09_PROBE_DIR=/root/.cache/huggingface/xp09flash-$leg XP09_PROBE_MAX_STORE=0 XP09_PROBE_MAX_PREFILL=16 XP09_PROBE_MIN_Q=128$" "$rlog")"',
)
rep(
    'vc "caps_$leg" 1 "$(grep -c "^CAPS_OK $A/hf/xp09probe-$leg$" "$rlog")"',
    'vc "caps_$leg" 1 "$(grep -c "^CAPS_OK $A/hf/xp09flash-$leg$" "$rlog")"',
)
rep(
    "vc \"faces_$leg\" 2 \"$(grep -c '^FACES=battery,census,bench$' \"$rlog\")\"",
    "vc \"faces_$leg\" 2 \"$(grep -c '^FACES=battery,bench$' \"$rlog\")\"",
)
rep(
    "vc image 2 \"$(grep -c '^IMAGE=twin-img-xp09probe$' \"$rlog\")\"",
    "vc image 2 \"$(grep -c '^IMAGE=twin-img-xp09flash$' \"$rlog\")\"",
)

# 17. The driverlog name + the refuse line.
rep(
    'dlog="$A/legs/xp09probe-ladder.driver.log"',
    'dlog="$A/legs/xp09flash-ladder.driver.log"',
)
rep(
    "grep -q '^LADDER refuse probe_image_build_failed$' \"$dlog\" || red=\"$red refuse-line\"",
    "grep -q '^LADDER refuse flash_image_build_failed$' \"$dlog\" || red=\"$red refuse-line\"",
)

# 18. The arm-fixture setup block.
rep(
    """    green)   echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/allgreen.md" "$A/fix/report"; echo 0 >"$A/fix/cmp_rc" ;;
    s1red)   echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/s1red.md"   "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    readred) echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/readred.md" "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    v5red)   echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/v5red.md"   "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    metared) echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/metared.md" "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;""",
    """    green)   echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/allgreen.md" "$A/fix/report"; echo 0 >"$A/fix/cmp_rc" ;;
    newclass) echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/newclass.md" "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    metared) echo 0 >"$A/fix/runner_rc"; cp "$BASE/fixtures/metared.md" "$A/fix/report"; echo 1 >"$A/fix/cmp_rc" ;;
    facered) echo 1 >"$A/fix/runner_rc"; cp "$BASE/fixtures/allgreen.md" "$A/fix/report"; echo 0 >"$A/fix/cmp_rc" ;;""",
)

# 19. The green arm asserts.
rep(
    """    green)
      [ "$rc" = "0" ] || red="$red rc=$rc"
      vc probe_lines 16 "$(grep -c '^PROBE ' "$dlog")"
      vc inh2 2 "$(grep -c 'XP09_PROBE_VERDICT: S-INHERENT (all stages green at real geometry)' "$dlog")"
      vc crc0 2 "$(grep -c 'compare_rc=0' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=0$' "$dlog" || red="$red summary"
      ;;""",
    """    green)
      [ "$rc" = "0" ] || red="$red rc=$rc"
      vc flash_lines 6 "$(grep -c '^FLASH ' "$dlog")"
      vc confirmed2 2 "$(grep -c 'XP09_FLASH_VERDICT: CONFIRMED' "$dlog")"
      vc crc0 2 "$(grep -c 'compare_rc=0' "$dlog")"
      grep -q '^LADDER summary legs=2 report_failures=0$' "$dlog" || red="$red summary"
      ;;""",
)

# 20. The class-as-data arms.
rep(
    """    s1red|readred|v5red|metared)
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
      ;;""",
    """    newclass|metared)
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
      ;;""",
)

# 20b. The facered per-kind case (inserted before the probe twin's
# runnerred case): a runner rc=1 still reaches the compare, the
# verdict banks, the leg is operationally green (class-as-data).
rep(
    """    runnerred)
      [ "$rc" = "2" ] || red="$red rc=$rc"
      vc nocompare 2 "$(grep -c 'NO-COMPARE (runner rc=3' "$dlog")\"""",
    """    facered)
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
      vc nocompare 2 "$(grep -c 'NO-COMPARE (runner rc=3' "$dlog")\"""",
)

# 21. The nodata arm's verdict grep.
rep(
    "vc nodata 2 \"$(grep -c 'XP09_PROBE_VERDICT: NO-DATA' \"$dlog\")\"",
    "vc nodata 2 \"$(grep -c 'XP09_FLASH_VERDICT: NO-DATA' \"$dlog\")\"",
)

# 22. The mount/argv seam block (comment + case list + assert + ctx).
rep(
    """  # the mount/argv seams for every arm whose compare phase ran (the
  # argv pins the REAL compare invocation bytes: python3
  # /opt/xp09probe/xp09_probe_compare.py /caps /work/probe_report.md)
  case "$kind" in
    green|s1red|readred|v5red|metared|nodata|noreport)""",
    """  # the mount/argv seams for every arm whose compare phase ran (the
  # argv pins the REAL compare invocation bytes: python3
  # /opt/xp09probe/xp09_flash_compare.py /caps /work/flash_report.md)
  case "$kind" in
    green|newclass|metared|nodata|noreport|facered)""",
)
rep(
    'vc "mount_$leg" 1 "$(grep -c "^RUN caps=$A/hf/xp09probe-$leg work=$A/legs/$leg argv=--rm .*xp09_probe_compare\\.py /caps /work/probe_report\\.md$" "$klog")"',
    'vc "mount_$leg" 1 "$(grep -c "^RUN caps=$A/hf/xp09flash-$leg work=$A/legs/$leg argv=--rm .*xp09_flash_compare\\.py /caps /work/flash_report\\.md$" "$klog")"',
)
rep(
    'vc ctx3 3 "$(grep -c \'^CTX_OK \' "$klog")"',
    'vc ctx4 4 "$(grep -c \'^CTX_OK \' "$klog")"',
)

open(DST, "w", encoding="utf-8", newline="").write(data)
print(f"DERIVE_OK bytes={len(data)}")
