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

# Upstream's own Intel CI deselects test_engine_core_tp in its engine job
# (.buildkite/intel_jobs/engine_intel.yaml at v0.36.0rc1, line 71): the test
# asserts cache_config.num_cpu_blocks is set per worker, but upstream #36521
# removed the only setter and left the assertion, so it fails wherever it is
# collected with two or more GPUs. The v1 suite (run-intel-ci-test.sh) still
# collects it, so the deselect is adopted here. Every pytest in every suite
# sees it; a deselect that matches nothing in a suite's paths deselects
# nothing there.
export PYTEST_ADDOPTS="${PYTEST_ADDOPTS:+$PYTEST_ADDOPTS }--deselect=tests/v1/engine/test_engine_core.py::test_engine_core_tp"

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
    -e "PYTEST_ADDOPTS=$PYTEST_ADDOPTS" \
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
