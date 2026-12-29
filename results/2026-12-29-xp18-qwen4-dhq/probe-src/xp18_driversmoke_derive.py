# The XP-18 driver-smoke derive (2026-12-29): count-asserted needle
# edits over the banked XP-15 driver smoke (results/2026-12-29-xp15-
# qwen4-offleg/probe-src/xp15_driver_smoke.sh) -- never a retype. The
# two-leg form: the extraction asserts the parametrized knobs
# ($posture/$faces, never a literal bench), leg() runs twice (barleg
# battery / dhqleg battery,bench) against the stub runner, and the
# check() asserts each leg's exact env line + the driver log's leg
# lines carry the posture/faces fields.
import io

SRC = (r"C:\Projects\vllm-xpu\results\2026-12-29-xp15-qwen4-offleg"
       r"\probe-src\xp15_driver_smoke.sh")
DST = r"C:\Projects\vllm-xpu\.scratch\xp18_driver_smoke.sh"

with io.open(SRC, encoding="utf-8", newline="") as fh:
    b = fh.read()
assert "\r" not in b

HEADER_OLD = b[: b.index("\nset -euo pipefail")]
HEADER_NEW = """# The XP-18 DRIVER smoke: the two-leg driver's own leg() mechanism
# proven host-side against a stub runner -- the validation class the
# xp10 launch 1 exposed live on the rig (a knob word from an expansion
# becomes the COMMAND word, rc=127; the twin had validated the
# RUNNER's handling, never the DRIVER's own passing mechanism). The
# real leg() bytes are extracted from the driver's own file (never
# retyped; extracted to a file then sourced, never eval'd -- the
# harness-splice law) and run against a stub runner that records its
# environment; the smoke asserts the knobs reach the runner exactly
# per leg (the GA stock image, the leg's own posture and faces, the
# out dir) and the driver log carries both leg lines with no 127
# class"""


def rep(old, new, count=1):
    global b
    n = b.count(old)
    assert n == count, "needle census %d != %d: %r" % (n, count, old[:70])
    b = b.replace(old, new)


rep(HEADER_OLD, HEADER_NEW)

rep('DRIVER=$HERE/xp15_offleg_driver.sh\n',
    'DRIVER=$HERE/xp18_dhq_driver.sh\n')

# the extraction asserts: the parametrized knob forms, never literals.
rep('''grep -q 'VLLM_TEST_XPU_FACES=bench' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- the bench face missing from leg()"; exit 1; }
''',
    '''grep -q 'VLLM_TEST_XPU_FACES=$faces' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- the faces knob missing from leg()"; exit 1; }
grep -q 'VLLM_TEST_XPU_POSTURES=$posture' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- the posture knob missing from leg()"; exit 1; }
''')

# the two legs + the parametrized postures.
rep('POSTURE=stub-posture\n',
    'POSTURE_A=stub-stock\nPOSTURE_B=stub-dhq\n')
rep('leg offleg\n',
    'leg barleg "$POSTURE_A" battery\n'
    'leg dhqleg "$POSTURE_B" battery,bench\n')

# check(): each leg's exact env line.
rep('''check() {  # check <leg>
  local line
  line=$(cat "$LEGS/$1.env.txt")
  case $line in
    "FACES=[bench] POSTURES=[stub-posture] IMAGE=[stub-image] OUT=[$LEGS/$1]") ;;
    *)
      echo "DRIVER_SMOKE: FAIL -- $1 env line [$line]"
      exit 1
      ;;
  esac
}
check offleg
''',
    '''check() {  # check <leg> <faces> <posture>
  local line
  line=$(cat "$LEGS/$1.env.txt")
  case $line in
    "FACES=[$2] POSTURES=[$3] IMAGE=[stub-image] OUT=[$LEGS/$1]") ;;
    *)
      echo "DRIVER_SMOKE: FAIL -- $1 env line [$line]"
      exit 1
      ;;
  esac
}
check barleg battery "$POSTURE_A"
check dhqleg battery,bench "$POSTURE_B"
''')

# the driver-log leg lines: both legs, the posture/faces fields.
rep('''for name in offleg; do
  grep -q "OFFLEG leg $name rc=0 " "$T/driver.log" || {
    echo "DRIVER_SMOKE: FAIL -- $name not run rc=0"
    exit 1
  }
done
''',
    '''grep -q "XP18 leg barleg posture=$POSTURE_A faces=battery rc=0 " "$T/driver.log" || {
  echo "DRIVER_SMOKE: FAIL -- barleg not run rc=0"
  exit 1
}
grep -q "XP18 leg dhqleg posture=$POSTURE_B faces=battery,bench rc=0 " "$T/driver.log" || {
  echo "DRIVER_SMOKE: FAIL -- dhqleg not run rc=0"
  exit 1
}
''')

# the final OK echo.
rep('''echo "DRIVER_SMOKE_OK: the off-leg driver's leg() delivers the knobs standalone" \\
     "(bench, the posture, the image, the out dir, no 127)"
''',
    '''echo "XP18_DRIVER_SMOKE_OK: the two-leg driver's leg() delivers the knobs standalone" \\
     "(each leg's faces and posture, the image, the out dir, no 127)"
''')

# Post-asserts.
assert b.count("xp15") == 0 and b.count("OFFLEG") == 0
assert b.count('leg barleg "$POSTURE_A" battery') == 1
assert b.count('leg dhqleg "$POSTURE_B" battery,bench') == 1
assert b.count('check barleg battery "$POSTURE_A"') == 1
assert b.count('check dhqleg battery,bench "$POSTURE_B"') == 1
assert b.count("XP18 leg barleg posture=$POSTURE_A faces=battery rc=0") == 1
assert b.count("XP18 leg dhqleg posture=$POSTURE_B faces=battery,bench rc=0") == 1
assert b.count("VLLM_TEST_XPU_FACES=$faces") == 1
assert b.count("VLLM_TEST_XPU_POSTURES=$posture") == 1
assert b.count("stub_runner.sh") >= 3  # the heredoc open + the chmod + the RUNNER var
assert "\r" not in b

with io.open(DST, "w", encoding="utf-8", newline="") as fh:
    fh.write(b)
print("XP18_DRIVERSMOKE_DERIVE_OK bytes=%d lines=%d" % (len(b), b.count("\n") + 1))
