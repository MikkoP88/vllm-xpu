# The plan

The fork's master plan: what it sets out to do, on what evidence, with which
decisions, and in what order. The phases are in [phases.md](phases.md), the
record of the plan's own revalidation in [revalidation.md](revalidation.md),
and the current position in [status.md](../status.md).

## Goal

Serve three models on two Intel Arc Pro B70 cards (TP2) better than stock
upstream does, as a clean patch series on top of an upstream release tag
of [vllm-project/vllm](https://github.com/vllm-project/vllm), where every
patch names the upstream gap it closes, uses upstream's names and
mechanisms, ships with upstream-style tests, is validated on the hardware,
and is deleted the moment upstream closes the gap.

Target models:

- `Qwen/Qwen3.8-27B-FP8`: dense, hybrid attention with gated DeltaNet
  layers, multi-token prediction.
- `Qwen/Qwen4-35B-A3B`: sparse-attention MoE with an n-gram prompt table.
- `google/gemma-4-31B`: the base (pretrained) checkpoint; dense with
  head-512 full and head-256 sliding attention, a vision tower, audio. Its
  instruction-tuned twin `google/gemma-4-31B-it` is the model upstream's
  recipe, XPU page, and tests name, on the same architecture (D10).

What "better" means is fixed by the bars in
[validation.md](../validation.md): the stock baseline at the frozen tag and
the predecessor's measured numbers, with byte-identical greedy output as the
correctness bar.

## The laws the plan serves

The owner's directives are in [directives.md](../directives.md); the laws
derived from them in [rules.md](../rules.md). Four shape every phase:

- Quantization parity (L14): FP8, MXFP8, MXFP4, and the mixed K8/V4 MX
  scheme on both online quantization and the KV cache; NVFP4 closed by the
  owner's directive (D-09), on the facts at the tag (D11).
- LMCache support on every model (L15), default off, validated in every
  posture.
- Non-text serving on every model (L16).
- A certificate only when every model's lanes are green, enumerated by name
  (L17).

## Evidence base

### The predecessor project

A read-only donor. It ran the models on the stock `vllm-0.30.0+xpu` wheel
with out-of-tree patches and proved, on the same host, a decode advantage of
1.68x without speculation and 4.14x with three draft tokens over upstream
v0.35.0, with byte-identical greedy output ([registry/reference-numbers.md](../registry/reference-numbers.md)).
Its binding machinery (import hooks, class patches, source-text transforms)
was forced on it by a git parent with no vLLM source in it; every one of
those mechanisms retires in an in-tree fork. Its units, with verdicts, are
in [registry/inventory.md](../registry/inventory.md).

### Upstream at the base tag

Read from the release tags on 2026-12-19. The release cadence is about two
weeks; Intel's own XPU work is in tree and accelerating. At `v0.36.0rc1`
the tree carries, among others:

- The XPU platform, worker, and model runner
  (`vllm/platforms/xpu.py`, `vllm/v1/worker/xpu_worker.py`,
  `vllm/v1/worker/xpu_model_runner.py`).
- The `XPU_ATTN` attention backend for head sizes up to 256
  (`vllm/v1/attention/backends/xpu_attn.py`).
- XPU linear kernels for FP8 (W8A8, W8A16, block-wise), MXFP8, MXFP4, and
  weight-only intN (`vllm/model_executor/kernels/linear/*/xpu.py`).
- The online quantization framework: the `--quantization` shorthands
  `fp8_per_tensor`, `fp8_per_block`, `fp8_per_channel`, `mxfp8`, and
  `mxfp4`, and the full schema under `--quantization-config`
  (`vllm/config/quantization.py`,
  `vllm/model_executor/layers/quantization/online/`,
  `docs/features/quantization/online.md`). The bare `fp8` name no longer
  quantizes online: on an unquantized checkpoint it raises and the message
  names `fp8_per_tensor`.
- The KV cache dtype registry with a handler protocol
  (`register_kv_cache_dtype` in `vllm/config/cache.py`; also at `v0.35.0`),
  with no production caller at the tag or on `main` and upstream's own tests
  in `tests/config/test_kv_cache_dtype.py`.
- The warmup framework (`vllm/model_executor/warmup/`).
- The XPU model packages for Qwen3.5 and Qwen4
  (`vllm/models/qwen3_5/xpu/`, `vllm/models/qwen4_exp/xpu/`).
- The LMCache integration and the in-tree offloading connector with hybrid
  memory allocator support and boundary store triggers
  (`lmcache_integration/`, `offloading_connector.py`, `offloading/`,
  `ssm_conv_transfer_utils.py`).
- The XPU image build, the XPU hardware CI suites, and the toolchain pins
  ([build.md](../build.md)).
- The XPU supported-models page: `Qwen/Qwen4-35B-A3B-FP8` tested on four
  Arc Pro B60 (`--tensor-parallel-size 4`) and two Arc Pro B70
  (`--tensor-parallel-size 2`) with a BF16, FP8, or NVFP4 KV cache;
  `google/gemma-4-31B-it` in BF16 and online FP8; "Qwen3.5 models on XPU
  use eager execution" (`docs/models/hardware_supported_models/xpu.md:76-88`).
- The model recipes: `Google/gemma-4-31B-it` verified on `arc_pro_b60` and
  `arc_pro_b70` with no base arguments
  (`recipes/models/Google/gemma-4-31B-it.yaml:20-30`); `Qwen/Qwen3.8-27B`
  verified on `arc_pro_b70` (`recipes/models/Qwen/Qwen3.8-27B.yaml:31-32`),
  where the XPU override adds `--enforce-eager`
  (`recipes/models/Qwen/Qwen3.8-27B.yaml:295-298`); the census of why is in
  the ledger ([alignment-ledger.md](../registry/alignment-ledger.md#the-stock-posture-at-the-tag)).
- The breakable XPU graph: `use_breakable_cudagraph`
  (`vllm/config/compilation.py:767`), `VLLM_USE_BREAKABLE_CUDAGRAPH`
  (`vllm/envs.py:201`), on by default on XPU for the Qwen3.5 family and the
  Qwen4 architectures (`vllm/config/vllm.py:96`, `:192-194`), auto-enabled
  with the compile mode set to none (`vllm/config/vllm.py:977-1001`).
- NVFP4 on XPU as software format conversions only: the Qwen4 attention's
  NVFP4 KV cache (`vllm/models/qwen4_exp/xpu/qsa.py:183-188`, `:235-246`;
  `vllm/models/qwen4_exp/xpu/ops/qsa_nvfp4.py`) and the n-gram tables
  (`vllm/models/qwen4_exp/xpu/host_staged_embedding.py:51-52`, `:101-108`),
  tested on one Arc Pro B70
  (`.buildkite/intel_jobs/models_language_intel.yaml:5-28`,
  `tests/models/qwen4_exp/test_model_xpu.py:15-21`); no NVFP4 linear kernel
  for XPU (`vllm/model_executor/kernels/linear/__init__.py:642-663`,
  `:1344`); the online shorthands `nvfp4_per_token` and `nvfp4_weight_only`
  for Blackwell and the platform's W4A16 kernel
  (`vllm/config/quantization.py:312-321`).

### Upstream conventions

Commit subjects with bracketed type and scope tags, a DCO sign-off on every
commit, an agent-instruction architecture (`AGENTS.md` guides with
`CLAUDE.md` stubs, checked by a hook), and a pre-commit hook set the fork's
own files pass ([workflow.md](../workflow.md)).

## Decisions

Each decision names its evidence; a later phase may revisit one only with a
measurement.

| # | Decision | Evidence |
| - | -------- | --------- |
| D1 | An in-tree git fork of vllm-project/vllm | The predecessor's hooks existed only because its parent had no vLLM source; a diff against the exact bytes is always in line, mechanically rebasable, and contribution-ready |
| D2 | Base tag: the v0.36.0 line | The first release with the XPU Qwen4 port and the W8A16 FP8 kernels: at `v0.35.0` none of `XPU_ATTN`, `vllm/models/qwen4_exp/xpu/`, `XPUW8A16Fp8LinearKernel`, or `XPUFp8W8A16BlockLinearKernel` is in the tree, and it pins `lmcache == 0.5.7.post1` against `0.5.8` at the tag (`requirements/kv_connectors.txt`). The tag-freeze gate (P0.0) moves `main` to the GA tag before the first validation image |
| D3 | Build: upstream's source build, unchanged | `docker/Dockerfile.xpu` builds the wheel from the tree, so in-tree changes are effective without any hook machinery |
| D4 | One commit per patch, combined where pieces exist only together | The launch table and its warmup gate are one feature; two FA2 routes are one. Related pieces are combined, never split |
| D5 | Names in line with upstream | [naming.md](../naming.md): upstream names verbatim, config fields before environment variables, `VLLM_XPU_` only when nothing else fits |
| D6 | Adopt upstream first, re-apply only proven extras | Qwen4, W8A16, MTP: upstream has an implementation at the tag; the fork diffs and keeps only what is proven needed |
| D7 | Diagnostics are tools, not product | Traces and probes live under `tools/vllm-xpu/` and never enter a certified series |
| D8 | Two repositories, two series | The kernels package gets the same flow if the census at P8 proves a kit is needed; the oneCCL rebuild stays retired unless measured |
| D9 | The predecessor's evidence and laws carry over | Root cause before fix, the all-models certificate precondition, the hot chain, banking, hygiene ([rules.md](../rules.md)) |
| D10 | The gemma target is the base checkpoint `google/gemma-4-31B` | The owner's directive (D-20) reversed the earlier decision to follow upstream's recipe: the predecessor certified the base checkpoint, which carries no chat template; upstream's recipe, XPU page, and tests name the instruction-tuned twin `google/gemma-4-31B-it`, the same `Gemma4ForConditionalGeneration` architecture ([revalidation.md](revalidation.md#the-gemma-checkpoint)). The base model is driven with plain-text completions; P0.3 banks its stock baseline, P9 re-derives the output battery for it; P0.4 measures the instruction-tuned twin on this host as the reference (D-23) |
| D11 | NVFP4 stays closed, on the facts at the tag | Native NVFP4 compute is NVIDIA Blackwell only; upstream's NVFP4 paths on XPU are software format conversions and no NVFP4 linear kernel is registered for XPU ([revalidation.md](revalidation.md#the-nvfp4-verdict)). The closure is the owner's directive (D-09); the fork opens no NVFP4 lane |

## Phase map

| Phase | Purpose | Ledger IDs | Gate |
| ----- | ------- | ---------- | ---- |
| P0 | Foundation: tag freeze, census, build spike, stock baseline; no patch lands | none | every census row resolved; the stock image boots all three models; the baseline banked |
| P1 | Repository, governance, tooling; no runtime change | XP-00, XP-19 | all gates green; first commits pushed |
| P2 | Platform, graph, scheduler core | XP-03, XP-04 | the dense battery at the predecessor's no-speculation bars, or the attribution banked |
| P3 | Attention | XP-01, XP-02 | the gemma battery and the prefill bars |
| P4 | Recurrent layers, multi-token prediction, spec decode | XP-05, XP-06 | the MTP bars and draft memory parity |
| P5 | Quantization lanes | XP-07, XP-09, XP-10, XP-11 | the full quantization matrix green on every model |
| P6 | Prefix caching and LMCache | XP-12, XP-13, XP-14, XC-01 | the LMCache seats green on every model and posture |
| P7 | Qwen4 | XP-15 to XP-18 | the Qwen4 battery |
| P8 | Kernels package and skinny GEMM | XK-01 to XK-05, XP-08 | each needed kit with its oracle tests |
| P9 | Gemma and non-text lanes | none | the gemma and non-text lanes green on every model |
| P10 | Certification | none | `CERT_CUT_ALLOWED` with every lane enumerated |
| Continuous | The rebase rung at every new release tag | all | the battery on the new tag, patches retired or re-cut |

The execution order is P1, P0, P2 to P10, then the continuous rung: P1 first
because the census (P0.1) writes its results into the registries the
governance set defines.

## Reading order

[status.md](../status.md), then the current phase in
[phases.md](phases.md), then the ledger rows it names in
[registry/alignment-ledger.md](../registry/alignment-ledger.md), then
[workflow.md](../workflow.md) and [validation.md](../validation.md) for how
work is done and proven.
