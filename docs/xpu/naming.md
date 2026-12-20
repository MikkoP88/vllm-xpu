# Naming

Every name in the fork follows upstream. This page gives the rules, the
upstream names the fork reuses verbatim, the names the fork may introduce,
and the map from the predecessor's names to the fork's. The three
verification passes are recorded in
[plan/revalidation.md](plan/revalidation.md).

All references are to the upstream tree at the base tag (`v0.36.0rc1`, of
the `v0.36.0` line, until the GA tag exists); re-check them on `main` at
every rebase.

## Rules

1. **Upstream's name wins.** If upstream has a name for the thing (an
   environment variable, a config field, an enum member, a class, a file, a
   CLI flag), the fork uses it verbatim and never introduces a synonym.
1. **Prefer a config field over an environment variable.** A user-facing knob
   is an engine argument (a `vllm/config/*.py` field with a default and a
   docstring; upstream's `validate-config` hook enforces both). An
   environment variable exists only for behavior a config field cannot
   express, and follows upstream's declaration convention in `vllm/envs.py`:
   a typed constant in the `if TYPE_CHECKING:` block plus the matching
   lambda in the `environment_variables` dictionary, both between the
   markers the documentation generator reads (`# --8<-- [start:env-vars-definition]`
   at `envs.py:591` and `[end:env-vars-definition]` at `envs.py:2547`; the
   block is included verbatim by `docs/configuration/env_vars.md:11`).
1. **Environment variables are `VLLM_XPU_<THING>`**, spelled in words the way
   the existing ones are (`VLLM_XPU_PP_MICROBATCH`,
   `VLLM_XPU_SUPPORT_FP8_QUERY`, `VLLM_XPU_USE_SAMPLER_KERNEL`,
   `VLLM_XPU_INC_WNA16_BACKEND`): the hardware token, then the subject, then
   the qualifier. A knob that is not XPU-specific never gets the token.
1. **No predecessor token anywhere in product code.** `ARC`, `GAUDI`,
   `vllm_gaudi`, `iexp`, `radiance`, `tccl` never appear in a module, a
   class, an environment variable, a flag, a file name, or a doc of the
   fork outside the three places that record provenance: the `registry/`
   tables, the rename map on this page, and the verbatim directives in
   [directives.md](directives.md). `tools/vllm-xpu/legacy_sweep.sh` proves
   it. Note that `arc` is already an upstream name, the adaptive-replacement
   cache policy `ARCCachePolicy` in `vllm/v1/kv_offload/cpu/policies/arc.py`:
   it never means Intel Arc in this tree.
1. **Code lives where upstream puts it.**

   | Kind | Upstream home |
   | ---- | ------------- |
   | Platform and worker | `vllm/platforms/xpu.py`, `vllm/v1/worker/xpu_worker.py`, `vllm/v1/worker/xpu_model_runner.py` |
   | Attention backends | `vllm/v1/attention/backends/` (`flash_attn.py`, `xpu_attn.py`, `triton_attn.py`), registered in `vllm/v1/attention/backends/registry.py` |
   | Linear kernels | `vllm/model_executor/kernels/linear/<scheme>/xpu.py` |
   | Online quantization | `vllm/model_executor/layers/quantization/online/<scheme>.py` |
   | KV cache dtypes | `vllm/config/cache.py` (`CacheDType`, `register_kv_cache_dtype`) |
   | Config and envs | `vllm/config/*.py`, `vllm/envs.py` |
   | Models | `vllm/models/<family>/xpu/` |
   | KV connectors | `vllm/distributed/kv_transfer/kv_connector/v1/` and `vllm/v1/kv_offload/` |
   | Tests | `tests/**`, next to the code they cover (`tests/platforms/`, `tests/v1/attention/`, `tests/kernels/`, `tests/config/`, `tests/models/<family>/`), extending the test file upstream already has for the mechanism where one exists; an XPU-specific file is named `test_xpu_<subject>.py` or `test_<subject>_xpu.py`, both forms are in the tree |

1. **Classes follow upstream's class grammar.** Platform classes `XPU...Platform`,
   kernels `XPU<WxA><Scheme>...Kernel` (`XPUW8A16Fp8LinearKernel`,
   `XPUMxFp8LinearKernel`), backends `XpuAttentionBackend` in `xpu_attn.py`,
   connectors `...Connector`.
1. **KV cache dtype names follow `CacheDType`**: a scheme name in lowercase
   with underscores, a mixed K/V scheme as `<scheme>_k<kbits>v<vbits>`
   (the pattern of `turboquant_k8v4`).
1. **Commits and branches.** Series commits carry upstream's bracket tags in
   the order upstream's examples write them, a type tag then the `[XPU]`
   scope tag (`[Perf][XPU]`, `[Bugfix][XPU]`,
   `[Feature][XPU][Quantization]`); fork commits carry `[<Type>][XPU-Fork]`.
   Branches `feat/xpu-<NN>-<slug>`,
   releases `rel/xpu-v<tag>-b70-cert<N>`. Image tags
   `vllm-xpu:<upstream-tag>-<sha8>` for a development build and
   `vllm-xpu:<upstream-tag>-b70-cert<N>` for a certificate.
1. **File names follow upstream's convention for the file type.**
   Directories and documentation files are kebab-case (the pattern of
   `tools/vllm-rocm/` and `tools/vllm-tpu/`); Python files are snake_case;
   shell scripts are snake_case as upstream's own `tools/*.sh`
   (`build_rust.sh`, `check_repo.sh`). The fork's directories are
   `docs/xpu/`, `tools/vllm-xpu/`, and banks
   `results/YYYY-MM-DD-<phase>-<slug>/`.
1. **Internal ledger identifiers never reach code.** `XP-NN` (a vLLM patch),
   `XK-NN` (a `vllm-xpu-kernels` patch), and `XC-NN` (a connector-side
   change) are keys of the [alignment ledger](registry/alignment-ledger.md)
   only.
1. **Validation tooling variables are `VLLM_TEST_XPU_<THING>`**, in
   upstream's test-time family (`VLLM_TEST_DEVICE`, `VLLM_TEST_COMMANDS`,
   `VLLM_TEST_MODEL`, all read by upstream's CI scripts). They are read only
   by scripts under `tools/vllm-xpu/` and never by anything under `vllm/`,
   so a test knob can never be mistaken for a product one
   ([registry/env-registry.md](registry/env-registry.md)).

## Upstream names the fork reuses verbatim

| Thing | Names at the tag | Where |
| ----- | ---------------- | ----- |
| Attention backends (`--attention-backend`) | `FLASH_ATTN` (the XPU default), `XPU_ATTN`, `TRITON_ATTN`, `TRITON_FLASH_ATTN`, `XPU_MLA_SPARSE` | `vllm/v1/attention/backends/registry.py` |
| Graph mode | `cudagraph_mode` in `--compilation-config`: `NONE`, `PIECEWISE`, `FULL`, `FULL_DECODE_ONLY`, `FULL_AND_PIECEWISE`; `use_breakable_cudagraph` with the environment variable `VLLM_USE_BREAKABLE_CUDAGRAPH`, on by default on XPU for the Qwen3.5 family and the Qwen4 architectures; graph-off is the engine argument `--enforce-eager` or `cudagraph_mode` `NONE` | `vllm/config/compilation.py:767` (`CUDAGraphMode`, `use_breakable_cudagraph`), `vllm/envs.py:201`, `vllm/config/vllm.py:192-194`, `vllm/config/model.py:309-316` |
| Linear kernels | `--linear-backend` (`auto`, `xpu`, `xpu_woq`, `torch`, ...) | `vllm/config/kernel.py` (`LinearBackend`) |
| KV cache dtype | `--kv-cache-dtype` values of `CacheDType` (the mutable list `KV_CACHE_DTYPES`); a new value registers through `register_kv_cache_dtype` with a `KVCacheDTypeHandler` and is read through `is_known_kv_cache_dtype` and `get_kv_cache_dtype_handler`; each attention backend declares the dtypes it accepts (`supported_kv_cache_dtypes`: `auto`, `float16`, `bfloat16`, `fp8`, `fp8_e4m3` for `XPU_ATTN`) | `vllm/config/cache.py`, read in `vllm/v1/attention/selector.py` and `vllm/v1/kv_cache_interface.py`; `vllm/v1/attention/backends/xpu_attn.py:71-77` |
| Online quantization | `--quantization` shorthands out of `_ONLINE_SHORTHANDS`: the fork's `fp8_per_tensor`, `fp8_per_block`, `fp8_per_channel`, `mxfp8`, `mxfp4`; the full schema under `--quantization online --quantization-config` (`QuantizationConfigArgs`, `QuantSpec`): an omitted activation is the scheme's default, `activation: null` requests unquantized activations; keys `kMxfp8Static`, `kMxfp4Static`, `kFp8Static128BlockSym` | `vllm/config/quantization.py:278-327`, `vllm/model_executor/layers/quantization/online/`, `.../utils/quant_utils.py`, `docs/features/quantization/online.md` |
| Speculative decoding | `--speculative-config` with `method` in `mtp`, `qwen3_5_mtp`, `eagle`, `eagle3`, `extract_hidden_states`, `dflash`, `dspark`, `ngram` | `vllm/config/speculative.py` |
| KV transfer and offload | `--kv-transfer-config` (`kv_connector`, `kv_connector_extra_config`); connectors `LMCacheConnectorV1`, `OffloadingConnector`; LMCache integration `vllm_v1_adapter.py` | `vllm/config/kv_transfer.py`, `vllm/distributed/kv_transfer/kv_connector/v1/` |
| Platform classes | `XPUPlatformBase`, `ZesXPUPlatform`, `NonZesXPUPlatform`, `XPUWorker` | `vllm/platforms/xpu.py`, `vllm/v1/worker/xpu_worker.py` |
| XPU linear kernel classes | `XPUW8A8Fp8LinearKernel`, `XPUW8A16Fp8LinearKernel`, `XPUFp8BlockLinearKernel`, `XPUFp8W8A16BlockLinearKernel`, `XPUMxFp8LinearKernel`, `XPUMxFp4LinearKernel`, `XPUwNa16LinearKernel`, `XPUW4A8IntLinearKernel` | `vllm/model_executor/kernels/linear/{fp8,mxfp8,mxfp4,mixed_precision}/xpu.py` |
| Model packages | `vllm.models.qwen3_5.xpu`, `vllm.models.qwen4_exp.xpu`; registry names `Qwen3_5ForCausalLM`, `Qwen4ExpForCausalLM` | `vllm/models/`, `vllm/model_executor/models/registry.py` |
| XPU environment variables | `VLLM_XPU_PP_MICROBATCH`, `VLLM_XPU_SUPPORT_FP8_QUERY`, `VLLM_XPU_USE_SAMPLER_KERNEL`, `VLLM_XPU_INC_WNA16_BACKEND` | `vllm/envs.py` |
| XPU test suites | `example`, `v1`, `server`, `w8a8-fp8-linear`, `quantization`, `compressed-tensors-fp8`, `graph` | `.buildkite/scripts/hardware_ci/run-intel-ci-test.sh` |
| XPU CI | the Intel job files, the hardware tests file, and the test-image build | `.buildkite/intel_jobs/<area>_intel.yaml`, `.buildkite/hardware_tests/intel_xpu_ci/test-intel.yaml`, `.buildkite/image_build/image_build_xpu.sh` |
| Commit tags | `[XPU]` is a hardware scope tag behind a type tag: `[Bugfix][XPU]`, `[Perf][XPU]`, `[Feature][XPU]`; the type tags are `[Bugfix]`, `[Feature]`, `[Perf]`, `[Refactor]`, `[CI]` or `[CI/Build]`, `[Test]`, `[Doc]` or `[Docs]`, `[Misc]` | `docs/contributing/README.md` (PR titles); upstream's history holds both orders of `[CI]` and `[XPU]`, the fork writes the documented one |

A name that upstream had at an older tag and removed is not reused:
`VLLM_XPU_ENABLE_XPU_GRAPH` existed at `v0.30.0` and is gone; graphs are
selected through `cudagraph_mode` now. A name upstream has but the fork does
not use is not borrowed either: the online shorthands `nvfp4_per_token` and
`nvfp4_weight_only` exist at the tag for Blackwell and the platform's W4A16
kernel and no NVFP4 linear kernel is registered for XPU, so the fork's
closed NVFP4 lane (D-09, L14) names neither.

## Names the fork may introduce

The census at P0.1 decides whether any is needed; a proposal becomes real
only after the implementation-time check against the tag and `main` recorded
a collision-free name in the
[alignment ledger](registry/alignment-ledger.md).

| Proposed | Kind | Phase | Why upstream's names do not cover it |
| -------- | ---- | ----- | ----------------------------------- |
| `mx_k8v4` | a `--kv-cache-dtype` value registered through `register_kv_cache_dtype` | P5 | `CacheDType` has no mixed K8/V4 MX entry; the nearest upstream name is `turboquant_k8v4`. The MXFP8 and MXFP4 KV dtypes take the upstream scheme names `mxfp8` and `mxfp4` |

Everything else the predecessor named has an upstream name at the tag: the
block-wise FP8 weight-only kernel is `XPUFp8W8A16BlockLinearKernel`
(`vllm/model_executor/kernels/linear/fp8/xpu.py`), MXFP8 and MXFP4 online
quantization are `--quantization mxfp8` and `mxfp4` with the kernels
`XPUMxFp8LinearKernel` and `XPUMxFp4LinearKernel`, and weight-only intN is
`XPUwNa16LinearKernel`. If a phase proves a gap anyway, a new class follows
upstream's grammar and is checked against the tag and `main` before it
lands.

No new environment variable is planned. If a phase proves it needs one, the
phase's document names it, checks it against `vllm/envs.py` at the tag and on
`main`, and adds it to the
[environment registry](registry/env-registry.md) in the same change.

## Rename map from the predecessor

The predecessor's names, the upstream mechanism that covers each, and what
the fork does instead. Nothing in the first column survives into the fork
outside this table.

### Environment variables

| Predecessor | Upstream mechanism | Fork disposition |
| ----------- | ------------------ | ---------------- |
| `ARC_MXFP8_MODE`, `ARC_MXFP4_MODE` | `--quantization mxfp8` / `mxfp4` with `--quantization-config`; an omitted activation is the scheme's default, `activation: null` requests weight-only; MXFP4's activation dtype follows `--linear-backend` | replaced by the flags |
| `VLLM_ARC_FP8_W8A16_DISABLE` | kernel choice by the kernel's own `can_implement` checks | no knob |
| `VLLM_ARC_WARMUP_DISABLE` | `vllm/model_executor/warmup/` (`JitWarmupRegistry`, `attention_warmup.py`) | no knob; a measurement toggles warmup locally |
| `VLLM_ARC_GRAPH_EXEC_DB` | `cudagraph_mode`; the XPU model runner's capture | code, or a config field if a knob proves necessary |
| `VLLM_ARC_COMPACT_GDN` | the model runner's graph capture | code, no knob |
| `VLLM_ARC_XG_COMPACT` | `--structured-outputs-config`: `backend` and `disable_any_whitespace` (`vllm/config/structured_outputs.py:17` and `:22`) | no knob; the battery's guided-output lane passes the flag on its serve line (D-22) |
| `VLLM_ARC_GDN_FASTPATH_DISABLE` | `xpu_model_runner.py` metadata path | code, no knob |
| `VLLM_ARC_R35_TAIL_SPLIT`, `VLLM_ARC_TQ_MQ_SPLITS`, `VLLM_ARC_TQ_SPEC_FIX`, `VLLM_ARC_TQ_VERIFY_MODE` | `vllm/v1/core/sched/`, the spec-decode worker | code, no knob; the verify mode is a test |
| `VLLM_ARC_LOOKUP_ELIDE`, `VLLM_ARC_LOOKUP_MEMO` | the attention and MTP paths | code, no knob |
| `VLLM_ARC_GMU_RELAX` | `--gpu-memory-utilization` and the platform's memory headroom | code in `vllm/platforms/xpu.py`, no knob |
| `VLLM_ARC_YIELD_TOKENS`, `VLLM_ARC_ASYNC` | the scheduler's async output path | code, no knob |
| `VLLM_ARC_LMC_ASYNC_STORE`, `VLLM_ARC_LMC_EVSYNC`, `VLLM_ARC_LMC_HMA`, `VLLM_ARC_LMC_MAMBA_SNAP`, `VLLM_ARC_LMC_MX_GATE`, `VLLM_ARC_LMC_TORCH_KV`, `VLLM_ARC_LMC_KVTAG` | `--kv-transfer-config` (`kv_connector_extra_config`), `LMCacheConnectorV1`, `OffloadingConnector`, `vllm/v1/kv_offload/` | connector code; a setting becomes a `kv_connector_extra_config` key with an upstream-style name |
| `ARC_SKINNY_M` | the linear kernel wrappers | code, no knob |
| `ARC_TRACE_FLIP` and the inline `ARC_*` trace, probe, and dump variables | `vllm/profiler/`, the torch profiler, `VLLM_LOGGING_LEVEL` | tooling under `tools/vllm-xpu/`, never product code |

### Modules, data types, and artifacts

| Predecessor | Upstream home | Fork action |
| ----------- | ------------ | ----------- |
| `vllm_gaudi/xpu/platform.py` (a platform outside the tree) | `vllm/platforms/xpu.py` | retire; any residual delta lands in-tree |
| `first_request_warmup.py` | `vllm/model_executor/warmup/` | adopt upstream; patch only a measured first-request gap |
| `fp8_block_w8a16.py` | `kernels/linear/fp8/xpu.py` (`XPUFp8W8A16BlockLinearKernel`) | adopt upstream; only a measured gap |
| `mxfp8_w8a16.py`, `mxfp4_w4a16.py` | `--quantization mxfp8` / `mxfp4`, `kernels/linear/mxfp{8,4}/xpu.py` | adopt upstream; only a measured gap |
| `mx_kv/`, `mx_kv_mode.py`, `mx_dtype_map.py` | `vllm/config/cache.py`, an attention backend | re-cut as registered KV cache dtypes (`mxfp8`, `mxfp4`, `mx_k8v4`) |
| `graph_exec_doublebuffer.py`, `graph_safe_output.py` | the XPU model runner | only a measured gap |
| `gdn_metadata_fastpath.py`, `sched_tail_split.py`, `sched_kv_config_handoff.py`, `tq_spec_fix.py`, `tq_mq_aos.py` | `xpu_model_runner.py`, `vllm/v1/core/sched/` | only a measured gap |
| `mamba_lmcache_glue.py`, `mamba_hybrid_snap_glue.py`, `lmcache_hma_connector.py`, `lmc_mx_boot_gate.py`, `lmcint/` | `lmcache_integration/`, `offloading_connector.py`, `kv_offload/` | adopt the upstream connectors; re-cut only what they lack |
| `qwen4/`, `qwen4_moe_config.py` | `vllm/models/qwen4_exp/xpu/` | adopt upstream; per-feature comparison for the rest |
| `skinny_m.py` | the kernels package, `vllm-xpu-kernels` | measured gap only |
| `esimd_fa/` | `vllm/v1/attention/backends/flash_attn.py` with the kernels package's SYCL attention | retire unless a measured gap |
| dtype name `mxk8v4` | the `CacheDType` pattern `turboquant_k8v4` | `mx_k8v4` |
| `ARC_MODEL`, `ARC_GRAPH`, `ARC_SPEC`, `ARC_FP8`, `ARC_QUANT` (runner knobs) | the engine arguments themselves | scripts pass `--model`, `--kv-cache-dtype`, `--quantization` (the online FP8 lane as `fp8_per_tensor`; `fp8` is deprecated at the tag and resolves to it with a warning), `--speculative-config`, `--compilation-config` |
| images `vllm-arc:<tag>-...`, containers `arc-<leg>` | upstream image naming `vllm/vllm-openai-xpu:<tag>` and `vllm/vllm:<tag>-xpu` (`docs/deployment/docker.md`) | `vllm-xpu:<tag>-<sha8>`, container `vllm-xpu-<leg>` |
| lane codes `m8`, `m4`, `mk`, `m8g`, ... | none needed: a posture is its flags | banks and ledgers name postures by their flag values (`kv=fp8_e4m3`, `quant=mxfp8`, `mtp=3`) |

## How a name is verified

1. **Inventory.** Every identifier the fork introduces or renames is listed
   (this page, the plan, the registries).
1. **Conformance and collision.** For each: `git grep -n <name> <tag>` and
   `git grep -n <name> upstream/main` must show either the upstream
   definition the fork reuses or no hit at all for a new name; the location
   rule above must hold; an environment variable must match the
   `VLLM_XPU_` convention and be declared at both of `vllm/envs.py`'s sites.
1. **Consistency.** Every occurrence across the fork's docs, tools, and code
   spells the name identically, and a sweep for predecessor tokens in
   product paths is empty.

Each pass ends with a dated entry in
[plan/revalidation.md](plan/revalidation.md).
