# Predecessor inventory

The import list: every unit of the predecessor project, what it does, what
the census at the base tag found or still has to find upstream, and the
verdict. The fork imports nothing because it exists in the predecessor; a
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
| attention launcher | 198 | The stock 2D prefill launch configuration ran at about 0.3% of the achievable matmul peak; a five-to-one head-512 and head-256 prefill mix burned about 20 minutes per 32K-token face | No tuned launch table for this hardware; census pending | PERF, MERGE | XP-01 |
| warmup gate | 355 | The first module creation of a tuned kernel inside a booted engine wedges both TP ranks | The warmup framework exists (`vllm/model_executor/warmup/`); census pending | PERF, MERGE (exists only with the table) | XP-01 |
| FA2 route, full prefill | 216 | Head-512 full-attention prefill at 10.81 s per call against the FA2 kernel at 34x | `XPU_ATTN` supports head sizes up to 256 only (`xpu_attn.py:104`) | PERF, MERGE | XP-02 |
| FA2 route, sliding prefill | 196 | Head-256 sliding prefill at a constant 0.15 s per call against a windowed kernel at 18 to 25x | `XPU_ATTN` covers head 256 in principle; measured against the route | PERF, MERGE | XP-02 |
| attention trace | 133 | Diagnostic overlay | `vllm/profiler/`, `VLLM_LOGGING_LEVEL` | TOOL | `tools/vllm-xpu/` when needed |
| JIT key trace | 162 | Diagnostic overlay | same | TOOL | same |

## Platform, graph, and scheduler

| Unit | Lines | What it does | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ------------ | ------------------- | ------- | -------- |
| the platform, without its hooks | 677 | Memory-info patch, attention and graph selection, config update | `vllm/platforms/xpu.py` (`XPUPlatformBase`, `ZesXPUPlatform`, `NonZesXPUPlatform`); residual diff pending | SUPP, PERF | XP-03 |
| graph output safety | 1,114 | Safe outputs under XPU graph capture | the XPU model runner; census pending | PERF, SUPP, MERGE | XP-04 |
| graph execution double buffer | 130 | Double-buffered graph replay | same | PERF, MERGE | XP-04 |
| first-request warmup | 124 | Warmup before the first request | the warmup framework; census pending | PERF | XP-01 or XP-04, by mechanism |
| speculator full capture | 119 | The draft model captured under the graph | census pending | PERF | XP-05 |
| spec-decode fix | 448 | Verify-mode and spec-decode attention fixes | The tag carries upstream's XPU MTP fixes; diff pending | ADOPT + diff | XP-05 |
| spec-decode attention splits | 544 | All-operations-split attention for spec decode | census pending | PERF | XP-05 or XP-02 |
| GDN metadata fast path | 288 | Recurrent-layer metadata fast path | census pending | PERF | XP-06 |
| scheduler tail split | 114 | Scheduler tail split | `vllm/v1/core/sched/`; census pending | PERF | XP-06 |
| scheduler KV config handoff | 98 | Scheduler KV configuration handoff | census pending | SUPP | XP-06 |
| FP8 container fix | 290 | FP8 weight-container continuity | census pending | SUPP, PERF | XP-07 |
| skinny-M dispatch | 268 | Skinny GEMM M dispatch, with its kernel kit | the kernels package 0.1.18; census pending | PERF | XP-08 |
| the two source-text transforms | n/a | `CacheDType` widening for MX KV dtypes; an attention registry member | `register_kv_cache_dtype` in `vllm/config/cache.py` | FEAT, as plain diffs | XP-09 |
| the import hooks and class patches | n/a | The binding machinery | replaced by the series itself | RETIRE | nothing |

## Quantization

| Unit | Lines | What it is | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ---------- | ------------------- | ------- | -------- |
| FP8 block weight-only | 100 | Block-wise FP8 W8A16 | `XPUFp8W8A16BlockLinearKernel` (`fp8/xpu.py:309`) | ADOPT + diff | XP-07 |
| MXFP8 weight-only | 124 | MXFP8 W8A16 | `--quantization mxfp8` online shorthand (weights and activations; weight-only by `activation: null`, and the doc's weight-only fallback where no W8A8 kernel exists) with `XPUMxFp8LinearKernel` | ADOPT + diff | XP-10 |
| MXFP4 weight-only | 198 | MXFP4 W4A16, with its kernel kit | `--quantization mxfp4` (the activation dtype follows the linear backend) with `XPUMxFp4LinearKernel` | ADOPT + diff | XP-11 |
| MX KV cache (8 files) with its mode and dtype map and boot gate | 4,793 | MX KV-cache quantization (MXFP8, MXFP4, mixed K8/V4): store, dequantize, native decode | no MX entry for attention KV in `CacheDType` | FEAT | XP-09 |
| MX attention and MXFP8 kernel kits | 426 files | MX attention kernels in the kernels package | the kernels package 0.1.18; census pending | FEAT | XK-01, XK-05 |

## Prefix caching

| Unit | Lines | What it is | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ---------- | ------------------- | ------- | -------- |
| adapter shadow | 5,986 | The LMCache in-process adapter, 90% of it verbatim, with the worker flow rewritten for hybrid models | `lmcache_integration/vllm_v1_adapter.py`; the minimal diff pending | FEAT, re-cut | XP-12 |
| mamba boundary capture | 472 | Boundary-state capture for the recurrent layers | `offloading/store_triggers/boundary.py`, `ssm_conv_transfer_utils.py`; coverage pending | FEAT | XP-13 |
| hybrid snapshot glue | 421 | Hybrid snapshot glue | same | FEAT, MERGE | XP-13 |
| hybrid-memory connector | 358 | The connector for hybrid models | `OffloadingConnector` (`SupportsHMA`); ADOPT where covered | FEAT | XP-13 |
| KV format detector | 220 | KV-format detection for the interleaved pool | census pending | SUPP | XP-14 |
| two-head-size transfer | 191 | The device-to-host transfer for the interleaved pool | census pending | SUPP, MERGE | XP-14 |
| kit utilities | 211 | Integration kit utilities | census pending | MERGE | XP-12 |
| LMCache wheel patches (four) | 221 | XPU platform operations, cache-engine delta, usage gate | the official 0.5.8 XPU wheel; re-diff pending | re-diff | XC-01 |
| adapter graft | 3,615 | A diff to a file no XPU importer reaches | dead | RETIRE | nothing |

## Qwen4

| Unit | Lines | Upstream at the tag | Verdict | Lands as |
| ---- | ----- | ------------------- | ------- | -------- |
| model, model state, MTP, sparse attention, PLE layer, indexer, hyper-connection, its operations (together) | about 7,900 | `vllm/models/qwen4_exp/xpu/` at the tag, the same lineage (similarity 0.68 to 0.80 on the shared files); per-file diff pending | ADOPT + diff | XP-15 |
| expert offload | 2,656 | census pending | FEAT | XP-16 |
| n-gram table host offload (two files) | 388 | `vllm/models/qwen4_exp/xpu/host_staged_embedding.py` and `ngram_embedding.py` exist in the tag; coverage pending | FEAT | XP-17 |
| draft quantization | 564 | `vllm/models/qwen4_exp/xpu/mtp.py`; census pending | PERF | XP-18 |
| telemetry | 782 | `vllm/profiler/` | TOOL | decided at P7 |
| MoE config | 71 | census pending | SUPP, MERGE | XP-15 |

## Wheels and kernels

| Unit | Verdict | Note |
| ---- | ------- | ---- |
| the rebuilt kernels wheel (`0.1.14.1+arc3`, an int64 conv-state fix) | RETIRE | upstream's own fix is in 0.1.18 |
| the skinny GEMM, JM GEMM, and W4A16 GEMM kits | FEAT to XK series | re-cut against the kernels package 0.1.18 (P8) |
| the MX attention and MXFP8 kits | FEAT to XK series | the MX attention lanes |
| the rebuilt LMCache wheel | RETIRE to XC series | the official 0.5.8 XPU wheel plus only what remains needed |
| the rebuilt oneCCL (an FP8-wire allreduce) | RETIRE unless measured | not in the certified posture |
| the SYCL attention kernel (1,329 lines) | RETIRE candidate | superseded by the FA2 route; P3 confirms no importer |

## Not imported

The 127 HPU files, the plugin packaging, the binding machinery, every
diagnostic overlay as product code, the dead graft, and any unit whose gap
upstream closed at the tag.
