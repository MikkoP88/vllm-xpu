# Build

The fork's image is upstream's XPU image built from the patched tree.
Nothing in the build is fork-specific: the Dockerfile, the base images, the
requirement pins, and the install steps are upstream's bytes at the base tag,
and the image differs from `vllm/vllm-openai-xpu` only by the patch series
applied to the source.

## What is built

`docker/Dockerfile.xpu` at the tag is a source build in six stages:

- `rust-build-cache`: Ubuntu 22.04, the Rust toolchain, and the Rust
  frontend compiled once with a placeholder version so the layer is cached.
- `rust-build`: relinks the Rust frontend with the version derived from the
  commit.
- `vllm-base`: Ubuntu 24.04, Python 3.14, a `uv` virtual environment, and the
  Intel `omix` runtime (version pinned by `INTEL_OMIX_VERSION`).
- `vllm-build`: `requirements/xpu.txt` and the wheel build
  (`VLLM_TARGET_DEVICE=xpu`).
- `ucx-nixl-build`: UCX and the NIXL wheels for KV transfer.
- `vllm-openai`: the final image. It installs the requirement sets
  (`requirements/xpu.txt`, `requirements/test/xpu.txt`,
  `requirements/test/kv_connectors_xpu.txt`), copies the tree, installs the
  wheel, and sets `ENTRYPOINT ["vllm", "serve"]` with
  `VLLM_WORKER_MULTIPROC_METHOD=spawn`.

Upstream's CI builds the same image with `docker buildx bake` over
`docker/docker-bake-xpu.hcl` and a published base image, and falls back to
the plain `docker build` line when no base is published; the fork's build
script runs that fallback line unchanged.

One image is both the runtime image and the test image: upstream's XPU CI
runs its hardware suites inside it, and so does the fork.

## Toolchain pins per tag

Read from `requirements/xpu.txt` and the LMCache requirement files at each
tag. The table is extended at every rebase.

| Tag | Date | torch | triton | vllm_xpu_kernels | lmcache |
| --- | ---- | ----- | ------ | ---------------- | ------- |
| v0.30.0 | 2026-09-21 | 2.13.0 | 3.7.2+xpu | 0.1.14.1 | >= 0.3.9 |
| v0.33.0 | 2026-10-31 | 2.14.0 | 3.8.0+xpu | 0.1.15.4 | >= 0.5.6 |
| v0.35.0 | 2026-12-07 | 2.15.0 | 3.9.0+xpu | 0.1.18 | == 0.5.7.post1 |
| v0.36.0rc1 | 2026-12-18 | 2.15.0 | 3.9.0+xpu | 0.1.18 | == 0.5.8 |

The base tag of the fork is the plan's frozen tag
([plan/README.md](plan/README.md)); the pins above are the ones a build of
the fork reproduces at that tag.

Upstream's prose is not a pin source. At `v0.36.0rc1` the README of the
XPU specialized-decode package names "PyTorch `2.14.0+xpu`"
(`vllm/models/qwen3_5/xpu/specialized_decode/README.md:48`) while
`requirements/xpu.txt:17` pins `torch==2.15.0` (with `triton==3.9.0+xpu`
at `:4` and `vllm_xpu_kernels==0.1.18` at `:24`), and the image builds from
the requirement files. A table row is read from the requirement files at
the tag, never from a document's sentence.

## Building

On a Linux host with Docker and a clean checkout:

```bash
tools/vllm-xpu/build.sh
```

The script runs upstream's build line unchanged and tags the result
`vllm-xpu:<upstream-tag>-<sha8>`, where the tag is the latest upstream
release tag in the history of `HEAD`
(`git describe --tags --abbrev=0 --match 'v[0-9]*'`, the base of the patch
series; a fork release tag `rel/xpu-...` is never the base) and the suffix
is the commit. It refuses to build a tree with uncommitted changes to
tracked files unless `FORCE=1`, because the tag would then not name the
bytes. The wheel's build parallelism is upstream's own: `setup.py` reads the
`MAX_JOBS` environment variable, and with it unset uses one job per CPU
(`setup.py`, `compute_num_jobs`). The script passes the two build arguments
upstream's CI passes (`max_jobs=16`, `buildkite_commit`), exactly as
`.buildkite/image_build/image_build_xpu.sh` does; `docker/Dockerfile.xpu`
declares neither name, so both go unconsumed and change nothing in the
image. After the build it prints the toolchain the image carries (`torch`,
`triton`, `vllm`, `vllm_xpu_kernels`, `lmcache`, `nixl`), which goes into
the bank of the first leg that runs on the image.

Build time and disk use are measured at the build spike (P0.2 in
[plan/phases.md](plan/phases.md)) and recorded in its bank; until then they
are unknown, and the predecessor's experience with long builds is the reason
the spike comes before any phase depends on a rebuilt image.

## Running upstream's suites in the image

```bash
tools/vllm-xpu/run_ci_tests.sh vllm-xpu:<tag>-<sha8> example v1 quantization
```

The script runs the suites upstream's XPU CI runs
(`.buildkite/scripts/hardware_ci/run-intel-ci-test.sh`) inside the image with
the same container flags upstream's runner uses (the render devices, the
by-path device directory, host networking and IPC, the Hugging Face cache),
and, like upstream's runner, sets no `PYTHONPATH` inside the container: the
suite imports the installed wheel. With `WORKTREE=1` the checkout is mounted
at `/vllm-workspace` and `PYTHONPATH=/vllm-workspace` is set, so the suite
imports vLLM from the tree instead.

## Reproducing a build

The same tag, the same tree, and the same base images give the same wheel
set. The base images are pinned by the Dockerfile's arguments
(`PYTHON_VERSION`, `INTEL_OMIX_VERSION`, `NIXL_VERSION`, and the dated
`REFRESH` argument of the base stage), so a rebuild is reproducible until
upstream moves one of them. A certification records the image digest and the
toolchain listing in its bank.

## The kernels package

`vllm_xpu_kernels` is a separate upstream repository. The image uses the
tag's pin unchanged; the fork's deltas to it, if the census at P8 proves any
are needed, are a separate patch series under the same repository flow
([plan/phases.md](plan/phases.md), P8).
