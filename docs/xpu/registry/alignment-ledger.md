# Alignment ledger

Every deviation the fork carries from upstream, in one table per series,
with the upstream gap it closes and the condition that retires it. The
ledger is the fork's answer to "what exactly is different from upstream, and
why": a row without a named gap is a defect to retire at the next gated
rung ([rules.md](../rules.md) L1).

The identifiers are ledger keys only and never reach code
([naming.md](../naming.md)): `XP-NN` a patch to this repository, `XK-NN` a patch
to the kernels package, `XC-NN` a patch to the LMCache integration.

## How to read a row

- **Class**: `PERF` improves performance, `FEAT` adds a missing feature,
  `SUPP` adds missing support, `ADOPT` takes upstream's implementation and
  re-applies only proven extras, `MERGE` is combined into another patch,
  `TOOL` is kept as test or diagnostic tooling, `RETIRE` is not imported.
- **Upstream gap**: file and line at the base tag, and what is missing there.
  Until the census (P0.1) reads the bytes, the cell says what is known today
  and `census pending`.
- **Status**: `planned`, `census pending`, `in progress`, `landed <sha>`,
  `retired at <tag>`.

## The vLLM series

Base tag: `v0.36.0rc1` until the tag-freeze gate (P0.0) moves `main` to the
GA tag.

| ID | Patch (planned subject) | Class | Provenance (predecessor unit) | Upstream gap at the tag | Phase | Status |
| -- | ----------------------- | ----- | ----------------------------- | ----------------------- | ----- | ------ |
| XP-01 | `[Perf][XPU] Attention launch table with serialized boot warmup` | PERF, MERGE | `patch_arc_xpu_attn_launcher`, `patch_arc_xpu_warmup_gate`, `first_request_warmup` | The 2D prefill launch configuration of the unified attention kernel has no tuned table for this hardware; the tuned kernels are first compiled inside a booted engine, which wedges both ranks. Census: the launch-config site in `vllm/v1/attention/ops/` and the warmup framework `vllm/model_executor/warmup/` (`JitWarmupRegistry`, `attention_warmup.py`) | P3 | census pending |
| XP-02 | `[Perf][XPU] Route head-512 and sliding attention prefill to the FA2 kernel` | PERF, MERGE | `patch_arc_xpu_fa2_route`, `patch_arc_xpu_fa2_slide_route` | `XPU_ATTN` supports head sizes that are a multiple of 8 and at most 256 (`vllm/v1/attention/backends/xpu_attn.py:104`), so head-512 prefill has no XPU backend; the sliding head-256 case is covered in principle and is measured against the route | P3 | census pending |
| XP-03 | `[Bugfix][XPU] Platform residual delta` | SUPP | `vllm_gaudi/xpu/platform.py` without its binding machinery | Census: a diff of the predecessor platform against `vllm/platforms/xpu.py` (`XPUPlatformBase`, `ZesXPUPlatform`, `NonZesXPUPlatform`); only measured deltas land | P2 | census pending |
| XP-04 | `[Perf][XPU] XPU graph output safety and execution double buffer` | PERF, SUPP, MERGE | `graph_safe_output`, `graph_exec_doublebuffer` | Census: the capture path is not in the XPU runner, which at the tag is a 62-line subclass of `GPUModelRunner` (`vllm/v1/worker/xpu_model_runner.py`); it is the generic runner's `capture_model` (`vllm/v1/worker/gpu/model_runner.py:1219`) behind the XPU platform's wrapper (`vllm/platforms/xpu.py:393-394`), and the Qwen3.5 family runs a breakable XPU graph by default (`vllm/models/qwen3_5/__init__.py:7`, `vllm/compilation/breakable_cudagraph.py`; the GDN core op breaks out of the capture, `vllm/_xpu_ops.py:948-952`). The census decides which of the two units that implementation already covers | P2 | census pending |
| XP-05 | `[Perf][XPU] Speculator capture and spec-decode fixes` | ADOPT + diff | `speculator_full_capture`, `tq_spec_fix`, `tq_mq_aos` | The tag carries upstream's XPU MTP fixes and `vllm/models/qwen3_5/xpu/mtp.py`; census: the diff against the predecessor's fixes, draft memory cost (2.85 GiB against 0.93 GiB measured on v0.35.0) | P4 | census pending |
| XP-06 | `[Perf][XPU] GDN metadata fast path and scheduler tail split` | PERF, SUPP, MERGE | `gdn_metadata_fastpath`, `sched_tail_split`, `sched_kv_config_handoff` | Census: `vllm/v1/core/sched/` and the model runner's metadata path | P4 | census pending |
| XP-07 | `[Perf][XPU][Quantization] Block-wise FP8 weight-only linear deltas` | ADOPT + diff | `fp8_block_w8a16`, `fp8_cont` | The tag has `XPUFp8W8A16BlockLinearKernel` (`vllm/model_executor/kernels/linear/fp8/xpu.py:309`); census: the predecessor's block checkpoint format against it, and whether the container fix is still needed | P5 | census pending |
| XP-08 | `[Perf][XPU] Skinny-M GEMM dispatch` | PERF | `skinny_m` with the skinny GEMM kit | Census: the kernels package 0.1.18 and the linear wrappers; only a measured gap | P8 | census pending |
| XP-09 | `[Feature][XPU][Quantization] Register the MX KV cache dtypes` | FEAT | `mx_kv/`, `mx_kv_mode`, `mx_dtype_map`, `lmc_mx_boot_gate`, the two source-text transforms | `CacheDType` in `vllm/config/cache.py:44` has no MXFP8 or mixed K8/V4 entry for attention KV (its MX-shaped entries are `mxfp4_mla` and the `nvfp4` family); the extension point is `register_kv_cache_dtype` (`cache.py:119`, contract in `KVCacheDTypeHandler`); its readers are wired (`is_known_kv_cache_dtype` in `vllm/v1/attention/selector.py:126`, `get_kv_cache_dtype_handler` in `vllm/v1/kv_cache_interface.py:118`), no handler is registered outside the tests at the tag or on `main` (`1d65a268ae`), and upstream's own tests are in `tests/config/test_kv_cache_dtype.py`. Each attention backend also declares the dtypes it accepts (`supported_kv_cache_dtypes`, `vllm/v1/attention/backends/xpu_attn.py:71-77`: `auto`, `float16`, `bfloat16`, `fp8`, `fp8_e4m3`), so a registered dtype is added there too. The predecessor widened the Literal by a source transform; the fork registers handlers | P5 | census pending |
| XP-10 | `[Perf][XPU][Quantization] MXFP8 online quantization deltas` | ADOPT + diff | `mxfp8_w8a16` with the MXFP8 kit | `mxfp8` is both a checkpoint method (`ModelOptMxFp8Config`) and an online shorthand (`_ONLINE_SHORTHANDS`, `vllm/config/quantization.py:293`, resolved for an unquantized checkpoint by `get_quant_config`, `vllm/model_executor/model_loader/weight_utils.py:374`): weights and activations, weight-only by `activation: null` (`quantization.py:116`) or the documented fallback where no W8A8 kernel exists; the kernel is `XPUMxFp8LinearKernel`, and `online/mxfp8.py` has no XPU branch. Census: which path this hardware takes | P5 | census pending |
| XP-11 | `[Perf][XPU][Quantization] MXFP4 online quantization deltas` | ADOPT + diff | `mxfp4_w4a16` with the W4A16 GEMM kit | `mxfp4` is both a checkpoint method (`Mxfp4Config`) and an online shorthand (`vllm/config/quantization.py:297`); the activation dtype follows the linear backend the platform picks, pinned with `--linear-backend` (`docs/features/quantization/online.md`); the kernel is `XPUMxFp4LinearKernel`, and `online/mxfp4.py` has no XPU branch. Census: which backend `auto` resolves to here | P5 | census pending |
| XP-12 | `[Feature][XPU][KV Connector] LMCache integration for hybrid models` | FEAT, re-cut | `lmcint/vllm_v1_adapter.py` (5,986 lines, a shadow of upstream's adapter) | Census: `lmcache_integration/vllm_v1_adapter.py` at the tag; the fork's delta is the minimal diff for the hybrid (recurrent plus attention) worker flow, proven behavior-preserving by the LMCache battery | P6 | census pending |
| XP-13 | `[Feature][XPU][KV Offload] Hybrid boundary-state tier for prefix caching` | FEAT, ADOPT where covered | `mamba_lmcache_glue`, `mamba_hybrid_snap_glue`, `lmcache_hma_connector` | The tag has `OffloadingConnector` (`offloading_connector.py`, `SupportsHMA`), `offloading/store_triggers/boundary.py`, and `ssm_conv_transfer_utils.py`; census: their coverage of the mamba tier before anything is re-cut | P6 | census pending |
| XP-14 | `[Bugfix][XPU][KV Connector] KV format detection and two-head-size transfer` | SUPP, MERGE | `lmcint/lmc_kvfmt_detector`, `lmcint/lmc_twohs_transfer`, `lmcint/utils` | Census: whether the tag's adapter handles the interleaved two-head-size pool of the hybrid models | P6 | census pending |
| XP-15 | `[Perf][XPU][Model] Qwen4 residual deltas` | ADOPT + diff | `qwen4/{model, model_state, mtp, qsa, ple_layer, indexer_qsa, hyperconnection}`, `qwen4_moe_config` | The tag has `vllm/models/qwen4_exp/xpu/` (the XPU Qwen4 port, the predecessor package's own lineage); upstream tests the FP8 checkpoint on four Arc Pro B60 at `--tensor-parallel-size 4` and two Arc Pro B70 at `--tensor-parallel-size 2` with a BF16, FP8, or NVFP4 KV cache (`docs/models/hardware_supported_models/xpu.md:76-88`), and the port's NVFP4 KV cache is a software format conversion (`vllm/models/qwen4_exp/xpu/qsa.py:235-246`, `vllm/models/qwen4_exp/xpu/ops/qsa_nvfp4.py`); no NVFP4 linear kernel is registered for XPU (`vllm/model_executor/kernels/linear/__init__.py:642-663`); the owner's directive keeps every NVFP4 path out of the fork's lanes (L14); only per-file proven deltas land | P7 | census pending |
| XP-16 | `[Feature][XPU][Model] Expert offload` | FEAT | `qwen4/expert_offload` | Census: `vllm/models/qwen4_exp/xpu/model.py` for an offload path | P7 | census pending |
| XP-17 | `[Feature][XPU][Model] N-gram table host offload` | FEAT | `qwen4/offload/{ple_nvme, int6_table}` | The tag has `host_staged_embedding.py` and `ngram_embedding.py` in `vllm/models/qwen4_exp/xpu/`; census: whether they already cover the host offload | P7 | census pending |
| XP-18 | `[Perf][XPU][Model] Draft quantization` | PERF | `qwen4/draft_quant` | Census: `vllm/models/qwen4_exp/xpu/mtp.py` | P7 | census pending |
| XP-00 | `[Docs][XPU] Index the fork's documentation and agent guide` | wiring | none | Root `AGENTS.md` guide list, `docs/.nav.yml`, `mkdocs.yaml`: one line each so the fork's section is reachable | P1 | landed 614fbc270d |
| XP-19 | `[CI][XPU] Exclude the fork's verbatim directives from the spell check` | wiring | none | No product gap. Upstream's `typos` hook reads one configuration, `pyproject.toml` `[tool.typos.files]` (line 231), whose `extend-exclude` list names the files whose words are not corrected; a file the fork adds is not in it, and the fork's `docs/xpu/directives.md` quotes the owner verbatim (four misspellings at lines 20, 21, 27, 41) | P1 | landed c41df0137d |

Diagnostics of the predecessor (`attn_trace`, `jitkey_trace`, `step_trace`,
`ar_trace`, the Qwen4 telemetry) are `TOOL`: they become tools under
`tools/vllm-xpu/` when a phase needs them, and never enter the series.

## The kernels series

Repository: `vllm-project/vllm-xpu-kernels`, pin 0.1.18 at the base tag. The
same repository flow as this fork: a local mirror, a fork, a clean series.

| ID | Patch | Class | Provenance | Upstream gap | Phase | Status |
| -- | ----- | ----- | ---------- | ------------ | ----- | ------ |
| XK-01 | MX attention kernels | FEAT | the MX attention kit | Census: what 0.1.18 carries for MX attention | P8 | census pending |
| XK-02 | Skinny GEMM | FEAT | the skinny GEMM kit | Census | P8 | census pending |
| XK-03 | JM GEMM | FEAT | the JM GEMM kit | Census | P8 | census pending |
| XK-04 | W4A16 GEMM | FEAT | the W4A16 GEMM kit | Census | P8 | census pending |
| XK-05 | MXFP8 lanes | FEAT | the MXFP8 kit | Census | P8 | census pending |

Retired before import: the predecessor's rebuilt kernels wheel (its int64
conv-state fix is in 0.1.18).

## The LMCache series

| ID | Patch | Class | Provenance | Upstream gap | Phase | Status |
| -- | ----- | ----- | ---------- | ------------ | ----- | ------ |
| XC-01 | LMCache XPU platform operations and cache-engine delta | re-diff | the predecessor's LMCache wheel patches | Census: the official 0.5.8 XPU wheel against the four patches; only what remains needed | P6 | census pending |

Retired before import: the predecessor's LMCache wheel rebuild and the
3,615-line adapter graft (dead on this hardware).

## Adopted from upstream verbatim

Taken as-is at the tag; the fork adds nothing unless a census row above
proves a gap.

| Upstream implementation | At the tag | Replaces in the predecessor |
| ----------------------- | ---------- | --------------------------- |
| XPU platform, worker, model runner | `vllm/platforms/xpu.py`, `vllm/v1/worker/xpu_worker.py`, `vllm/v1/worker/xpu_model_runner.py` | the out-of-tree platform and its 11 class patches and 10 import hooks |
| XPU attention backends | `vllm/v1/attention/backends/{flash_attn,xpu_attn,triton_attn}.py` | the kernel routes' registration |
| XPU linear kernels | `vllm/model_executor/kernels/linear/{fp8,mxfp8,mxfp4}/xpu.py` | the FP8 and MX linear patches, where the census shows coverage |
| Warmup framework | `vllm/model_executor/warmup/` | the first-request warmup patch, where covered |
| XPU Qwen4 and Qwen3.5 model packages | `vllm/models/qwen4_exp/xpu/`, `vllm/models/qwen3_5/xpu/` | the predecessor's Qwen4 package, except proven deltas |
| KV connectors and offload | `lmcache_connector.py`, `lmcache_integration/`, `offloading_connector.py`, `vllm/v1/kv_offload/` | the adapter shadow and the connector glues, where covered |
| Environment variables | the `VLLM_XPU_` family in `vllm/envs.py` | every predecessor variable, see [env-registry.md](env-registry.md) |
| Image build and CI | `docker/Dockerfile.xpu`, `.buildkite/scripts/hardware_ci/run-intel-{ci-,}test.sh` | the predecessor's image recipe and test runners |

## Retirement log

One entry per rebase, naming the tag, the patch, and the upstream commit
that closed its gap. Empty until the first rebase.

## Wiring commits

Changes to upstream files that exist only because of fork content. The
index wiring makes the fork's section reachable: root `AGENTS.md` (the
domain guide list), `docs/.nav.yml` (the Developer Guide section),
`mkdocs.yaml` (the exclude list for the agent guide files under `docs/xpu/`).
The configuration wiring keeps the hook set whole: `pyproject.toml` names
`docs/xpu/directives.md` in the `typos` exclude list, because the file
quotes the owner verbatim and a quotation is not corrected. They are series
commits by the path rule ([workflow.md](../workflow.md)), one line per
file, and the typos crate merges no second configuration, so no root
`_typos.toml` may ever be added (it would replace upstream's allowlists).
