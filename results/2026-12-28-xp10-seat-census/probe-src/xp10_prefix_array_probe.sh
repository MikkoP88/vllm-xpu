#!/bin/bash
# The prefix-array proof for the twin's seat-arm reds: does an ARRAY
# assignment in a command prefix reach a FUNCTION's variable scope the
# way a scalar prefix does? (The twin's run() reads EXTRA_ENV at the
# env+=("${EXTRA_ENV[@]}" ...) site; the red arms used the prefix form,
# the green POS_ENGINE_ENV arm the standalone form.)
echo "bash $BASH_VERSION"
EXTRA_ENV=()
probe() {
  echo "in-run n=${#EXTRA_ENV[@]} first=[${EXTRA_ENV[0]-}]"
}
FACES=seat EXTRA_ENV=(VLLM_TEST_XPU_SEAT_ARMS=a1) probe
echo "after-prefix n=${#EXTRA_ENV[@]}"
SCALAR=
probe2() { echo "scalar-in-run=[$SCALAR]"; }
SCALARTMP=x probe2
echo "scalar-after=[$SCALARTMP]"
EXTRA_ENV=(VLLM_TEST_XPU_SEAT_ARMS=a1)
probe
echo "after-standalone n=${#EXTRA_ENV[@]}"
