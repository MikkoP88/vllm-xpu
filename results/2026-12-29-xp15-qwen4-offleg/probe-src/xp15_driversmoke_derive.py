# The XP-15 driver-smoke derive (2026-12-28): count-asserted needle
# edits over the banked xp10 driver smoke's bytes -- never a retype.
# The load-bearing mechanism carries verbatim: the leg() extraction
# (extracted to a file then sourced, never eval'd), the stub-runner
# heredoc, the 127-class grep. The xp10 arms assertions drop (the
# off-leg driver has no arms knob); the bench-face + posture + image
# assertions take their place.
import io

SRC = (r"C:\Projects\vllm-xpu\results\2026-12-28-xp10-seat-census"
       r"\probe-src\xp10_driver_smoke.sh")
DST = (r"C:\Projects\vllm-xpu\.scratch\xp15_driver_smoke.sh")

with io.open(SRC, encoding="utf-8", newline="") as fh:
    b = fh.read()
assert "\r" not in b
assert b.count("\n") >= 60


def rep(old, new, count=1):
    global b
    n = b.count(old)
    assert n == count, "needle census %d != %d: %r" % (n, count, old[:60])
    b = b.replace(old, new)


NEW_HEADER = """#!/bin/bash
# The XP-15 DRIVER smoke: the off-leg driver's own leg() mechanism
# proven host-side against a stub runner -- the validation class the
# xp10 launch 1 exposed live on the rig (a knob word from an expansion
# becomes the COMMAND word, rc=127; the twin had validated the
# RUNNER's handling, never the DRIVER's own passing mechanism). The
# real leg() bytes are extracted from the driver's own file (never
# retyped; extracted to a file then sourced, never eval'd -- the
# harness-splice law) and run against a stub runner that records its
# environment; the smoke asserts the knobs reach the runner exactly
# (the GA stock image, the qwen4 target posture, the bench face, the
# out dir) and the driver log carries the leg line with no 127 class.
set -euo pipefail
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

HERE=$(cd "$(dirname "$0")" && pwd)
DRIVER=$HERE/xp15_offleg_driver.sh
"""

# 1. The header splice: everything through the DRIVER= line is replaced;
#    the extraction mechanism, the stub heredoc, and the env-var setup
#    carry from the original bytes below the splice, by needle edits.
tail_start = b.index("# the real leg() bytes:")
b = NEW_HEADER + "\n" + b[tail_start:]

# 2. The extraction block: the path + the asserts.
rep("awk '/^leg\\(\\) \\{/{f=1} /^fails=0/{f=0} f' \"$LADDER\" >\"$T/legfn.sh\"",
    "awk '/^leg\\(\\) \\{/{f=1} /^fails=0/{f=0} f' \"$DRIVER\" >\"$T/legfn.sh\"")
rep('grep -q \'export VLLM_TEST_XPU_SEAT_ARMS=$arms\' "$T/legfn.sh" || '
    '{ echo "DRIVER_SMOKE: FAIL -- the fixed knob form missing"; exit 1; }',
    'grep -q \'VLLM_TEST_XPU_FACES=bench\' "$T/legfn.sh" || '
    '{ echo "DRIVER_SMOKE: FAIL -- the bench face missing from leg()"; '
    'exit 1; }\n'
    'grep -q \'VLLM_TEST_XPU_SEAT_ARMS\' "$T/legfn.sh" && '
    '{ echo "DRIVER_SMOKE: FAIL -- the seat knob leaked into leg()"; '
    'exit 1; }')

# 3. The stub runner heredoc.
rep("printf 'ARMS=[%s] FACES=[%s] POSTURE=[%s] IMAGE=[%s]\\n' \\\n"
    "  \"${VLLM_TEST_XPU_SEAT_ARMS-}\" \"${VLLM_TEST_XPU_FACES-}\" \\\n"
    "  \"${VLLM_TEST_XPU_POSTURES-}\" \"${VLLM_TEST_XPU_IMAGE-}\" \\\n"
    "  >\"$VLLM_TEST_XPU_OUT.env.txt\"",
    "printf 'FACES=[%s] POSTURES=[%s] IMAGE=[%s] OUT=[%s]\\n' \\\n"
    "  \"${VLLM_TEST_XPU_FACES-}\" \"${VLLM_TEST_XPU_POSTURES-}\" \\\n"
    "  \"${VLLM_TEST_XPU_IMAGE-}\" \"${VLLM_TEST_XPU_OUT-}\" \\\n"
    "  >\"${VLLM_TEST_XPU_OUT}.env.txt\"")

# 4. The leg calls: one leg, no arms.
rep("leg seat5 \"\"\nleg seat1 a1\nleg seat5b \"\"", "leg offleg")

# 5. The check() form: the off-leg env line.
rep("check() {  # check <leg> <want-arms>", "check() {  # check <leg>")
rep('    "ARMS=[$2] FACES=[seat] POSTURE=[stub-posture] IMAGE=[stub-image]") ;;',
    '    "FACES=[bench] POSTURES=[stub-posture] IMAGE=[stub-image] '
    'OUT=[$LEGS/$1]") ;;')
rep('      echo "DRIVER_SMOKE: FAIL -- $1 env line [$line] '
    '(wanted ARMS=[$2])"',
    '      echo "DRIVER_SMOKE: FAIL -- $1 env line [$line]"')
rep('check seat5 ""\n'
    "check seat1 a1\n"
    'check seat5b ""',
    "check offleg")

# 6. The final greps + the OK line.
rep('for name in seat5 seat1 seat5b; do', 'for name in offleg; do')
rep('  grep -q "LADDER leg $name rc=0 " "$T/driver.log" || {',
    '  grep -q "OFFLEG leg $name rc=0 " "$T/driver.log" || {')
rep('echo "DRIVER_SMOKE_OK: the ladder\'s leg() delivers the knob '
    'standalone" \\\n'
    '     "(seat5 empty, seat1 a1, seat5b empty after the armed call, '
    'no 127)"',
    'echo "DRIVER_SMOKE_OK: the off-leg driver\'s leg() delivers the '
    'knobs standalone" \\\n'
    '     "(bench, the posture, the image, the out dir, no 127)"')

# Post-asserts.
assert b.count("seat5") == 0 and b.count("seat1") == 0
assert b.count("LADDER") == 0
assert b.count("ARMS=") == 0
# The header's prose citation of the xp10 launch-1 incident is the
# law's provenance (a legitimate mention, the r436 twin derive's
# targeted-rep class); only the identifier residue reds.
assert b.count("xp10_") == 0 and b.count("XP-10") == 0
# The bench-face form appears once in the smoke's own bytes (the
# extraction assert); the leg() body itself is read from the DRIVER
# file at run time, never carried here.
assert b.count("VLLM_TEST_XPU_FACES=bench") == 1
assert b.count("check offleg") == 1
assert b.count("leg offleg") == 1

with io.open(DST, "w", encoding="utf-8", newline="") as fh:
    fh.write(b)
print("XP15_DRIVERSMOKE_DERIVE_OK bytes=%d lines=%d"
      % (len(b), b.count("\n")))
