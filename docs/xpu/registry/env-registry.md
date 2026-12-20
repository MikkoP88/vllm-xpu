# Environment variable registry

Every environment variable the fork adds, reuses, or refuses, in one place.
A variable that is not here does not exist for the fork: an unlisted variable
in a launch script fails review ([rules.md](../rules.md) L7). The rules that
govern names are in [naming.md](../naming.md).

A user-facing knob is an engine argument first. A variable exists only for
behavior a config field cannot express, is named `VLLM_XPU_<THING>`, and is
declared at both of `vllm/envs.py`'s sites: a typed constant in the
`if TYPE_CHECKING:` block and the `environment_variables` entry.

## Variables the fork adds

None yet. A phase that proves it needs one adds a row here in the same
change, with the upstream read that shows no config field covers it.

| Name | Default | Declared at | Semantics | Evidence | Predecessor name |
| ---- | ------- | ----------- | --------- | -------- | ---------------- |

## Upstream variables the fork reuses verbatim

Read from `vllm/envs.py` at the base tag.

| Name | Default | Meaning |
| ---- | ------- | ------- |
| `VLLM_XPU_PP_MICROBATCH` | `1` | Pipeline-parallel decode microbatching on XPU; `0` disables it |
| `VLLM_XPU_SUPPORT_FP8_QUERY` | unset (`None`) | Whether XPU attention takes an FP8 query; when unset, on for Xe3p only (`XPUPlatformBase.support_fp8_query`, `vllm/platforms/xpu.py`) |
| `VLLM_XPU_USE_SAMPLER_KERNEL` | `1` | Fused XPU top-p/top-k sampling kernel; `0` disables it |
| `VLLM_XPU_INC_WNA16_BACKEND` | `auto` (one of `auto`, `ark`, `w4a16`, `w4a8`) | Kernel backend for INC weight-only intN linear layers on XPU |
| `VLLM_LOGGING_LEVEL` | `INFO` | Python log level of every vLLM logger; the diagnostics' switch |
| `VLLM_USE_BREAKABLE_CUDAGRAPH` | unset: on by default for the Qwen3.5 family and the Qwen4 architectures on XPU (`vllm/config/vllm.py:192-194`, `:977-1001`) | The breakable XPU graph; `0` opts out and `1` forces it on. The fork's postures leave it unset, and a graph-off posture is the engine argument (`--enforce-eager`, or `cudagraph_mode` `NONE`), never the variable |
| `VLLM_USE_RUST_FRONTEND` | `False` (`vllm/envs.py:187`); automatic on `main` (line 189 there) | Selects the Rust serve frontend (`vllm/entrypoints/cli/serve.py:80-82`), never the engine. Upstream's Qwen3.8-27B recipe sets it to `1`; the fork keeps it in the recipe posture, as published, and leaves it unset in its own postures |

A variable upstream had at an older tag and removed is not revived:
`VLLM_XPU_ENABLE_XPU_GRAPH` (present at v0.30.0) is gone; graphs are
selected through `--compilation-config '{"cudagraph_mode": ...}'`, the
breakable switch above, or `--enforce-eager`. The stock graph posture is
censused in the ledger ([alignment-ledger.md](alignment-ledger.md#the-stock-posture-at-the-tag)).

## Predecessor variables and their disposition

The predecessor declared 22 variables in its `envs.py` and read more inline.
None enters the fork under its old name; the third column is the upstream
mechanism that replaces it, and the phase that proves the replacement is the
evidence.

| Predecessor variable | What it did | Replaced by | Phase |
| -------------------- | ----------- | ----------- | ----- |
| `ARC_MXFP8_MODE` | MXFP8 weight-only mode (`w8a16`) | `--quantization mxfp8` with `--quantization-config`; an omitted activation is the scheme's default, `activation: null` requests weight-only (`vllm/config/quantization.py:116`) | P5 |
| `ARC_MXFP4_MODE` | MXFP4 weight-only mode (`w4a16`) | `--quantization mxfp4`; the activation dtype follows `--linear-backend` (`docs/features/quantization/online.md`) | P5 |
| `VLLM_ARC_FP8_W8A16_DISABLE` | Disable the FP8 weight-only linear | kernel selection through each kernel's own implementation checks | P5 |
| `VLLM_ARC_WARMUP_DISABLE` | Skip the boot warmup | the warmup framework (`vllm/model_executor/warmup/`); a measurement toggles warmup locally, never as a product knob | P3 |
| `VLLM_ARC_GRAPH_EXEC_DB` | Double-buffer the captured graph execution | `cudagraph_mode` and the XPU model runner | P2 |
| `VLLM_COMPACT_GDN`, `VLLM_ARC_COMPACT_GDN` | Compact graph capture for the hybrid model: the recurrent-state layout the predecessor's model runner auto-detected and set at init; the second name is its dead twin, dropped at the predecessor's own audit and kept as a comment | the model runner's capture | P2 |
| `VLLM_ARC_XG_COMPACT` | Guided JSON compiled without whitespace: a serve-line knob that appends `--structured-outputs-config` with backend `xgrammar` and `disable_any_whitespace` (consumed host-side only, no platform code) | upstream's own surface at the tag: `backend` (`vllm/config/structured_outputs.py:17`) and `disable_any_whitespace` (`vllm/config/structured_outputs.py:22`); `xgrammar == 0.2.9` is pinned (`requirements/common.txt:32`) and installed in the stock image | P0.3 (D-22): the guided-output lane boots a third container per posture with this serve-line configuration and judges each answer from its bytes (`tools/vllm-xpu/run_battery.sh`) |
| `VLLM_ARC_GDN_FASTPATH_DISABLE` | Disable the GDN metadata fast path | the model runner's metadata path | P4 |
| `VLLM_ARC_R35_TAIL_SPLIT`, `VLLM_ARC_TQ_MQ_SPLITS`, `VLLM_ARC_TQ_SPEC_FIX` | Scheduler tail split; spec-decode attention splits; spec-decode fix | `vllm/v1/core/sched/`, upstream's XPU MTP fixes | P4 |
| `VLLM_ARC_TQ_VERIFY_MODE` | Speculative verify mode | a test, not a knob | P4 |
| `VLLM_ARC_LOOKUP_ELIDE`, `VLLM_ARC_LOOKUP_MEMO` | Attention and MTP lookup elision and memoization | the attention and MTP paths | P2 |
| `VLLM_ARC_GMU_RELAX` | Relax the memory-utilization headroom | `--gpu-memory-utilization` and the platform's headroom | P2 |
| `VLLM_ARC_YIELD_TOKENS`, `VLLM_ARC_ASYNC` | Scheduler yield and async output | the scheduler's async output path | P2 |
| `VLLM_ARC_LMC_ASYNC_STORE`, `VLLM_ARC_LMC_EVSYNC`, `VLLM_ARC_LMC_HMA`, `VLLM_ARC_LMC_MAMBA_SNAP`, `VLLM_ARC_LMC_MX_GATE`, `VLLM_ARC_LMC_TORCH_KV`, `VLLM_ARC_LMC_KVTAG` | LMCache store, eviction sync, hybrid memory allocator, mamba snapshot, MX gate, torch KV transfer, KV tag | `--kv-transfer-config` (`kv_connector`, `kv_connector_extra_config`), `LMCacheConnectorV1`, `OffloadingConnector`; a setting that survives becomes a `kv_connector_extra_config` key with an upstream-style name | P6 |
| `LMC_BOUNDARY_KEEP`, `LMC_BOUNDARY_CAP` (inline) | Mamba boundary capture registry limits | the boundary store trigger of `OffloadingConnector` | P6 |
| `ARC_SKINNY_M` | Skinny-M GEMM dispatch | the linear kernel wrappers | P8 |
| `ARC_TRACE_FLIP`, `ARC_STEP_TRACE`, `ARC_STEP_TRACE_FILE`, `ARC_AR_TRACE`, `ARC_AR_TRACE_FILE`, `ARC_SNAP_PROBE`, `ARC_MXKV_*` (about 27 debug knobs), `ARC_LMC`, `ARC_LMC_MX_*`, `ARC_GRAPH_*`, `ARC_FP8_CONT`, `ARC_PLE_CACHE_GB`, `ARC_INDEXER_KV_DTYPE`, `ARC_DENSE_FA_ESIMD_SO` | Traces, probes, and dumps | `vllm/profiler/`, the torch profiler, `VLLM_LOGGING_LEVEL`; whatever remains is tooling under `tools/vllm-xpu/` with the `VLLM_TEST_XPU_` prefix, never product code | P1 onward |

## Tooling variables

Validation runners may read variables of their own, named
`VLLM_TEST_XPU_<THING>`: upstream's test-time family is `VLLM_TEST_<THING>`
(`VLLM_TEST_DEVICE`, set to `xpu` by every Intel job; `VLLM_TEST_COMMANDS`,
the command list a job passes into the image; `VLLM_TEST_MODEL`), and the
`VLLM_TEST_XPU_` prefix has no upstream variable at the tag or on `main`.
They are documented in the runner's header and are never read by anything
under `vllm/`.

| Name | Read by | Meaning |
| ---- | ------- | ------- |
| `VLLM_TEST_XPU_HOST` | the runners that drive the hardware host | The host to reach, as `user@host`; never a default and never written into a tracked file |
| `VLLM_TEST_XPU_IMAGE`, `VLLM_TEST_XPU_OUT`, `VLLM_TEST_XPU_REFERENCE_CONTAINER`, `VLLM_TEST_XPU_REFERENCE_MODEL`, `VLLM_TEST_XPU_RESTORE` | the build-spike runner (`tools/vllm-xpu/run_boot_generate.sh`) | Required, no default: the image under test, the leg directory (absent or empty), the reference engine's container, the model id its `/v1/models` names, and the host's clean restore command; the twin sets them to stubs |
| `VLLM_TEST_XPU_POSTURES`, `VLLM_TEST_XPU_PORT`, `VLLM_TEST_XPU_MODEL_ROOT`, `VLLM_TEST_XPU_CHAIN`, `VLLM_TEST_XPU_BOOT_TIMEOUT`, `VLLM_TEST_XPU_POLL_INTERVAL`, `VLLM_TEST_XPU_QUIESCE_TIMEOUT`, `VLLM_TEST_XPU_MEM_FREE_MIB`, `VLLM_TEST_XPU_SETTLE`, `VLLM_TEST_XPU_SETTLE_KILL`, `VLLM_TEST_XPU_GEN_TIMEOUT`, `VLLM_TEST_XPU_PROBE_TIMEOUT`, `VLLM_TEST_XPU_PROBE_SIZES_MIB`, `VLLM_TEST_XPU_PROBE_ITERS` | the build-spike runner | Optional; each default is defined in the runner's header (every posture in table order, port 8000, `/models`, a restore chain, 1800 s to boot, 5 s polls, 120 s to quiesce, 2000 MiB free, 60 s and 240 s settles, 300 s per generation, 600 s for the probe, the ladder `1 4 16 20 24 32 64 128` MiB, 20 timed allreduces) |
| `VLLM_TEST_XPU_IMAGE`, `VLLM_TEST_XPU_OUT`, `VLLM_TEST_XPU_REFERENCE_CONTAINER`, `VLLM_TEST_XPU_REFERENCE_MODEL`, `VLLM_TEST_XPU_RESTORE` | the stock-baseline runner (`tools/vllm-xpu/run_battery.sh`) | Required, no default, the same five meanings; the twin sets them to stubs |
| `VLLM_TEST_XPU_POSTURES`, `VLLM_TEST_XPU_PORT`, `VLLM_TEST_XPU_MODEL_ROOT`, `VLLM_TEST_XPU_CHAIN`, `VLLM_TEST_XPU_BOOT_TIMEOUT`, `VLLM_TEST_XPU_POLL_INTERVAL`, `VLLM_TEST_XPU_QUIESCE_TIMEOUT`, `VLLM_TEST_XPU_MEM_FREE_MIB`, `VLLM_TEST_XPU_SETTLE`, `VLLM_TEST_XPU_SETTLE_KILL`, `VLLM_TEST_XPU_GEN_TIMEOUT`, `VLLM_TEST_XPU_RUNS`, `VLLM_TEST_XPU_BENCH_TIMEOUT` | the stock-baseline runner | Optional; each default is defined in the runner's header (every posture in table order, port 8000, `/models`, a restore chain, 1800 s to boot, 5 s polls, 120 s to quiesce, 2000 MiB free, 60 s and 240 s settles, 300 s per generation, 2 runs per rate cell, 1800 s per run of the benchmark client); the probe ladder leaves with the probe |
