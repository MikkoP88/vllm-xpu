#!/bin/bash
# Run upstream's XPU hardware test suites inside the fork's image, the way
# upstream's own Intel CI does. The suites are defined by upstream in
# .buildkite/scripts/hardware_ci/run-intel-ci-test.sh:
#   example  v1  server  w8a8-fp8-linear  quantization
#   compressed-tensors-fp8  graph
# and the container gets the same devices and flags as upstream's runner
# (.buildkite/scripts/hardware_ci/run-intel-test.sh): /dev/dri passed
# through, host networking and IPC, the by-path tree, the Hugging Face cache.
# As in upstream's CI, no PYTHONPATH is set inside the container: the suites
# import the installed wheel.
#
# Usage: tools/vllm-xpu/run_ci_tests.sh IMAGE SUITE [SUITE...]
#
#   IMAGE  the image to test (tools/vllm-xpu/build.sh output)
#   SUITE  one or more of the suite names above
#
# WORKTREE=1 mounts this checkout at /vllm-workspace and sets
# PYTHONPATH=/vllm-workspace, so the suites run against the working tree,
# uncommitted patches included. HF_TOKEN is passed through when set (some
# suites download gated models); HF_CACHE overrides the host cache directory.
set -euo pipefail
REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

IMAGE="${1:?usage: run_ci_tests.sh IMAGE SUITE [SUITE...]}"
shift
[ $# -gt 0 ] || {
  echo "run_ci_tests.sh: name at least one suite (example v1 server w8a8-fp8-linear quantization compressed-tensors-fp8 graph)" >&2
  exit 2
}

MOUNT=()
ENV=()
if [ "${WORKTREE:-0}" = 1 ]; then
  MOUNT=(-v "$REPO_ROOT:/vllm-workspace")
  ENV=(-e PYTHONPATH=/vllm-workspace)
  echo "run_ci_tests.sh: testing the working tree at $REPO_ROOT"
fi

NAME="vllm-xpu-ci-$$"
trap 'docker rm -f "$NAME" >/dev/null 2>&1 || true' EXIT

rc=0
for SUITE in "$@"; do
  echo "== $IMAGE: suite $SUITE =="
  docker run --rm --name "$NAME" \
    --device /dev/dri:/dev/dri \
    --net=host \
    --ipc=host \
    --privileged \
    -v /dev/dri/by-path:/dev/dri/by-path \
    -v "${HF_CACHE:-$HOME/.cache/huggingface}:/root/.cache/huggingface" \
    "${MOUNT[@]}" \
    --entrypoint='' \
    -e HF_TOKEN \
    -e ZE_AFFINITY_MASK \
    "${ENV[@]}" \
    "$IMAGE" \
    bash .buildkite/scripts/hardware_ci/run-intel-ci-test.sh "$SUITE" || rc=1
done
if [ "$rc" -ne 0 ]; then
  echo "run_ci_tests.sh: at least one suite FAILED" >&2
else
  echo "run_ci_tests.sh: all suites passed"
fi
exit "$rc"
