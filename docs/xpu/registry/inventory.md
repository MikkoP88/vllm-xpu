# Predecessor inventory

The import list: every unit of the predecessor project, what it does, what
the census at the base tag found upstream, and the verdict (the census
closed 2026-12-19, P0.1; no row is pending). The fork imports nothing because it exists in the predecessor; a
unit lands only where the census proves a gap upstream leaves open
([rules.md](../rules.md) L1, L7). The landing rows live in the
[alignment ledger](alignment-ledger.md); this page is the donor-side census.

Line counts are the predecessor's; they show where the risk and the review
cost sit, nothing more.

## Verdicts

`PERF` improves performance, `FEAT` adds a missing feature, `SUPP` adds
missing support, `ADOPT` takes upstream's implementation and re-applies only
proven extras, `MERGE` is combined into another patch, `RETIRE` is not
imported, `TOOL` is kept as test or diagnostic tooling.

## What the predecessor is

- Core: the stock `vllm-0.30.0+xpu` wheel plus a rebuilt kernels wheel
  (`0.1.14.1+arc3`), a rebuilt LMCache (`0.5.6+arc1`), torch `2.13.0+xpu`,
  triton `3.7.2+xpu`, oneCCL `2022.0.0`. Its git parent was an HPU-only
  plugin repository that contributed no runtime bytes: 127 unused HPU files
  rode along in the tree.
- Runtime binding: six wheel patches applied by import-time hooks over the
  stock wheel's attention kernel file; an out-of-tree platform package with
  11 in-place class patches, 10 import hooks keyed on module paths, two
  source-text transforms (the `CacheDType` widening and an attention
  registry member), and one monkey-patched memory-info call. None of this
  machinery is imported: with the source in tree every deviation is a plain
  diff (decision D1 in [plan/README.md](../plan/README.md)).
- Fork runtime code: the platform package (59 files, 29,674 lines), a patch
  directory (36 files, 17,013 lines), a Qwen4 package (19 files, 11,805
  lines), an integration kit for LMCache (6,613 lines), an MX KV-cache
  engine (8 files, 4,507 lines), a SYCL attention kernel (7 files, 1,329
  lines), and five kernel kits inside the rebuilt kernels wheel.

## Attention wheel patches

| Unit | Lines | What it fixes | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ------------- | ------------------- | ------- | -------- |
| attention launcher | 198 | The stock 2D prefill launch configuration ran at about 0.3% of the achievable matmul peak; a five-to-one head-512 and head-256 prefill mix burned about 20 minutes per 32K-token face | One XPU tune for head-256 prefill is upstream's (`vllm/v1/attention/ops/triton_unified_attention.py:1152-1175`); head-512 has none, and `main` adds a CUDA-only table | PERF (a measured candidate for head 512 only) | XP-01 |
| warmup gate | 355 | The first module creation of a tuned kernel inside a booted engine wedges both TP ranks | The boot warmup is upstream's and runs on `XPUWorker` (`gpu_worker.py:1170-1179`); a serialized warmup is re-cut only on a measured in-engine compile | PERF (re-cut only on evidence) | XP-01 |
| FA2 route, full prefill | 216 | Head-512 full-attention prefill at 10.81 s per call against the FA2 kernel at 34x | The XPU default is `FLASH_ATTN` with head sizes to 512 (`vllm/platforms/xpu.py:310`, `vllm/v1/attention/backends/flash_attn.py:582-592`) | RETIRE (upstream's default) | XP-02 |
| FA2 route, sliding prefill | 196 | Head-256 sliding prefill at a constant 0.15 s per call against a windowed kernel at 18 to 25x | The composite `TRITON_FLASH_ATTN` routes causal queries to FA (`vllm/platforms/xpu.py:268-284`); sliding windows are supported (`vllm/v1/attention/backends/flash_attn.py:547`) | RETIRE (upstream's default) | XP-02 |
| attention trace | 133 | Diagnostic overlay | `vllm/profiler/`, `VLLM_LOGGING_LEVEL` | TOOL | `tools/vllm-xpu/` when needed |
| JIT key trace | 162 | Diagnostic overlay | same | TOOL | same |

## Platform, graph, and scheduler

| Unit | Lines | What it does | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ------------ | ------------------- | ------- | -------- |
| the platform, without its hooks | 677 | Memory-info patch, attention and graph selection, config update | Six deltas over the stock `XPUPlatform`, each upstream's own, a flag, or unproven | RETIRE (re-open only on measured evidence) | XP-03 |
| graph output safety | 1,114 | Safe outputs under XPU graph capture | The same code shape with no XPU branch (`gpu/async_utils.py:144-203`); the defect lived in torch 2.13 | RETIRE (the P0.3 first served step is the proof) | XP-04 |
| graph execution double buffer | 130 | Double-buffered graph replay | Both graph paths replay one captured object per descriptor (`vllm/v1/worker/gpu/cudagraph_utils.py:603-616`, `vllm/compilation/breakable_cudagraph.py:204-224`) | PERF (behind the P2 measurement) | XP-04 |
| first-request warmup | 124 | Warmup before the first request | Boot warmup is upstream's (`gpu_worker.py:1170-1179`, the post-capture dummy run at `:1281-1295`) | PERF (re-cut only on a measured first-request compile) | XP-01 |
| speculator full capture | 119 | The draft model captured under the graph | XPU defaults to breakable graphs and the speculator takes the breakable runner (`vllm/v1/worker/gpu/spec_decode/autoregressive/speculator.py:127-128`); the trigger is absent | RETIRE | XP-05 |
| spec-decode fix | 448 | Verify-mode and spec-decode attention fixes | Upstream's XPU MTP module is `vllm/models/qwen3_5/xpu/mtp.py`; the TurboQuant capture builder still sets every sequence length to 1 (`turboquant_attn.py:264-271`), and TurboQuant is not a fork lane | ADOPT (the TurboQuant fix is not imported) | XP-05 |
| spec-decode attention splits | 544 | All-operations-split attention for spec decode, on the TurboQuant KV cache | TurboQuant is not a fork lane (the KV lanes are FP8 and the MX family) | RETIRE | XP-05 |
| GDN metadata fast path | 288 | Recurrent-layer metadata fast path | The pure spec-decode batch is built without mask indexing (`gdn_attn.py:557-579`); the mixed batch still gathers with the host mask | ADOPT (a mixed-batch candidate at P4) | XP-06 |
| scheduler tail split | 114 | Scheduler tail split | The eagle block drop it answered is gone; the split stops at the last cacheable boundary (`vllm/v1/core/sched/scheduler.py:646-754`) | RETIRE | XP-06 |
| scheduler KV config handoff | 98 | Scheduler KV configuration handoff | `plan_kv_cache` returns the scheduler's configuration and one intact configuration per worker (`kv_cache_planning.py:1300`) | RETIRE | XP-06 |
| FP8 KV continuation override | 290 | Chunked-prefill continuation over an FP8 KV cache: dequantize the cached prefix into an FP16 workspace and run the dense varlen kernel | The tag's FA backend walks the FP8 pool inside the kernel (`vllm/v1/attention/backends/flash_attn.py:1473-1476`); the only FP8 dequant route is CUDA-only | PERF (behind the P5 measurement) | XP-20 |
| skinny-M dispatch | 268 | Skinny GEMM M dispatch, with its kernel kit | The kernels package 0.1.18 registers no small-M GEMM, and the predecessor's own battery falsified the dispatch under graphs; it re-opens only on a P8 graph-replayed measurement (XP-08, XK-02) | RETIRE at 0.1.18 | XP-08 |
| the two source-text transforms | n/a | `CacheDType` widening for MX KV dtypes; an attention registry member | `register_kv_cache_dtype` in `vllm/config/cache.py` | FEAT, as plain diffs | XP-09 |
| the import hooks and class patches | n/a | The binding machinery | replaced by the series itself | RETIRE | nothing |

## Quantization

| Unit | Lines | What it is | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ---------- | ------------------- | ------- | -------- |
| FP8 block weight-only | 100 | Block-wise FP8 W8A16 | `XPUFp8W8A16BlockLinearKernel` (`fp8/xpu.py:309-347`) is the reroute, first in the XPU block-FP8 list; the layout is the base class's own | RETIRE (upstream's) | XP-07 |
| MXFP8 weight-only | 124 | MXFP8 W8A16 | `--quantization mxfp8` online shorthand (weights and activations; weight-only by `activation: null`, and the doc's weight-only fallback where no W8A8 kernel exists) with `XPUMxFp8LinearKernel` | ADOPT + diff | XP-10 |
| MXFP4 weight-only | 198 | MXFP4 W4A16, with its kernel kit | `--quantization mxfp4` (the activation dtype follows the linear backend) with `XPUMxFp4LinearKernel` | ADOPT + diff | XP-11 |
| MX KV cache (8 files) with its mode and dtype map and boot gate | 4,793 | MX KV-cache quantization (MXFP8, MXFP4, mixed K8/V4): store, dequantize, native decode | no MX entry for attention KV in `CacheDType` | FEAT | XP-09 |
| MX attention and MXFP8 kernel kits | 426 files | MX attention kernels in the kernels package | The kernels package 0.1.18 registers no op that reads an MX KV pool and no weight-only MXFP8 GEMM; both are planned at P8 behind the P5 lanes (XK-01, XK-05) | FEAT, at P8 | XK-01, XK-05 |

## Prefix caching

| Unit | Lines | What it is | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ---------- | ------------------- | ------- | -------- |
| adapter shadow | 5,986 | The LMCache in-process adapter, 90% of it verbatim, with the worker flow rewritten for hybrid models | `lmcache_integration/vllm_v1_adapter.py` at the tag has no recurrent-layer code and cannot import against the pinned LMCache 0.5.8; the hybrid path is the multi-process connector (XP-12) | RETIRE (the MP connector is the P6 lane) | XP-12 |
| mamba boundary capture | 472 | Boundary-state capture for the recurrent layers | `offloading/store_triggers/boundary.py`, `ssm_conv_transfer_utils.py` at the tag carry the boundary model; a denser capture is a P6 candidate behind a measurement (XP-13) | ADOPT (nothing imported) | XP-13 |
| hybrid snapshot glue | 421 | Hybrid snapshot glue | same (XP-13) | RETIRE | XP-13 |
| hybrid-memory connector | 358 | The connector for hybrid models | `OffloadingConnector` (`SupportsHMA`) and `LMCacheMPConnectorUpstream` at the tag (XP-12, XP-13) | ADOPT | XP-13 |
| KV format detector | 220 | KV-format detection for the interleaved pool | LMCache 0.5.8's detector recognizes the rank-4 fused pool, and the MP connector passes it the layout hints (XP-14) | RETIRE | XP-14 |
| two-head-size transfer | 191 | The device-to-host transfer for the interleaved pool | The package's MP kernels move fused-packed pages on the SYCL path (XP-14) | RETIRE | XP-14 |
| kit utilities | 211 | Integration kit utilities | A copy of the vendored adapter's utilities, bound to the in-process API that 0.5.8 removed (XP-12) | RETIRE | XP-12 |
| LMCache wheel patches (four) | 221 | XPU platform operations, cache-engine delta, usage gate | Three are closed upstream at the official 0.5.8 XPU wheel; the eager opt-out from pinned host memory re-opens only on a banked MP failure (XC-01) | RETIRE (one re-open clause) | XC-01 |
| adapter graft | 3,615 | A diff to a file no XPU importer reaches | dead | RETIRE | nothing |

## Qwen4

| Unit | Lines | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ------------------- | ------- | -------- |
| model, model state, MTP, sparse attention, PLE layer, indexer, hyper-connection, its operations (together) | about 7,900 | `vllm/models/qwen4_exp/xpu/` at the tag: the model, its state, the MTP module, and the hyper-connection module are an older lineage of the tag's files (line ratio 0.74 to 0.78); the rest carries designs the tag supersedes (ratio 0.24 to 0.41); one measured candidate, the fused hyper-connection operations (XP-15) | ADOPT + diff | XP-15 |
| expert offload | 2,656 | Upstream's offloader framework is first-class on XPU at the tag, and upstream serves the FP8 checkpoint on two Arc Pro B70 without it (XP-16) | RETIRE | XP-16 |
| n-gram table host offload (two files) | 388 | `vllm/models/qwen4_exp/xpu/host_staged_embedding.py` and `vllm/models/qwen4_exp/xpu/ngram_embedding.py` at the tag: host offload of the tables is upstream's default, and the predecessor's int6 table is a format no official checkpoint ships (XP-17) | RETIRE | XP-17 |
| draft quantization | 564 | The seam is upstream's (a draft quantization config, `draft_lm_head_quantization`), which the XPU MTP module does not read yet; the predecessor's method is not imported (XP-18) | PERF, behind the stock MTP measurement | XP-18 |
| telemetry | 782 | `vllm/profiler/` | TOOL | decided at P7 |
| MoE config | 71 | `vllm/transformers_utils/config.py:450-461` carries the same checkpoint adapter upstream wrote (XP-15) | RETIRE | XP-15 |

## Wheels and kernels

| Unit | Verdict | Note |
| ---- | ------- | ---- |
| the rebuilt kernels wheel (`0.1.14.1+arc3`, an int64 conv-state fix) | RETIRE | upstream's own fix is in 0.1.18 |
| the skinny GEMM and JM GEMM kits | RETIRE | not in the kernels package 0.1.18 and falsified under graphs; re-opens only with XP-08 (XK-02, XK-03) |
| the W4A16 GEMM kit | FEAT to the XK series | the package registers no weight-only FP4 GEMM; planned at P8 behind the P5 MXFP4 lane (XK-04) |
| the MX attention and MXFP8 kits | FEAT to the XK series | no op in the kernels package 0.1.18 reads an MX KV pool and none is a weight-only MXFP8 GEMM; planned at P8 behind the P5 lanes (XK-01, XK-05) |
| the rebuilt LMCache wheel | RETIRE | the official 0.5.8 XPU wheel; nothing imported, one re-open clause (XC-01) |
| the rebuilt oneCCL (an FP8-wire allreduce) | RETIRE unless measured | not in the certified posture |
| the SYCL attention kernel (1,329 lines) | RETIRE candidate | superseded by the FA2 route; P3 confirms no importer |

## Not imported

The 127 HPU files, the plugin packaging, the binding machinery, every
diagnostic overlay as product code, the dead graft, and any unit whose gap
upstream closed at the tag.
