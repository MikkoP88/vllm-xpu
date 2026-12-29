# The XP-15 driver argv fix (2026-12-29, law 13 root-caused from both
# ends' bytes BEFORE this edit): the analyze() call passed /work (the
# LEGS root, the docker -v "$LEGS:/work:ro" mount) as the analyzer's
# legroot while the leg tree lives at $LEGS/offleg (the driver's own
# leg() line: VLLM_TEST_XPU_OUT=$LEGS/$name with name=offleg) -- the
# analyzer composed /work/<posture>/b/bench/means.txt, a path that
# never existed. Proven from the rig bytes read-only: means.txt
# PRESENT at offleg/<posture>/b/bench (270 bytes, all four cells,
# mtime 00:37); $LEGS/<posture> ABSENT ("No such file or directory");
# xp15_analyze.log EMPTY (the analyzer behaved exactly as authored).
# The class: the missing-leg-dir component in the analyzer's legroot
# argv -- the xp10 '/work/seat1' precedent exactly. The minimal delta:
# the argv legroot names the leg dir.
import io

SRC = r"C:\Projects\vllm-xpu\.scratch\xp15_offleg_driver.sh"

with io.open(SRC, encoding="utf-8", newline="") as fh:
    b = fh.read()
assert "\r" not in b

OLD = '    /opt/xp15_offleg_analyze.py /work "$POSTURE" \\\n'
NEW = '    /opt/xp15_offleg_analyze.py /work/offleg "$POSTURE" \\\n'
assert b.count(OLD) == 1, "needle census %d != 1" % b.count(OLD)
assert b.count("/work/offleg") == 0
b = b.replace(OLD, NEW)

# Post-asserts: the one delta, nowhere else, and the argv now names the
# same leg dir the driver's own leg() writes (the two sites must agree).
assert b.count(NEW) == 1
assert b.count("/work/offleg") == 1
assert b.count("VLLM_TEST_XPU_OUT=$LEGS/$name") == 1
assert "\r" not in b

with io.open(SRC, "w", encoding="utf-8", newline="") as fh:
    fh.write(b)
print("XP15_DRIVER_ARGFIX_OK bytes=%d lines=%d delta=%d"
      % (len(b), b.count("\n") + 1, len(NEW) - len(OLD)))
