#!/bin/bash
# Build the fork's XPU image with upstream's own recipe, docker/Dockerfile.xpu:
# the same source build as the official vllm/vllm-openai-xpu image and the
# image upstream's XPU CI tests (it already carries the source tree, the
# pinned test requirements and lmcache). The build line is the one
# .buildkite/image_build/image_build_xpu.sh falls back to when no published
# base image exists.
#
# Usage: tools/vllm-xpu/build.sh [--tag IMAGE] [docker build args...]
#
# The default tag names the exact bytes: vllm-xpu:<upstream-tag>-<sha8>, where
# <upstream-tag> is the nearest upstream release tag reachable from HEAD (the
# base of the patch series; a fork release tag rel/xpu-... is never the base)
# and <sha8> the HEAD commit. A tree with uncommitted changes to tracked files
# is refused unless FORCE=1: an image must be rebuildable from a commit.
#
# The wheel's build parallelism is upstream's own: setup.py reads the MAX_JOBS
# environment variable (unset: one job per CPU), inside the build container.
# The two --build-arg lines below are upstream's build line verbatim
# (.buildkite/image_build/image_build_xpu.sh passes the same two); the XPU
# Dockerfile declares neither name, so both go unconsumed and set nothing.
set -euo pipefail
REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$REPO_ROOT"

IMAGE=""
BUILD_ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --tag)
      IMAGE="${2:?--tag needs a value}"
      shift 2
      ;;
    *)
      BUILD_ARGS+=("$1")
      shift
      ;;
  esac
done

BASE_TAG=$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null) || {
  echo "build.sh: no upstream release tag reachable from HEAD; fetch them first" >&2
  exit 1
}
SHA8=$(git rev-parse --short=8 HEAD)
COMMIT=$(git rev-parse HEAD)
DIRTY=""
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  if [ "${FORCE:-0}" != 1 ]; then
    echo "build.sh: tracked files have uncommitted changes; commit them, or set FORCE=1" >&2
    exit 1
  fi
  DIRTY="-dirty"
fi
IMAGE="${IMAGE:-vllm-xpu:${BASE_TAG}-${SHA8}${DIRTY}}"

echo "build.sh: $IMAGE (base $BASE_TAG, commit $COMMIT)"
# Upstream's build line, verbatim (image_build_xpu.sh, the no-base-image
# fallback): the Dockerfile declares neither arg, so neither changes the image.
docker build \
  --file docker/Dockerfile.xpu \
  --build-arg max_jobs=16 \
  --build-arg "buildkite_commit=${COMMIT}" \
  "${BUILD_ARGS[@]}" \
  --tag "$IMAGE" \
  --progress plain .

echo "build.sh: toolchain in $IMAGE"
docker run --rm --entrypoint bash "$IMAGE" -c \
  "uv pip list 2>/dev/null | grep -iE '^(torch|triton|vllm|vllm-xpu-kernels|lmcache|nixl) '" || true
echo "build.sh: done -> $IMAGE"
