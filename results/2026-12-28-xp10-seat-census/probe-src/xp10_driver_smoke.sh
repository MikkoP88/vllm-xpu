#!/bin/bash
# The XP-10 DRIVER smoke: the ladder's own leg() mechanism proven
# host-side against a stub runner -- the validation class launch 1
# exposed (the arms-knob word from an expansion became the COMMAND
# word: "line 87: VLLM_TEST_XPU_SEAT_ARMS=a1: command not found",
# rc=127, the boot-2 leg never started; the twin had validated the
# RUNNER's handling of the knob, nothing had validated the DRIVER's
# own passing mechanism). The real leg() bytes are extracted from the
# ladder's own file (never retyped; extracted to a file then sourced,
# never eval'd -- the harness-splice law) and run against a stub
# runner that records its environment; the smoke asserts the knob
# reaches the runner for seat1, stays unset for the default leg, and
# the unset branch holds after an armed call (no leak into the next
# default leg).
set -euo pipefail
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

HERE=$(cd "$(dirname "$0")" && pwd)
LADDER=$HERE/xp10_seat_ladder.sh

# the real leg() bytes: from 'leg() {' up to (exclusive) 'fails=0'
awk '/^leg\(\) \{/{f=1} /^fails=0/{f=0} f' "$LADDER" >"$T/legfn.sh"
grep -q '^leg() {' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- no leg() extracted"; exit 1; }
grep -q 'bash "$RUNNER"' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- the runner call missing from the extraction"; exit 1; }
grep -q 'export VLLM_TEST_XPU_SEAT_ARMS=$arms' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- the fixed knob form missing"; exit 1; }

cat >"$T/stub_runner.sh" <<'EOF'
#!/bin/bash
printf 'ARMS=[%s] FACES=[%s] POSTURE=[%s] IMAGE=[%s]\n' \
  "${VLLM_TEST_XPU_SEAT_ARMS-}" "${VLLM_TEST_XPU_FACES-}" \
  "${VLLM_TEST_XPU_POSTURES-}" "${VLLM_TEST_XPU_IMAGE-}" \
  >"$VLLM_TEST_XPU_OUT.env.txt"
EOF
chmod +x "$T/stub_runner.sh"

IMG=stub-image
LEGS=$T/legs
RUNNER=$T/stub_runner.sh
POSTURE=stub-posture
DRIVERLOG=$T/driver.log
mkdir -p "$LEGS"

# the extracted function: the ladder's own bytes
# shellcheck disable=SC1090
source "$T/legfn.sh"

leg seat5 ""
leg seat1 a1
leg seat5b ""

check() {  # check <leg> <want-arms>
  local line
  line=$(cat "$LEGS/$1.env.txt")
  case $line in
    "ARMS=[$2] FACES=[seat] POSTURE=[stub-posture] IMAGE=[stub-image]") ;;
    *)
      echo "DRIVER_SMOKE: FAIL -- $1 env line [$line] (wanted ARMS=[$2])"
      exit 1
      ;;
  esac
}
check seat5 ""
check seat1 a1
check seat5b ""

if grep -q -E 'command not found|rc=127' "$T/driver.log" "$LEGS"/*.env.txt; then
  echo "DRIVER_SMOKE: FAIL -- the command-word class present"
  exit 1
fi
for name in seat5 seat1 seat5b; do
  grep -q "LADDER leg $name rc=0 " "$T/driver.log" || {
    echo "DRIVER_SMOKE: FAIL -- $name not run rc=0"
    exit 1
  }
done

echo "DRIVER_SMOKE_OK: the ladder's leg() delivers the knob standalone" \
     "(seat5 empty, seat1 a1, seat5b empty after the armed call, no 127)"
