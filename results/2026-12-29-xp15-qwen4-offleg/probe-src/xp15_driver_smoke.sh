#!/bin/bash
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

# the real leg() bytes: from 'leg() {' up to (exclusive) 'fails=0'
awk '/^leg\(\) \{/{f=1} /^fails=0/{f=0} f' "$DRIVER" >"$T/legfn.sh"
grep -q '^leg() {' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- no leg() extracted"; exit 1; }
grep -q 'bash "$RUNNER"' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- the runner call missing from the extraction"; exit 1; }
grep -q 'VLLM_TEST_XPU_FACES=bench' "$T/legfn.sh" || { echo "DRIVER_SMOKE: FAIL -- the bench face missing from leg()"; exit 1; }
grep -q 'VLLM_TEST_XPU_SEAT_ARMS' "$T/legfn.sh" && { echo "DRIVER_SMOKE: FAIL -- the seat knob leaked into leg()"; exit 1; }

cat >"$T/stub_runner.sh" <<'EOF'
#!/bin/bash
printf 'FACES=[%s] POSTURES=[%s] IMAGE=[%s] OUT=[%s]\n' \
  "${VLLM_TEST_XPU_FACES-}" "${VLLM_TEST_XPU_POSTURES-}" \
  "${VLLM_TEST_XPU_IMAGE-}" "${VLLM_TEST_XPU_OUT-}" \
  >"${VLLM_TEST_XPU_OUT}.env.txt"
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

leg offleg

check() {  # check <leg>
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

if grep -q -E 'command not found|rc=127' "$T/driver.log" "$LEGS"/*.env.txt; then
  echo "DRIVER_SMOKE: FAIL -- the command-word class present"
  exit 1
fi
for name in offleg; do
  grep -q "OFFLEG leg $name rc=0 " "$T/driver.log" || {
    echo "DRIVER_SMOKE: FAIL -- $name not run rc=0"
    exit 1
  }
done

echo "DRIVER_SMOKE_OK: the off-leg driver's leg() delivers the knobs standalone" \
     "(bench, the posture, the image, the out dir, no 127)"
