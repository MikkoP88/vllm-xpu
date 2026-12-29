# The XP-15 off-leg driver derive (2026-12-28): count-asserted needle
# edits over the banked xp10 ladder's bytes (probe-src, the fork's own
# committed bank) -- never a retype. The load-bearing mechanism bytes
# carry verbatim: the standalone literal env-assignment form (the parse
# law, proven live rc=127), the rc=3 refusal semantics, the docker
# --entrypoint python3 analyzer form. The leg content changes: one leg,
# the bench face, the qwen4 target posture, the XP15 verdict classes.
import io

SRC = (r"C:\Projects\vllm-xpu\results\2026-12-28-xp10-seat-census"
       r"\probe-src\xp10_seat_ladder.sh")
DST = (r"C:\Projects\vllm-xpu\.scratch\xp15_offleg_driver.sh")

with io.open(SRC, encoding="utf-8", newline="") as fh:
    b = fh.read()
assert "\r" not in b
assert b.count("\n") >= 130

NEW_HEADER = """#!/bin/bash
# The XP-15 off-leg driver (the fused hyper-connection candidate's
# measurement leg; the launch plan .scratch/xp15_offleg_plan.md, D-35
# before any rig time). The P7 step (1) off leg on the stock image: the
# qwen4 target posture's rate cells measured against the fork's own
# rc1-era bars (the predecessor banked no canonical bar -- its P7.8
# wall-clock battery never ran; the plan's bars-locating record), a
# measurement leg, never a fix (law 13). One fresh boot, the bench face
# alone (the runner's own face law: a question about rates takes boot
# b), the committed runner e46caabb unchanged. The post-leg analyzer
# (pure stdlib, in-image python, no device) reads the leg's own
# means.txt + boot seconds and prints the pre-declared verdict:
#   XP15_PARITY_OK   every rate cell within +/-1% of its rc1 bar: the
#                    tag's fused hyper-connection operations measured
#                    at par; XP-15 retires in the ledger with this
#                    measurement, no patch owed
#   XP15_DRIFT       a cell beyond +/-1% but within +/-5%: a banked
#                    finding; the candidate still retires at par
#   XP15_GAP         a cell beyond +/-5%: root-cause FIRST from bytes
#                    (law 13) -- the rebase, the boot class, or the
#                    hc-ops path; only a PROVEN hc-ops cause opens the
#                    on-leg rung
#   The boot-b seconds are context, never a gate; the NO-DATA and
#   INSTRUMENT-FAIL classes are law-13 records, never a blind re-run.
# No engine byte changes in this leg regardless of outcome (law 13).
"""


def rep(old, new, count=1):
    global b
    n = b.count(old)
    assert n == count, "needle census %d != %d: %r" % (n, count, old[:60])
    b = b.replace(old, new)


# 1. The header: everything from byte 0 through the line before
#    'set -u' is replaced by the new header (the mechanism bytes below
#    'set -u' carry by needle edits).
i = b.index("\nset -u\n")
b = NEW_HEADER + b[i + 1:]
assert b.count("set -u\n") == 1
assert b.startswith("#!/bin/bash\n# The XP-15 off-leg driver")

# 2. The rig-side paths and the driver log.
rep("SRC=/root/xp10probe", "SRC=/root/xp15probe")
rep("DRIVERLOG=$LEGS/xp10seat-ladder.driver.log",
    "DRIVERLOG=$LEGS/xp15offleg.driver.log")
rep('echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG '
    '(the stock image, no layer, no hook; the f32 head rides the '
    'posture args)" >>"$DRIVERLOG"',
    'echo "OFFLEG start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG '
    '(the stock GA-era image; the qwen4 target posture, the bench face '
    'alone)" >>"$DRIVERLOG"')
rep("POSTURE=qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32",
    "POSTURE=qwen4-35b-a3b-fp8_tp2_target")

# 3. The no-layer comment block.
rep("# No image layer: the stock image serves the leg (the knob is a\n"
    "# stock CLI flag the posture row carries; the hook's absence removes\n"
    "# one variable the probe/flash legs carried), and the analyzer rides\n"
    "# the leg's own responses, mounted read-only beside the driver.",
    "# No image layer: the stock image serves the leg (the posture is the\n"
    "# runner's own table row, the knobs the environment alone), and the\n"
    "# analyzer rides the leg's own measured cells, mounted read-only.")

# 4. The analyze() comment.
rep("analyze() {\n"
    "  # The post-leg analyzer over BOTH legs' own responses: the stock\n"
    "  # image's python (pure stdlib; no device flags, no vllm import -- the\n"
    "  # analyzer reads JSON alone). The cross-boot pair spans the two legs,\n"
    "  # so the analyze runs ONCE after both, never per leg. Retryable the\n"
    "  # same way: pure reads, a crash re-runs this, never a second boot.",
    "analyze() {\n"
    "  # The post-leg analyzer over the leg's own measured cells: the\n"
    "  # stock image's python (pure stdlib; no device flags, no vllm\n"
    "  # import -- the analyzer reads the means and the boot seconds\n"
    "  # alone). One leg, one analyze after it. Retryable the same way:\n"
    "  # pure reads, a crash re-runs this, never a second boot.")

# 5. The docker analyze call.
rep('  docker run --rm --entrypoint python3 \\\n'
    '    -v "$SRC/xp10_seat_analyze.py:/opt/xp10_seat_analyze.py:ro" \\\n'
    '    -v "$LEGS:/work:ro" "$IMG" \\\n'
    '    /opt/xp10_seat_analyze.py /work seat5 seat1 \\\n'
    '    >"$LEGS/seat_report.md" 2>"$LEGS/seat_analyze.log"',
    '  docker run --rm --entrypoint python3 \\\n'
    '    -v "$SRC/xp15_offleg_analyze.py:/opt/xp15_offleg_analyze.py:ro" \\\n'
    '    -v "$LEGS:/work:ro" "$IMG" \\\n'
    '    /opt/xp15_offleg_analyze.py /work "$POSTURE" \\\n'
    '    >"$LEGS/xp15_report.md" 2>"$LEGS/xp15_analyze.log"')
rep('  if [ ! -s "$LEGS/seat_report.md" ]; then\n'
    '    echo "SEAT analyze XP10_SEAT_VERDICT: NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"',
    '  if [ ! -s "$LEGS/xp15_report.md" ]; then\n'
    '    echo "OFFLEG analyze XP15_NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"')
rep("  grep -E '^XP10_SEAT_' \"$LEGS/seat_report.md\" \\\n"
    '    | sed "s/^/SEAT /" >>"$DRIVERLOG"',
    "  grep -E '^XP15_' \"$LEGS/xp15_report.md\" \\\n"
    '    | sed "s/^/OFFLEG /" >>"$DRIVERLOG"')

# 6. The leg() function: no arms knob, the bench face, the parse-law
#    comment preserved over the literal assignment form.
rep("leg() {\n"
    "  local name=$1 arms=$2 rc\n"
    "  # The measurement leg (D-35): one fresh boot per call, the same banked\n"
    "  # measurement posture both times -- boot 1 sends the five arms under\n"
    "  # their own salts, boot 2 the a1 arm alone (the cross-boot cold\n"
    "  # pair); the runner's own quiesce gate covers the fresh-boot posture.\n"
    "  # The engine serves every arm exactly as it serves the battery (no\n"
    "  # hook, no extra env, the caps stay untouched rig-side).\n"
    "  # The arms knob passes through the ENVIRONMENT, never a command\n"
    "  # prefix: a word whose leading token comes from an expansion is never\n"
    "  # re-classified as an assignment after that expansion -- it becomes\n"
    "  # the COMMAND word and the intended command becomes its argument\n"
    "  # (proven live on the rig, launch 1: \"line 87:\n"
    "  # VLLM_TEST_XPU_SEAT_ARMS=a1: command not found\", rc=127, the boot-2\n"
    "  # leg never started -- the same parse-time family as the prefix-array\n"
    "  # trap), so the knob is assigned standalone + exported before the\n"
    "  # call, and unset for the default five-arm leg.\n"
    "  if [ -n \"$arms\" ]; then\n"
    "    export VLLM_TEST_XPU_SEAT_ARMS=$arms\n"
    "  else\n"
    "    unset VLLM_TEST_XPU_SEAT_ARMS\n"
    "  fi\n"
    "  VLLM_TEST_XPU_IMAGE=$IMG \\\n"
    "  VLLM_TEST_XPU_OUT=$LEGS/$name \\\n"
    "  VLLM_TEST_XPU_POSTURES=$POSTURE \\\n"
    "  VLLM_TEST_XPU_FACES=seat \\\n"
    "  bash \"$RUNNER\" >\"$LEGS/$name.log\" 2>&1",
    "leg() {\n"
    "  local name=$1 rc\n"
    "  # The measurement leg (D-35): one fresh boot, the banked target\n"
    "  # posture, the bench face alone -- the runner's own face law (a\n"
    "  # question about rates takes boot b), the runner's own quiesce\n"
    "  # gate covering the fresh-boot posture. The engine serves the\n"
    "  # rate lanes exactly as the P0.3 legs' boot b served them (no\n"
    "  # hook, no extra env, the caps stay untouched rig-side).\n"
    "  # The knobs pass through the ENVIRONMENT as standalone literal\n"
    "  # assignments before the call, never a command prefix whose word\n"
    "  # comes from an expansion: such a word is never re-classified as\n"
    "  # an assignment after that expansion -- it becomes the COMMAND\n"
    "  # word and the intended command becomes its argument (proven live\n"
    "  # on the rig 2026-12-28, launch 1: rc=127, the boot-2 leg never\n"
    "  # started -- the same parse-time family as the prefix-array\n"
    "  # trap).\n"
    "  VLLM_TEST_XPU_IMAGE=$IMG \\\n"
    "  VLLM_TEST_XPU_OUT=$LEGS/$name \\\n"
    "  VLLM_TEST_XPU_POSTURES=$POSTURE \\\n"
    "  VLLM_TEST_XPU_FACES=bench \\\n"
    "  bash \"$RUNNER\" >\"$LEGS/$name.log\" 2>&1")

# 7. The leg close line + the rc semantics' wording.
rep('  echo "LADDER leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" '
    '>>"$DRIVERLOG"',
    '  echo "OFFLEG leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" '
    '>>"$DRIVERLOG"')
rep("  # The runner's face gates are DATA, never an operational refusal: a\n"
    "  # red seat arm (the request class) reds the runner's exit but the\n"
    "  # leg's own responses still bank -- the analyzer runs whenever they\n"
    "  # exist. Only the refusal class (rc=3, the preflight refuse) leaves\n"
    "  # nothing to analyze; a boot death is the wedge-watch's class, never\n"
    "  # this gate's. Root-caused live 2026-12-26: the old rc!=0 gate would\n"
    "  # have skipped the compare over good bytes.",
    "  # The runner's face gates are DATA, never an operational refusal: a\n"
    "  # red bench run (the request class) reds the runner's exit but the\n"
    "  # leg's own cells still bank -- the analyzer runs whenever they\n"
    "  # exist. Only the refusal class (rc=3, the preflight refuse) leaves\n"
    "  # nothing to analyze; a boot death is the wedge-watch's class, never\n"
    "  # this gate's. Root-caused live 2026-12-26: the old rc!=0 gate would\n"
    "  # have skipped the compare over good bytes.")
rep('    echo "SEAT $name NO-COMPARE (runner rc=3 refusal; the bytes '
    'bank either way)" >>"$DRIVERLOG"',
    '    echo "OFFLEG $name NO-COMPARE (runner rc=3 refusal; the bytes '
    'bank either way)" >>"$DRIVERLOG"')

# 8. The tail: one leg, the XP15 report path, the named verdicts.
rep("fails=0\n"
    "leg seat5 \"\" || fails=$((fails + 1))\n"
    "leg seat1 a1 || fails=$((fails + 1))",
    "fails=0\n"
    "leg offleg || fails=$((fails + 1))")
rep("# the verdict: the analyzer runs whenever the legs' bytes exist -- the\n"
    "# leg's success is a NAMED VERDICT (V1/V2/V3), never necessarily green;\n"
    "# the INSTRUMENT-FAIL / NO-DATA classes are law-13 records, never a\n"
    "# blind re-run",
    "# the verdict: the analyzer runs whenever the leg's bytes exist -- the\n"
    "# leg's success is a NAMED VERDICT (PARITY/DRIFT/GAP), never\n"
    "# necessarily green; the INSTRUMENT-FAIL / NO-DATA classes are law-13\n"
    "# records, never a blind re-run")
rep('if [ -s "$LEGS/seat_report.md" ] && grep -q '
    "'NO-DATA\\|INSTRUMENT-FAIL' \"$LEGS/seat_report.md\"; then",
    'if [ -s "$LEGS/xp15_report.md" ] && grep -q '
    "'NO-DATA\\|INSTRUMENT-FAIL' \"$LEGS/xp15_report.md\"; then")
rep('  echo "SEAT INSTRUMENT_OR_NO_DATA (law 13 before any re-run)" '
    '>>"$DRIVERLOG"',
    '  echo "OFFLEG INSTRUMENT_OR_NO_DATA (law 13 before any re-run)" '
    '>>"$DRIVERLOG"')
rep('echo "LADDER summary legs=2 report_failures=$fails" >>"$DRIVERLOG"',
    'echo "OFFLEG summary legs=1 report_failures=$fails" >>"$DRIVERLOG"')
rep('echo "LADDER end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"',
    'echo "OFFLEG end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"')

# Post-asserts on the emitted form.
assert b.count("xp10") == 0, "xp10 residue census %d" % b.count("xp10")
assert b.count("seat5") == 0 and b.count("seat1") == 0
assert b.count("SEAT") == 0 and b.count("LADDER") == 0
assert b.count("VLLM_TEST_XPU_FACES=bench") == 1
assert b.count("VLLM_TEST_XPU_SEAT_ARMS") == 0
assert b.count("qwen4-35b-a3b-fp8_tp2_target") == 1
assert b.count("xp15_offleg_analyze.py") == 3  # mount x2 + invocation
assert b.count('bash "$RUNNER"') == 1
assert b.count("set -u") == 1

with io.open(DST, "w", encoding="utf-8", newline="") as fh:
    fh.write(b)
print("XP15_DRIVER_DERIVE_OK bytes=%d lines=%d"
      % (len(b), b.count("\n")))
