# vLLM on Intel Arc Pro B70 (the vllm-xpu fork)

This section documents the **vllm-xpu fork**: a git fork of
[vllm-project/vllm](https://github.com/vllm-project/vllm) that carries, as a
clean patch series on top of an upstream release tag, the changes needed to
serve the target models on dual Intel Arc Pro B70 (Battlemage, TP2). The fork
tracks upstream release tags, and every patch is written the way an upstream
patch would be: it names the upstream gap it closes, uses upstream's own names
and mechanisms, ships with upstream-style tests, and is deleted as soon as
upstream closes the gap itself.

Target models: `Qwen/Qwen3.8-27B-FP8` (dense, hybrid GDN attention, MTP),
`Qwen/Qwen4-35B-A3B` and `google/gemma-4-31B`. Target hardware: two Intel
Arc Pro B70 cards in one host.

## Quick start from a fresh clone

The fork builds with upstream's own recipe. Nothing in the build is
fork-specific; the image differs from the official `vllm/vllm-openai-xpu`
image only by the patch series applied to the source.

1. Clone the fork and make upstream's release tags reachable. `git describe`
   names the base of the patch series from them.

   ```bash
   git clone <fork-url> vllm-xpu
   cd vllm-xpu
   git remote add upstream https://github.com/vllm-project/vllm.git
   git fetch upstream --tags
   ```

   On Windows, also run `git config core.autocrlf false` before the first
   checkout (or re-checkout afterwards): shell scripts and Dockerfiles with
   CRLF line endings break the build.

1. Build the image. It is the upstream source build
   ([`docker/Dockerfile.xpu`](https://github.com/vllm-project/vllm/blob/main/docker/Dockerfile.xpu));
   the tag names the exact bytes, `vllm-xpu:<upstream-tag>-<sha8>`.

   ```bash
   tools/vllm-xpu/build.sh
   ```

1. Serve. The command below is the XPU posture upstream publishes for the
   model in [the Qwen3.8-27B recipe](https://recipes.vllm.ai/Qwen/Qwen3.8-27B)
   (hardware `arc_pro_b70`): the base BF16 checkpoint, eager execution, and
   the recipe's parsers. Upstream validated it on four cards with
   `--tensor-parallel-size 4`; on this fork's two-card host the same posture
   is `--tensor-parallel-size 2`. The plan's baseline phase
   ([plan/phases.md](plan/phases.md), P0.3) measures this posture on the
   stock image before any patch lands. At this tag the model captures a
   breakable XPU graph by default; the recipe's eager requirement predates
   that default ([the census](registry/alignment-ledger.md#the-stock-posture-at-the-tag)),
   and the build spike (P0.2) runs the posture with and without
   `--enforce-eager`.

   ```bash
   docker run --rm --device /dev/dri \
     -v /dev/dri/by-path:/dev/dri/by-path --shm-size=16g \
     --privileged --ipc=host -p 8000:8000 \
     -v ~/.cache/huggingface:/root/.cache/huggingface \
     -e VLLM_USE_RUST_FRONTEND=1 \
     vllm-xpu:<upstream-tag>-<sha8> \
     Qwen/Qwen3.8-27B \
     --tensor-parallel-size 2 --enforce-eager \
     --enable-auto-tool-choice --tool-call-parser qwen3_coder \
     --reasoning-parser qwen3 --mm-encoder-tp-mode data
   ```

   On a four-card host, upstream's own wrapper serves the same recipe from
   the published configuration: run the image with
   `--entrypoint tools/recipes/serve_with_recipe.sh` and pass
   `--model Qwen/Qwen3.8-27B --hardware arc_pro_b70`
   ([the recipes tool](https://github.com/vllm-project/vllm/blob/main/tools/recipes/README.md)).

   The fork's target posture for this model, the FP8 checkpoint with an FP8
   KV cache, MTP, and graph capture, is the plan's work (P2 to P5,
   [plan/phases.md](plan/phases.md)). It is documented here when a certified
   image serves it.

1. Run upstream's XPU hardware test suites inside the image
   (`example`, `v1`, `server`, `w8a8-fp8-linear`, `quantization`,
   `compressed-tensors-fp8`, `graph`).

   ```bash
   tools/vllm-xpu/run_ci_tests.sh vllm-xpu:<upstream-tag>-<sha8> example v1 quantization
   ```

1. Before pushing anything: the gates. Upstream's hook set needs `pre-commit`
   once per checkout (`uv pip install pre-commit>=4.5.1` and
   `pre-commit install`, as in [upstream's contributing guide](../contributing/README.md#linting));
   the validator needs the `regex` module.

   ```bash
   pre-commit run                       # upstream's hook set
   python tools/vllm-xpu/validate_docs.py
   tools/vllm-xpu/leak_sweep.sh
   tools/vllm-xpu/legacy_sweep.sh
   python tools/vllm-xpu/check_citations.py
   tools/vllm-xpu/patch_series.sh verify "$(git describe --tags --abbrev=0 --match 'v[0-9]*')"
   ```

   Each gate has a whole-runner twin under `tools/vllm-xpu/` (`<gate>_twin.sh`)
   that proves it over scratch fixtures; a twin is run twice, byte-compared,
   when its gate's bytes change ([validation.md](validation.md#the-runner-twin)).

The host needs a Linux kernel with the Intel compute driver for Battlemage
cards and Docker; the image itself installs the Intel GPU compute runtime
(the `intel-omix` apt repository), the XPU torch build
(`torch==2.15.0`, `triton==3.9.0+xpu`), and `vllm_xpu_kernels`. Upstream's
installation notes for XPU are in
[the XPU installation page](../getting_started/installation/gpu.md#pre-built-images)
and [the Docker page](../deployment/docker.md#run-a-vllm-recipes-configuration).

## Where things live

| Path | Content |
| ---- | ------- |
| [`AGENTS.md`](AGENTS.md) | The fork's agent guide: where to read first, the session protocol, the rules in brief |
| [`status.md`](status.md) | The status ledger: the current phase, the last completed step, what is next |
| [`plan/`](plan/README.md) | The master plan: decisions, the patch inventory with verdicts, the phases ([plan/phases.md](plan/phases.md)), the revalidation record ([plan/revalidation.md](plan/revalidation.md)) |
| [`directives.md`](directives.md) | The owner's directives, verbatim, with their effect |
| [`rules.md`](rules.md) | The laws of the fork |
| [`workflow.md`](workflow.md) | How a patch is proposed, validated, landed, and retired; the patch series discipline |
| [`naming.md`](naming.md) | Naming rules and the map from predecessor names to upstream names |
| [`validation.md`](validation.md) | The validation standard: batteries, bars, measurement rules, banking |
| [`build.md`](build.md) | The image, its toolchain pins, and how to reproduce a build |
| [`rig-manual.md`](rig-manual.md) | Operating the hardware host: legs, the hot chain, GPU-fault handling |
| [`trap-laws.md`](trap-laws.md) | Technical laws learned from measured failures |
| [`registry/`](registry/alignment-ledger.md) | The per-patch [alignment ledger](registry/alignment-ledger.md), the [environment-variable registry](registry/env-registry.md), the [donor inventory](registry/inventory.md), and the [reference numbers](registry/reference-numbers.md) |
| `tools/vllm-xpu/` | The fork's tools: build, CI test runner, patch series, doc validation, leak sweep, legacy sweep, citation check, and each one's whole-runner twin (`*_twin.sh`) |
| `results/` | Validation banks: one directory per leg, with a verdict and checksums |
| `patches/` | The generated patch series (at certifications) |

## What "in line with upstream" means here

The governing directive of the fork is to keep every change in line with
vLLM upstream. In practice:

- **Upstream is the first lookup.** Before any change, read the upstream
  bytes at the base tag and on `main`. If upstream has the mechanism, the
  name, or the fix, the fork uses it verbatim.
- **Stock baseline first.** Every phase starts by measuring what upstream
  already does on the target hardware. A patch exists only for a measured,
  documented gap.
- **Minimal, named deltas.** A patch touches the fewest upstream lines that
  close its gap and names the gap in its commit message and in the
  [alignment ledger](registry/alignment-ledger.md).
- **Upstream's own gates.** Patches pass upstream's pre-commit hooks, carry
  bracket-tagged subjects and a `Signed-off-by`, and add tests that an
  Intel CI job under `.buildkite/intel_jobs/` collects.
- **Validated from every angle.** A change is validated against the
  upstream bytes, the dependency upstreams and their materials, and the
  vendor documentation and technical publications, and must be technically
  possible on the hardware ([rules.md](rules.md) L23). The citation gate
  proves that every path, line, variable, and flag the fork's documents
  cite exists.
- **Retirement is part of the plan.** Every rebase onto a new release tag
  re-measures the stock baseline and deletes the patches upstream made
  redundant.

See [rules.md](rules.md) for the laws and
[workflow.md](workflow.md) for the patch workflow.
