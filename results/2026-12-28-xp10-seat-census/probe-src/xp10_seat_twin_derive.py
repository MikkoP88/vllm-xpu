# XP-10 seat face: the count-asserted twin splice (the derivation source,
# never a retype). Extends tools/vllm-xpu/run_battery_twin.sh with the
# seat arms over the seat face the runner splice added: the catalogue
# entries, the stub engine's seat_fail route (the a2 probe alone, the
# repro_fail form), and the arms block -- POS_SEAT_GREEN (the exact
# bytes, the seat lines inserted after each boot by the repro arm's own
# awk law, the completion postures' skip record), POS_SEAT_FILES (the
# arms' files, their salts, the margin instrument on the probe arms
# alone), NEG_SEAT_REQUEST, DEFECT_SEAT_GATE (the sed-mutated copy, the
# DEFECT_REPRO_GATE form), POS_SEAT_ARMS_SELECT (the boot-2 cross-boot
# form), and the two preflight refusals. Run from the repository root
# (idempotence guard: refuses a second pass):
#   python .scratch/xp10_seat_twin_derive.py
P = "tools/vllm-xpu/run_battery_twin.sh"
s = open(P, encoding="utf-8", newline="").read()
assert "POS_SEAT_GREEN" not in s, "the seat arms already present"
assert "\r" not in s


def rep(old, new, n=1):
    global s
    c = s.count(old)
    assert c == n, "anchor count %d != %d for %r" % (c, n, old[:70])
    s = s.replace(old, new)


# -- 1. the catalogue entries, after DEFECT_REPRO_GATE ---------------------
A1 = (
    "#   DEFECT_REPRO_GATE  a runner that passes the ladder's gate on a refused\n"
    "#                      request stays green (seen)\n"
    "#   NEG_KERNEL_RINGS   a leg that is not clean keeps its whole kernel rings\n"
)
R1 = (
    "#   DEFECT_REPRO_GATE  a runner that passes the ladder's gate on a refused\n"
    "#                      request stays green (seen)\n"
    "#   POS_SEAT_GREEN     FACES=seat boots a alone and sends the XP-10\n"
    "#                      arms: the five arms' verdict lines, the\n"
    "#                      completion postures' skip record, no battery\n"
    "#                      asked and no boot b or c left: the exact bytes\n"
    "#   POS_SEAT_FILES    the arms' files: every arm's response and\n"
    "#                      hashes, the a1/a2/a3/churn salts (w1 the a1\n"
    "#                      salt again), the margin instrument on the four\n"
    "#                      probe arms alone, the completion postures no\n"
    "#                      seat directory at all\n"
    "#   NEG_SEAT_REQUEST   a refused seat arm reddens the seat's gate\n"
    "#                      alone, the four other arms green\n"
    "#   DEFECT_SEAT_GATE   a runner that passes the seat's gate on a\n"
    "#                      refused arm stays green (seen)\n"
    "#   POS_SEAT_ARMS_SELECT VLLM_TEST_XPU_SEAT_ARMS=a1 sends the one arm\n"
    "#                      alone: the boot-2 cross-boot form\n"
    "#   NEG_SEAT_UNKNOWN_ARM a seat arm outside the five: refused\n"
    "#   NEG_SEAT_ARM_EMPTY an empty arm between the commas: refused\n"
    "#   NEG_KERNEL_RINGS   a leg that is not clean keeps its whole kernel rings\n"
)
rep(A1, R1)

# -- 2. the stub engine's seat_fail route, after repro_fail ----------------
A2 = (
    "    elif [[ \"$body\" == *'\"cache_salt\":\"vllm-xpu-repro-c\"'* ]] && [[ \"$body\" == *'\"enable_thinking\":true'* ]] && knob repro_fail; then\n"
    "      code=500; body='{\"error\":{\"message\":\"the stub engine refused the ladder request\",\"type\":\"InternalServerError\",\"param\":null,\"code\":500}}'\n"
)
R2 = (
    "    elif [[ \"$body\" == *'\"cache_salt\":\"vllm-xpu-repro-c\"'* ]] && [[ \"$body\" == *'\"enable_thinking\":true'* ]] && knob repro_fail; then\n"
    "      code=500; body='{\"error\":{\"message\":\"the stub engine refused the ladder request\",\"type\":\"InternalServerError\",\"param\":null,\"code\":500}}'\n"
    "    # the XP-10 seat arms' a2 probe: the knob refuses it alone (the four\n"
    "    # other arms stay green -- the seat's gate is what NEG_SEAT_REQUEST\n"
    "    # proves real)\n"
    "    elif [[ \"$body\" == *'\"cache_salt\":\"vllm-xpu-seat-a2\"'* ]] && [[ \"$body\" == *'\"enable_thinking\":true'* ]] && knob seat_fail; then\n"
    "      code=500; body='{\"error\":{\"message\":\"the stub engine refused the seat request\",\"type\":\"InternalServerError\",\"param\":null,\"code\":500}}'\n"
)
rep(A2, R2)

# -- 3. the arms block, before NEG_KERNEL_RINGS -----------------------------
A3 = 'echo "== NEG_KERNEL_RINGS: a leg that is not clean keeps its whole kernel rings"'
R3 = r'''echo "== POS_SEAT_GREEN: FACES=seat boots a, sends the five arms, no battery owed"
# The XP-10 seat census's arms (.scratch/xp09_seat_plan.md): the expected
# stream is faces_expected's boot-a reduce with the seat lines inserted
# after each posture's boot -- the chat postures' five arm lines and their
# gate, the completion postures' skip record (the thinking face is a
# chat-kind face alone; a record, never a gate) -- and the summary
# recounted over the seat's own _OK lines, the repro arm's own law
mk_state reference-model
FACES=seat run seat_green
seat_expected=$(faces_expected 'QUIESCE_.*-a_OK|BOOT_.*-a_OK|STOP_.*-a_OK' seat \
  | sed '$d' \
  | awk -v g1="$GMP" -v g2="$GMT" '
      /^BOOT_.+-a_OK/ {
        name = $1; sub(/^BOOT_/, "", name); sub(/-a_OK$/, "", name)
        print
        if (name == g1 || name == g2) {
          printf "SEAT_ARMS_%s-a skip kind=completion (no thinking face)\n", name
        } else {
          print "SEAT_ARM_a1 n_ok=1 of 1"
          print "SEAT_ARM_a2 n_ok=1 of 1"
          print "SEAT_ARM_churn n_ok=1 of 1"
          print "SEAT_ARM_a3 n_ok=1 of 1"
          print "SEAT_ARM_w1 n_ok=1 of 1"
          printf "SEAT_ARMS_%s-a_OK n_ok=5\n", name
        }
        next
      }
      { print }
    ' \
  | awk '{ lines[++c] = $0; if ($0 ~ /_OK( |$)/) okc++ } END { for (i = 1; i <= c; i++) print lines[i]; printf "RUNNER_SUMMARY ok=%d fail=0\n", okc }')
expect_exact POS_SEAT_GREEN 0 "$seat_expected"
if [ ! -e "$LEG/$Q4T/a/battery" ] && [ ! -e "$LEG/$Q4T/a/repro_c" ] && [ ! -e "$LEG/$Q4T/a/nontext" ] && faces_dirs_absent b c; then
  echo "POS_SEAT_GREEN_DIRS: _OK"
  ok=$((ok + 1))
else
  echo "POS_SEAT_GREEN_DIRS: FAIL -- the seat face asked a battery or left a boot"
  bad=$((bad + 1))
fi

echo "== POS_SEAT_FILES: the arms' files, their salts, the margin instrument on the probe arms alone"
# over the POS_SEAT_GREEN leg, still on disk: every chat posture's five
# arms under their own directories, each arm's request under its own salt
# (a1 and w1 share the a1 salt -- the warm arm rides the cold arm's
# blocks), the churn the last battery prompt's thinking stem (a 512-token
# generation whose bytes are engine state, never evidence, so its request
# carries no logprobs), the margin instrument on the four probe arms
# alone -- and the completion postures no seat directory at all
seat_n() {  # seat_n <label> <want> <count>
  if [ "$3" -ne "$2" ]; then
    echo "POS_SEAT_FILES: FAIL -- $1: $3, expected $2"
    seat_ok=0
  fi
}
seat_ok=1
for name in $Q38P $Q38T $Q4P $Q4T; do
  for arm in a1 a2 churn a3 w1; do
    seat_n "$name seat_$arm responses" 1 "$(find "$LEG/$name/a/seat_$arm" -maxdepth 1 -name '*_response.json' 2>/dev/null | wc -l)"
    seat_n "$name seat_$arm content hashes" 1 "$(wc -l <"$LEG/$name/a/seat_$arm/SHA256CONTENT" 2>/dev/null || echo 0)"
    seat_n "$name seat_$arm response hashes" 1 "$(wc -l <"$LEG/$name/a/seat_$arm/SHA256RESPONSES" 2>/dev/null || echo 0)"
  done
  seat_n "$name a1 arm under the a1 salt" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-a1"' "$LEG/$name/a/seat_a1/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name a2 arm under the a2 salt" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-a2"' "$LEG/$name/a/seat_a2/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name a3 arm under the a3 salt" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-a3"' "$LEG/$name/a/seat_a3/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name churn arm under the churn salt" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-churn"' "$LEG/$name/a/seat_churn/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name w1 arm under the a1 salt again" 1 "$(grep -l -F -- '"cache_salt":"vllm-xpu-seat-a1"' "$LEG/$name/a/seat_w1/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name probe arms' requests carrying logprobs" 4 "$(grep -l -F -- '"logprobs"' "$LEG/$name/a/seat_a1/"*_request.json "$LEG/$name/a/seat_a2/"*_request.json "$LEG/$name/a/seat_a3/"*_request.json "$LEG/$name/a/seat_w1/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name probe arms' requests carrying top_logprobs" 4 "$(grep -l -F -- '"top_logprobs":2' "$LEG/$name/a/seat_a1/"*_request.json "$LEG/$name/a/seat_a2/"*_request.json "$LEG/$name/a/seat_a3/"*_request.json "$LEG/$name/a/seat_w1/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name probe arms' stems the thinking probe's alone" 4 "$(find "$LEG/$name/a" -maxdepth 2 -path '*/seat_*/prompt03_thinking_request.json' 2>/dev/null | wc -l)"
  seat_n "$name churn request carrying logprobs" 0 "$(grep -l -F -- '"logprobs"' "$LEG/$name/a/seat_churn/"*_request.json 2>/dev/null | wc -l)"
  seat_n "$name churn stem the last battery prompt's" 1 "$(find "$LEG/$name/a/seat_churn" -maxdepth 1 -name 'prompt07_thinking_request.json' 2>/dev/null | wc -l)"
done
for name in $GMP $GMT; do
  for arm in a1 a2 churn a3 w1; do
    seat_n "$name completion posture keeps no seat_$arm" 0 "$([ -e "$LEG/$name/a/seat_$arm" ] && echo 1 || echo 0)"
  done
done
if [ "$seat_ok" = 1 ]; then
  echo "POS_SEAT_FILES: _OK"
  ok=$((ok + 1))
else
  bad=$((bad + 1))
fi

echo "== NEG_SEAT_REQUEST: a refused seat arm reddens the seat's gate alone"
mk_state reference-model
POSTURES=$Q38T
FACES=seat
echo "$Q38T-a" >"$ST/seat_fail"
run seat_request
POSTURES= FACES=
expect NEG_SEAT_REQUEST 1 'SEAT_ARM_a1 n_ok=1 of 1' \
  'SEAT_ARM_a2 n_ok=0 of 1 reason=http_500' \
  'SEAT_ARM_churn n_ok=1 of 1' 'SEAT_ARM_a3 n_ok=1 of 1' 'SEAT_ARM_w1 n_ok=1 of 1' \
  "SEAT_ARMS_${Q38T}-a: FAIL n_ok=4 of 5 first=a2.prompt03_thinking.http_500" \
  'RUNNER_SUMMARY ok=14 fail=1' "!SEAT_ARMS_${Q38T}-a_OK"

echo "== DEFECT_SEAT_GATE: a runner that passes the seat's gate on a refused arm is seen"
# The copy drops the refused-count term from the seat's gate (the term must
# be in the repository's runner exactly once, or the proof is about other
# bytes); under the same refused arm the copy stays green, its pass line
# still naming the short count -- the gate is what the repository's runner has
n_seat=$(grep -c -F '[ "$SEAT_N_OK" -eq "$SEAT_N" ]' "$REPO_RUNNER")
# shellcheck disable=SC2016
sed 's/ && \[ "\$SEAT_N_OK" -eq "\$SEAT_N" \]//' "$REPO_RUNNER" >"$WORK/no_seat_gate.sh"
if [ "$n_seat" -eq 1 ] && ! cmp -s "$REPO_RUNNER" "$WORK/no_seat_gate.sh"; then
  mk_state reference-model
  POSTURES=$Q38T
  FACES=seat
  echo "$Q38T-a" >"$ST/seat_fail"
  SCRIPT="$WORK/no_seat_gate.sh"
  run no_seat_gate
  SCRIPT=$REPO_RUNNER
  POSTURES= FACES=
  expect DEFECT_SEAT_GATE 0 'SEAT_ARM_a2 n_ok=0 of 1 reason=http_500' \
    "SEAT_ARMS_${Q38T}-a_OK n_ok=4" 'RUNNER_SUMMARY ok=15 fail=0' "!SEAT_ARMS_${Q38T}-a: FAIL"
else
  echo "DEFECT_SEAT_GATE: FAIL -- the runner's seat gate carries the count term $n_seat times"
  bad=$((bad + 1))
fi

echo "== POS_SEAT_ARMS_SELECT: VLLM_TEST_XPU_SEAT_ARMS=a1 sends the one arm alone"
mk_state reference-model
POSTURES=$Q38T
# the standalone assignment, the POS_ENGINE_ENV law: an array assignment in
# a command prefix binds as a temporary scalar with literal parens (proven
# on bash 5.2.37 + 5.1.16), so the runner never sees the override
EXTRA_ENV=(VLLM_TEST_XPU_SEAT_ARMS=a1)
FACES=seat run seat_arms_select
EXTRA_ENV=() POSTURES= FACES=
expect POS_SEAT_ARMS_SELECT 0 'SEAT_ARM_a1 n_ok=1 of 1' \
  '!SEAT_ARM_a2' '!SEAT_ARM_churn' '!SEAT_ARM_a3' '!SEAT_ARM_w1' \
  "SEAT_ARMS_${Q38T}-a_OK n_ok=1" 'RUNNER_SUMMARY ok=15 fail=0'
if [ -d "$LEG/$Q38T/a/seat_a1" ] && [ ! -e "$LEG/$Q38T/a/seat_a2" ] && [ ! -e "$LEG/$Q38T/a/seat_churn" ] && [ ! -e "$LEG/$Q38T/a/seat_a3" ] && [ ! -e "$LEG/$Q38T/a/seat_w1" ]; then
  echo "POS_SEAT_ARMS_SELECT_DIRS: _OK"
  ok=$((ok + 1))
else
  echo "POS_SEAT_ARMS_SELECT_DIRS: FAIL -- the selected arm left another arm's directory"
  bad=$((bad + 1))
fi

echo "== NEG_SEAT_UNKNOWN_ARM: a seat arm outside the five"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_SEAT_ARMS=a1,typo)
FACES=seat run seat_unknown_arm
EXTRA_ENV=()
expect NEG_SEAT_UNKNOWN_ARM 3 'PREFLIGHT: FAIL unknown_seat_arm_typo' 'RUNNER_SUMMARY ok=4 fail=1' '!PREFLIGHT_OK' '@reference_up' "@!container.$Q38P-a" '!FACES '

echo "== NEG_SEAT_ARM_EMPTY: an empty arm between the commas"
mk_state reference-model
EXTRA_ENV=(VLLM_TEST_XPU_SEAT_ARMS=a1,,a3)
FACES=seat run seat_arm_empty
EXTRA_ENV=()
expect NEG_SEAT_ARM_EMPTY 3 'PREFLIGHT: FAIL unknown_seat_arm_empty' 'RUNNER_SUMMARY ok=4 fail=1' '!PREFLIGHT_OK' '@reference_up' '!FACES '

echo "== NEG_KERNEL_RINGS: a leg that is not clean keeps its whole kernel rings"'''
rep(A3, R3)

# -- post-asserts ----------------------------------------------------------
# catalogue (1 each) + the arms block's own occurrences, measured on the
# derived content (the POS_SEAT_FILES comment names the green leg, the
# stub route's comment names the request arm)
assert s.count("POS_SEAT_GREEN") == 6  # catalogue + header + expect + DIRS x2 + the files comment
assert s.count("POS_SEAT_FILES") == 4  # catalogue + header + the helper's FAIL + _OK
assert s.count("NEG_SEAT_REQUEST") == 4  # catalogue + the stub comment + header + expect
assert s.count("DEFECT_SEAT_GATE") == 4  # catalogue + header + expect + the else's FAIL
assert s.count("POS_SEAT_ARMS_SELECT") == 5  # catalogue + header + expect + DIRS x2
assert s.count("NEG_SEAT_UNKNOWN_ARM") == 3  # catalogue + header + expect
assert s.count("NEG_SEAT_ARM_EMPTY") == 3  # catalogue + header + expect
assert s.count("seat_fail") == 3  # the stub route + the two knob writes
assert s.count("vllm-xpu-seat-a2") == 2  # the stub route + the census grep
assert s.count("SEAT_ARM_a1 n_ok=1 of 1") == 3  # the awk + the NEG expect + the select expect
assert s.count("unknown_seat_arm_") == 2  # the two refusal expects
assert s.count("kind=completion (no thinking face)") == 1  # the awk's skip line
assert s.count("FACES=seat EXTRA_ENV=") == 0  # the prefix-array class never returns
assert s.count("EXTRA_ENV=(VLLM_TEST_XPU_SEAT_ARMS") == 3  # the standalone form, the POS_ENGINE_ENV law
assert s.count("FACES=seat run") == 4  # seat_green + the three env-selecting arms
assert "\r" not in s
open(P, "w", encoding="utf-8", newline="").write(s)
print("SEAT_TWIN_OK len %d POS_SEAT_GREEN=%d" % (len(s), s.count("POS_SEAT_GREEN")))
