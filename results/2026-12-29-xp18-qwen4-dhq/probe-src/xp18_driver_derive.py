# The XP-18 driver derive (2026-12-29): count-asserted needle edits over
# the banked fixed XP-15 driver (results/2026-12-29-xp15-qwen4-offleg/
# probe-src/xp15_offleg_driver.sh, md5 7dfec82b, the argfix form the bank
# carries) -- never a retype. The two-leg amendment from the XP-15 bank's
# own bytes (the plan .scratch/xp18_plan.md): leg A the stock posture
# FACES=battery banks the same-image greedy content bar (the XP-15 off
# leg declared the bench face alone, so its bank carries no battery
# responses; the rc1-era battery banks are cross-image confounded); leg
# B the dhq posture FACES=battery,bench measures -- leg() parametrized
# (name posture faces), the analyze argv the corrected legroot form
# (/work/<leg> per leg, the law-13 xp10/xp15 class), the analyzer file
# xp18_dhq_analyze.py, the report xp18_report.md. The verdict guard stays
# NO-DATA|INSTRUMENT-FAIL only: NO-OP, REFUSED and GREEDY-DIVERGED are
# delivered law-13 verdicts, never instrument failures.
import io

SRC = r"C:\Projects\vllm-xpu\results\2026-12-29-xp15-qwen4-offleg\probe-src\xp15_offleg_driver.sh"
DST = r"C:\Projects\vllm-xpu\.scratch\xp18_dhq_driver.sh"

with io.open(SRC, encoding="utf-8", newline="") as fh:
    b = fh.read()
assert "\r" not in b

HEADER_OLD = b[: b.index("\nset -u")]
HEADER_NEW = """# The XP-18 driver (the draft-head-quantization measurement rung; the
# launch plan .scratch/xp18_plan.md amended 2026-12-29, D-35 before any
# rig time). The one-variable question against the banked XP-15 off leg:
# upstream's draft_lm_head_quantization fp8 knob appended inside the
# qwen4 target row's speculative config (the runner's own posture
# table, byte-proven one-variable: the stock row and the dhq row
# differ by exactly that field). TWO legs on the stock image, each its
# own fresh boot through the runner's own preflight+quiesce (a
# measurement leg, never an engine reuse): leg A the stock posture
# with the battery face alone banks the same-image greedy content bar
# (the XP-15 off leg declared the bench face alone, so its bank
# carries no battery responses; the rc1-era battery banks are
# cross-image confounded); leg B the dhq posture with battery,bench
# measures -- greedy content compared stem-by-stem against leg A
# (SHA256CONTENT, the runner's own answer-content hash instrument:
# id/created/fingerprint never enter it) and the four rate cells
# against the XP-15 bank's own measured cells (the same-image floor,
# one leg prior). The post-leg analyzer (pure stdlib, in-image python,
# no device) reads BOTH legs' own outputs and prints the pre-declared
# verdict:
#   XP18_GREEN_AT_PAR  every cell within +/-1% of its XP-15 cell, the
#                      greedy content identical, the mechanism census
#                      line present (a quantized copy of the lm_head
#                      built at the drafter's load): the rung retires
#                      with this measurement, no patch owed
#   XP18_GREEN_DRIFT   a cell beyond +/-1% but within +/-5%: a banked
#                      finding on P10's watch list
#   XP18_GREEN_GAP     a cell beyond +/-5%: root-cause FIRST from
#                      bytes (law 13); the rung re-opens only on a
#                      PROVEN cause
#   XP18_NO-OP         the census line absent while the cells hold:
#                      the knob never took effect at the load path --
#                      a law-13 record (the rates measured the stock
#                      posture), never a blind re-run
#   XP18_REFUSED       the boot refused on the knob's own guards (the
#                      head_dtype form or the share form): a law-13
#                      record, the guard line byte-named
#   XP18_GREEDY-DIVERGED  any greedy stem's content hash differs
#                      between the legs: the rung retires RED (the
#                      P7-absolute gate) -- with the mechanism absent
#                      it is the cross-boot stability finding, with it
#                      present it is the knob's own output change
#   The boot-b seconds are context, never a gate; the NO-DATA and
#   INSTRUMENT-FAIL classes are law-13 records, never a blind re-run.
# No engine byte changes in this leg regardless of outcome (law 13).
"""


def rep(old, new, count=1):
    global b
    n = b.count(old)
    assert n == count, "needle census %d != %d: %r" % (n, count, old[:70])
    b = b.replace(old, new)


rep(HEADER_OLD, HEADER_NEW)

# The driver's own paths and the start line.
rep("SRC=/root/xp15probe\n"
    "DRIVERLOG=$LEGS/xp15offleg.driver.log\n",
    "SRC=/root/xp18probe\n"
    "DRIVERLOG=$LEGS/xp18dhq.driver.log\n")
rep('echo "OFFLEG start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG (the stock GA-era image; the qwen4 target posture, the bench face alone)" >>"$DRIVERLOG"\n',
    'echo "XP18 start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG (the stock GA-era image; the qwen4 target + dhq postures, the two-leg form)" >>"$DRIVERLOG"\n')
rep("POSTURE=qwen4-35b-a3b-fp8_tp2_target\n",
    "POSTURE_A=qwen4-35b-a3b-fp8_tp2_target\n"
    "POSTURE_B=qwen4-35b-a3b-fp8_tp2_target_dhq\n")

# The analyzer mount, argv (the corrected legroot form, one per leg) and
# report paths.
rep('''  # The post-leg analyzer over the leg's own measured cells: the
  # stock image's python (pure stdlib; no device flags, no vllm
  # import -- the analyzer reads the means and the boot seconds
  # alone). One leg, one analyze after it. Retryable the same way:
''',
    '''  # The post-leg analyzer over BOTH legs' own outputs: the
  # stock image's python (pure stdlib; no device flags, no vllm
  # import -- the analyzer reads the means, the content hashes,
  # the serve-log census lines and the boot seconds). One analyze
  # after both legs. Retryable the same way:
''')
rep('''  docker run --rm --entrypoint python3 \\
    -v "$SRC/xp15_offleg_analyze.py:/opt/xp15_offleg_analyze.py:ro" \\
    -v "$LEGS:/work:ro" "$IMG" \\
    /opt/xp15_offleg_analyze.py /work/offleg "$POSTURE" \\
    >"$LEGS/xp15_report.md" 2>"$LEGS/xp15_analyze.log"
''',
    '''  docker run --rm --entrypoint python3 \\
    -v "$SRC/xp18_dhq_analyze.py:/opt/xp18_dhq_analyze.py:ro" \\
    -v "$LEGS:/work:ro" "$IMG" \\
    /opt/xp18_dhq_analyze.py /work/barleg "$POSTURE_A" /work/dhqleg "$POSTURE_B" \\
    >"$LEGS/xp18_report.md" 2>"$LEGS/xp18_analyze.log"
''')
rep('''  if [ ! -s "$LEGS/xp15_report.md" ]; then
    echo "OFFLEG analyze XP15_NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"
''',
    '''  if [ ! -s "$LEGS/xp18_report.md" ]; then
    echo "XP18 analyze XP18_NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"
''')
rep('''  grep -E '^XP15_' "$LEGS/xp15_report.md" \\
    | sed "s/^/OFFLEG /" >>"$DRIVERLOG"
''',
    '''  grep -E '^XP18_' "$LEGS/xp18_report.md" \\
    | sed "s/^/XP18 /" >>"$DRIVERLOG"
''')

# leg(): parametrized posture + faces; the env trap prose verbatim.
rep('''leg() {
  local name=$1 rc
  # The measurement leg (D-35): one fresh boot, the banked target
  # posture, the bench face alone -- the runner's own face law (a
  # question about rates takes boot b), the runner's own quiesce
  # gate covering the fresh-boot posture. The engine serves the
''',
    '''leg() {
  local name=$1 posture=$2 faces=$3 rc
  # The measurement leg (D-35): one fresh boot per invocation -- the
  # runner is self-contained (preflight, quiesce, boot, faces, close),
  # so the two legs take two fresh boots. Leg A the stock posture with
  # the battery face alone banks the same-image greedy content bar
  # (the battery face rides boot a); leg B the dhq posture with
  # battery,bench measures (the runner's own face law: rates take
  # boot b), the runner's own quiesce gate covering the fresh-boot
  # posture. The engine serves the
''')
rep('''  VLLM_TEST_XPU_POSTURES=$POSTURE \\
  VLLM_TEST_XPU_FACES=bench \\
''',
    '''  VLLM_TEST_XPU_POSTURES=$posture \\
  VLLM_TEST_XPU_FACES=$faces \\
''')
rep('  echo "OFFLEG leg $name rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"\n',
    '  echo "XP18 leg $name posture=$posture faces=$faces rc=$rc end=$(date -u +%H:%M:%SZ)" >>"$DRIVERLOG"\n')
rep('    echo "OFFLEG $name NO-COMPARE (runner rc=3 refusal; the bytes bank either way)" >>"$DRIVERLOG"\n',
    '    echo "XP18 $name NO-COMPARE (runner rc=3 refusal; the bytes bank either way)" >>"$DRIVERLOG"\n')

# The main flow: two legs, then the analyze.
rep('''fails=0
leg offleg || fails=$((fails + 1))
# the verdict: the analyzer runs whenever the leg's bytes exist -- the
# leg's success is a NAMED VERDICT (PARITY/DRIFT/GAP), never
# necessarily green; the INSTRUMENT-FAIL / NO-DATA classes are law-13
# records, never a blind re-run
analyze || fails=$((fails + 1))
''',
    '''fails=0
leg barleg "$POSTURE_A" battery || fails=$((fails + 1))
leg dhqleg "$POSTURE_B" battery,bench || fails=$((fails + 1))
# the verdict: the analyzer runs whenever BOTH legs' bytes exist -- the
# legs' success is a NAMED VERDICT (AT_PAR/DRIFT/GAP/NO-OP/REFUSED/
# GREEDY-DIVERGED), never necessarily green; the INSTRUMENT-FAIL /
# NO-DATA classes are law-13 records, never a blind re-run
analyze || fails=$((fails + 1))
''')
rep('''if [ -s "$LEGS/xp15_report.md" ] && grep -q 'NO-DATA\\|INSTRUMENT-FAIL' "$LEGS/xp15_report.md"; then
  echo "OFFLEG INSTRUMENT_OR_NO_DATA (law 13 before any re-run)" >>"$DRIVERLOG"
''',
    '''if [ -s "$LEGS/xp18_report.md" ] && grep -q 'NO-DATA\\|INSTRUMENT-FAIL' "$LEGS/xp18_report.md"; then
  echo "XP18 INSTRUMENT_OR_NO_DATA (law 13 before any re-run)" >>"$DRIVERLOG"
''')
rep('''echo "OFFLEG summary legs=1 report_failures=$fails" >>"$DRIVERLOG"
echo "OFFLEG end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
''',
    '''echo "XP18 summary legs=2 report_failures=$fails" >>"$DRIVERLOG"
echo "XP18 end $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$DRIVERLOG"
''')

# Post-asserts.
assert b.count("OFFLEG") == 0
assert b.count("xp15") == 0 and b.count("XP15_") == 0
assert b.count("POSTURE_A") == 3  # the var + the leg A call + the analyze argv
assert b.count("POSTURE_B") == 3  # the var + the leg B call + the analyze argv
assert b.count('/work/barleg "$POSTURE_A" /work/dhqleg "$POSTURE_B"') == 1
assert b.count('leg barleg "$POSTURE_A" battery') == 1
assert b.count('leg dhqleg "$POSTURE_B" battery,bench') == 1
assert b.count("VLLM_TEST_XPU_POSTURES=$posture") == 1
assert b.count("VLLM_TEST_XPU_FACES=$faces") == 1
assert b.count("XP18 summary legs=2") == 1
assert b.count("NO-DATA\\|INSTRUMENT-FAIL") == 1
assert b.count("XP18 start") == 1
assert b.count("xp18_dhq_analyze.py") == 3  # the mount source + the mount target + the argv
assert b.count("XP18_") >= 8  # the header's verdict names + the log lines
assert b.count("--entrypoint python3") == 2  # the docker argv + the comment's own law-13 prose
assert "\r" not in b

with io.open(DST, "w", encoding="utf-8", newline="") as fh:
    fh.write(b)
print("XP18_DRIVER_DERIVE_OK bytes=%d lines=%d" % (len(b), b.count("\n") + 1))
