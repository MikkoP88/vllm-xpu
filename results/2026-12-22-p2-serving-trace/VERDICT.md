# P2.2 serving-level profiler trace: launch 1 wedged the engine — the tag's default XPU profiler activities start a collector whose graph replay never completes

P2.2 is the serving-level profiler trace on the stock dense graph
posture, the second measurement of P2 after the replay ladder
(`results/2026-12-21-p2-graph-replay/VERDICT.md`). The runner
(`tools/vllm-xpu/run_serving_trace.sh`) boots the stock image's
qwen3.8-27b-fp8 target posture (TP2, MTP k3, kv fp8, the graph) under the
tag's own profiler and runs five profiled sessions — dec1, dec8, dec1s,
prefill8192, prefill32768 — each a reference generation without the
profiler and the same generation under it, the traces read by the
summarizer beside the runner. It owes the P3 analysis its host-side
timeline: step timing, scheduling gaps, the cost of each stage of the
serving loop, per posture.

## Verdict

RED. `RUNNER_SUMMARY ok=14 fail=28`, the runner's rc 143 (the owner's
early close, below). The boot, the boot generation and the first
unprofiled reference are green; the first profiled session never
answered. The engine hung from the profiler's first steps and the API
server declared it dead at 11:02:43Z, four minutes after the profiler
started; the four later sessions and their references then failed on the
dead engine (`n_ok=0`, `code=000`, every trace wait `timeout files=0`),
and the kernel window holds three engine resets. The second posture was
never booted. The measurement this phase owes is not delivered by this
launch; launch 2, on the fix below, delivers it and extends this
directory.

## The root cause, from the bytes

1. The posture carries no `torch_profiler_activities`
   (`results/2026-12-22-p2-serving-trace/launch1/qwen3.8-27b-fp8_tp2_target/posture.txt`:
   `{"profiler":"torch","torch_profiler_dir":"/traces","ignore_frontend":true,"torch_profiler_with_stack":false}`),
   so each worker used the tag's platform default, `"xpu": ("CPU", "XPU")`
   (`vllm/profiler/wrapper.py:706`, applied whenever the config is unset,
   `vllm/profiler/wrapper.py:746`).
2. The XPU activity starts PTI's Level-Zero collector in both workers:
   `SyncActivityProfilerHandler profiler_start` at 10:57:43Z on pids 952 and
   953 (lines 465 and 466 of
   `results/2026-12-22-p2-serving-trace/launch1.serve-log-masked.txt`).
   From the first minute the collector could not read a kernel timestamp
   back: 298 `zeEventQueryKernelTimestamp returned: 1` warnings (the collector's own header (ze_collector.h, line 1323):
   282 stamped 10:57, 9 at 10:59, 8 at 11:00, 1 at 11:01; lines 469 to
   780), and twice its host wait on a graph's completion event gave up at
   the hard-coded limit — `Failed to synchronize completion event … for
   graph …, result: 1. Timeout 250000000 ns` (ze_collector.h, line 3401,
   worker 952, stamped 10:59 and 11:01; lines 771 and 788). An
   instrumented graph replay never completed.
3. The engine's step never returned. The first `sample_tokens` RPC after
   the profiler start timed out at 11:02:43Z (`core.py:1813`, lines 852
   and 854); the API server logged `engine core reported fatal failure`,
   the process tree shut down, and the container exited at
   11:02:47.35Z with `exit=1 oom=false` (the capture's `docker inspect`
   line, line 2 of the serve log file). The runner's dec1 reference had
   answered at 10:57:40Z (`in=63 out=600`) and the profiled dec1 never
   did (`REQUESTS_dec1: FAIL n_ok=0`).
4. The kernel's signature of the hang. At the process's teardown the
   driver reset three engines it could not retire cleanly — a compute
   engine (`engine_class=ccs, guc_id=13`) and a blitter (`bcs, guc_id=17`)
   on `0000:da:00.0`, and a blitter (`bcs, guc_id=22`) on `0000:b1:00.0`
   (`results/2026-12-22-p2-serving-trace/launch1/close/kernel_events.txt`;
   kernel stamp 1461938.14) — and `pf_worker_restart_func [xe] hogged
   CPU` followed 63 s later. The ring holds sixteen earlier resets from
   December 13 to 21 — twelve blitter-class, four compute-class (December
   15 and 16, the predecessor project's legs) — none in this leg's window,
   which the runner counts as exactly its three new lines (`before=34
   after=37`); a compute-engine reset is not new to this host, and what
   this bank adds is the chain that leads to one, read end to end
   (`results/2026-12-22-p2-serving-trace/launch1.kernel-dmesg-dating.txt`).
   The resets are the consequence that proves the hang, not its cause:
   the shutdown began at 11:02:43Z with the RPC timeout, and the resets
   fall at 11:02:47.0Z, inside the exit. Dating note: `dmesg -T` prints
   them at 11:01:53Z, 54 s early; the kernel clock is anchored here on
   the container's own stamps — its interface created at kernel
   1461390.79 for `started=10:53:39.65Z` and removed at 1461938.45 for
   `finished=11:02:47.35Z`.
5. What is not proven: the instruction-level spin site inside the
   collector — which append or query pair never retires. That needs the
   PTI source of the image's build. This bank proves the chain from the
   unset knob to the dead engine, every link read from the leg's bytes.

The upstream read (the first-lookup rule): global vLLM main
(`7ac6bdd52a`, 594 commits past the tag) carries no commit on
`vllm/profiler/`, `vllm/config/profiler.py` or
`docs/contributing/profiling.md` — nothing to adopt; the stock image is
not fixed upstream. The documented knob is the stock fix:
`torch_profiler_activities` (`docs/contributing/profiling.md`, the field at
`vllm/config/profiler.py:81`) takes `["CPU"]`, which records the host side
of the serving loop — what this phase measures — without starting the
device collector. Upstream PTI's #1307 (`41bfb8b`, 2026-11-09) makes the
250 ms limit a knob, `PTI_GRAPH_SYNC_TIMEOUT_MS`, for this error line; the
image's PTI predates it (its collector header carries the constant). The
device-side timeline, where a later phase needs one, is a kernel-level
measurement on the tag's own kernels, not the torch profiler's XPU
activity on this image.

## The fix (the launch-2 runner)

The profiler posture passes `torch_profiler_activities ["CPU"]` (the
knob above, overridable by an environment variable the runner documents), the
posture record prints it, and a new gate reads the collector's own
lines after the battery: `PROFILER_COLLECTOR_<posture>` counts the PTI
error and warning lines and the device events of the summarised traces —
any PTI error line fails, device events under a CPU-only posture fail,
no device events under an XPU posture fail — so this wedge class can
never again pass as a trace timeout. The trace wait ends at once when
the posture's container is not running (`engine-exited files=<n>`): a
dead engine costs one read, not five 600-second waits. No runtime patch:
the image is untouched.

## The leg

| Preflight (UTC) | Commit | Runner sha256 | Twin before it | Result | The red |
| --- | --- | --- | --- | --- | --- |
| 2026-12-22T10:50:34Z | `6c508af99f` | `b2eccf103ef4` | twice over the committed bytes (the tools commit's twin pair) | `RUNNER_SUMMARY ok=14 fail=28`, rc 143 | the five profiled sessions, four references after the first, the kernel window |

The reference engine stopped at 10:52:36Z, the posture's container
started at 10:53:39Z and answered its generation at 10:57:32Z, the
dec1 reference ran 10:57:33Z to 10:57:40Z, the profiler started at
10:57:43Z, the engine died at 11:02:43Z. The runner, with no dead-engine
short-circuit, waited each trace to its 600 s: dec1 to 11:07:44Z, dec8
to 11:17:47Z, dec1s to 11:27:51Z, prefill8192 to 11:37:52Z, prefill32768
to 11:47:49Z
(`results/2026-12-22-p2-serving-trace/launch1/timeline.txt`). The image
is `vllm-xpu:v0.36.0rc1-0a987f57`; the runner's bytes on the host are
the commit's (`results/2026-12-22-p2-serving-trace/launch1/runner_sha256.txt`).

## The early close

Under the owner's pace directive of 2026-12-22 (every wedge captured and
closed as soon as its evidence is complete) the leg was closed through
the runner's own clean path: the evidence was complete at 11:02:47Z and
what remained was about 85 minutes of trace waits on a dead engine. A
TERM to the runner at 11:45:28Z is its exit trap; bash holds a trapped
signal until the foreground command returns, and the trace wait runs in
a command-substitution subshell that does not inherit the trap — so the
subshell (its parent proven to be the runner, both argv the runner's)
was TERMed at 11:47:46Z and the trap fired at 11:47:49Z. The close:
`KERNEL_EVENTS: FAIL window=3 before=34 after=37`, `QUIESCE_CLOSE_OK`,
the restore begun at 11:48:52Z — the reference recipe's 240-second settle
after a restart of the blitter-reset class, its serve launched at
11:52:53Z, `RESTORE_HEALTH_OK` at 11:57:16Z, `RESTORE_KERNEL_EVENTS n=0`,
`RESTORE_GEN_OK`, `RESTORE_FINAL rc=0`
(`results/2026-12-22-p2-serving-trace/launch1/close/restore.log`) — then
`REFERENCE_RESTORED_OK`, `REFERENCE_GENERATION_OK n_ok=1`. The restore
boot is the GPU-health proof for the reset class: no kernel event in
its window.

## The bank

`launch1/` is the leg's tree as the host wrote it, 142 files, every
digest verified against the host's manifest at the fetch
(`host-manifest.md5`, 143 lines with the log), except the three reference
files the fork's banks mask
(`results/REDACTION-2026-12-22-p2-serving-trace.md`). `launch1.log` is
the leg's log. Three captures the runner never wrote sit beside the
tree, never inside it: `launch1.serve-log-masked.txt` is the posture's
serve log — the runner writes a posture's serve log only at the posture's
end, which this posture never reached — read at 11:05Z through `docker
logs` from the exited container, its first line the container's state;
masked at capture (7 rig-form and 6 pool-form lines) and in a second
byte-exact pass for the docker bridge addresses of the API server's
access log (6 gateway, 1 container); 896 lines, its 250 native CR
preserved. `launch1.kernel-dmesg-dating.txt` is the kernel ring's reset
lines with their `dmesg -T` rendering and the raw context around them (48
lines; the capture's container list after them is not banked).
`launch1.wedge-capture-1103.txt` is the wedge state at 11:03:36Z — the
container's shutdown lines, the ring's tail, both devices back at
43 MiB, the engine's memory released — with the device's name masked
twice. Both kernel ring files of the tree are the runner's digests (83
bytes each), banked.

## Next

Launch 2 on the fix: the CPU-only posture, both postures, a fresh boot.
Its bank extends this directory.

## Launch 2 — CPU-only profiler activities, both postures

The launch-2 runner was the fixed CPU-only form of the P2.2 runner, committed
as `93b8a1d4b44e5af391b91f4addaa28b9b794f461` and shipped with its checksum
verified before launch. Preflight was 2026-12-22T14:24:35Z; the image is
`vllm-xpu:v0.36.0rc1-0a987f57` (the engine reports
`v0.36.0rc2.dev10+g0a987f57c`). Both the MTP and non-speculative postures
booted on fresh engines, all request, trace, summary, step and stack checks
were green, and the close restored the reference and completed one real
generation. The final record is `RUNNER_SUMMARY ok=108 fail=2`; the restore
returned 0.

The two red lines are `PROFILER_FLAGS_<posture>-boot: FAIL router=0 enabled=1`
one per posture. They are a runner gate defect, not an engine or profiler
failure: each posture has `PROFILER_COLLECTOR_..._OK` with `pti_error=0` and
`device_traces=0 of 10 activities=CPU`, and the serve logs contain the Rust
frontend's route warning at `rust/src/server/src/routes.rs:302`
(`profiler is enabled in the API server; this should only be used for local
development`, `mode="torch"`). The runner forces `VLLM_USE_RUST_FRONTEND=1`
(`posture.txt`), while the gate searched only the Python frontend's warning
at `vllm/entrypoints/serve/profile/api_router.py:63-68`. The live logs also
record `Frontend selection: frontend=rust mode=forced`. Thus the Python
marker is legitimately absent on this path; the gate's expectation was wrong.

Upstream read: the base tag's Rust route registration emits its own warning
and attaches `/start_profile` and `/stop_profile` at
`rust/src/server/src/routes.rs:301-309`; the Python route has the different
warning quoted above. No runtime change is needed or made. Launch 2 therefore
delivers the CPU-only host-side trace measurement but remains a red gate
record. The next step is a minimal runner/twin correction that accepts both
upstream frontend markers, proven in both directions and green twice before
a fresh measurement leg.

`launch2.log` is the runner's complete verdict log and
`host-manifest-launch2.md5` is the raw fetch manifest. `twin/` carries the four
authoring runs, including the corrected green pair used before this leg. The
launch-2 masks and their byte/CR proofs are recorded in
`results/REDACTION-2026-12-22-p2-serving-trace-launch2.md`.

The bank is byte-faithful: every unmasked file equals its fetched bytes.
Upstream's `markdownlint-cli2` hook runs with `--fix`, and its MD037
expression reads the underscore of `_report_usage_worker` and
`_report_continuous_usage` in the two dec1s trace summaries (four lines each)
as an emphasis marker with a space inside it, so its fix would delete that
space from banked evidence. The bank carries a scoped
`.markdownlint-cli2.jsonc` that disables only MD037 under this directory,
proven both ways on the raw files (eight issues without it, none with it).
The durable fix belongs in the trace-summary generator
(`tools/vllm-xpu/xpu_trace_summary.py`), whose identifier cells become code
spans with the next runner change; no banked byte was edited.

## Launch 3 — the both-frontends flags gate; both postures green

The launch-3 runner is the committed form of the serving-trace tools
(`c5379a8bd062a27bb53cadfa5829cf02d9639dd9`; the leg's own `runner_sha256.txt` equals that commit's runner blob),
shipped with its checksum verified on both ends before the launch. Preflight was
`2026-12-22T22:49:05Z`; the image is `sha256:7cf584bf26ef90493f8abde680e7c446159c6564087779978f5df9f9bd2892dd 2026-12-19T18:41:02.038668893Z 5202665004`. Both the MTP and the
non-speculative posture booted on fresh engines, and every check was green:
`RUNNER_SUMMARY ok=110 fail=0` over 115 log lines. The close restored the
reference and completed one real generation: `KERNEL_EVENTS_OK window=0 before=31 after=31 start=1504341648193 end=1505441694331 reboot=0`, `QUIESCE_CLOSE_OK`,
`REFERENCE_RESTORED_OK`, `REFERENCE_GENERATION_OK n_ok=1`, restore rc=0.

The launch-2 red is closed at its root. Per posture the flags gate reads
`PROFILER_FLAGS_<posture>-boot_OK router=1 enabled=1`: `profiler_census()` counts
both upstream frontends' route warnings, and the live shape is the Rust-only one
the launch-2 gate missed — each posture's `posture.txt` carries
`VLLM_USE_RUST_FRONTEND=1`, each serve log records `Frontend selection:
frontend=rust mode=forced`, and each carries the Rust route registration's
warning (`profiler is enabled in the API server; this should only be used for local development`) once and the Python route's warning zero times. The
collector census is unchanged from launch 2:
`pti_error=0 device_traces=0 of 10 activities=CPU` on both postures — the
CPU-only default, no PTI error, no device trace, as the posture intends.

**qwen3.8-27b-fp8_tp2_target** (boot 222 s; docker_run 2026-12-22T22:52:37Z, booted 2026-12-22T22:56:19Z, stopped 2026-12-22T22:58:45Z); the engine reports `(EngineCore pid=684) INFO 12-22 22:53:40 [core.py:162] Initializing a V1 LLM engine (v0.36.0rc2.dev10+g0a987f57c) with config: model='/models/qwen3.8-27b-fp8', speculative_config=SpeculativeConfig(method='mtp', model='/models/qwen3.8-27b-fp8', num_spec_tokens=3), tokenizer='/models/qwen3.8-27b-fp8', skip_tokenizer_init=False, tokenizer_mode=auto, revision=None, tokenizer_revision=None, trust_remote_code=False, dtype=torch.bfloat16, max_seq_len=262144, download_dir=None, load_format=auto, tensor_parallel_size=2, pipeline_parallel_size=1, data_parallel_size=1, decode_context_parallel_size=1, dcp_comm_backend=ag_rs, disable_custom_all_reduce=True, quantization=fp8, quantization_config=None, enforce_eager=False, aux_output_config=AuxOutputConfig(enable_return_routed_experts=False, compact_layers=False, max_bytes=None, object_key_prefix=None, object_store='mooncake', object_store_extra_config={}), kv_cache_dtype=fp8, device_config=xpu, structured_outputs_config=StructuredOutputsConfig(backend='auto', disable_any_whitespace=False, disable_additional_properties=False, reasoning_parser='qwen3', reasoning_parser_plugin='', enable_in_reasoning=False), observability_config=ObservabilityConfig(show_hidden_metrics_for_version=None, otlp_traces_endpoint=None, collect_detailed_traces=None, per_request_spec_decode_metrics='none', kv_cache_metrics=False, kv_cache_metrics_sample=0.01, custom_histogram_buckets=None, cudagraph_metrics=False, enable_layerwise_nvtx_tracing=False, enable_mfu_metrics=False, enable_mm_processor_stats=False, enable_logging_iteration_details=False, jit_monitor_mode='warn', jit_monitor_verbose=False), seed=0, served_model_name=/models/qwen3.8-27b-fp8, enable_prefix_caching=True, enable_chunked_prefill=True, pooler_config=None, compilation_config={'mode': <CompilationMode.NONE: 0>, 'debug_dump_path': None, 'cache_dir': '', 'compile_cache_save_format': 'binary', 'backend': 'inductor', 'custom_ops': ['+quant_fp8', 'all'], 'ir_enable_torch_wrap': False, 'splitting_ops': [], 'compile_mm_encoder': False, 'cudagraph_mm_encoder': False, 'encoder_cudagraph_token_budgets': [], 'encoder_cudagraph_max_token_budget': 5120, 'encoder_cudagraph_max_vision_items_per_batch': 0, 'encoder_cudagraph_max_frames_per_batch': None, 'cudagraph_decoder_replay': True, 'decoder_replay_cudagraph_capture_sizes': [], 'decoder_replay_trim_threshold': 768, 'compile_sizes': [], 'compile_ranges_endpoints': [2048], 'inductor_compile_config': {'enable_auto_functionalized_v2': False, 'combo_kernels': True, 'benchmark_combo_kernel': True}, 'inductor_passes': {}, 'cudagraph_mode': <CUDAGraphMode.FULL_AND_PIECEWISE: (2, 1)>, 'use_breakable_cudagraph': True, 'cudagraph_num_of_warmups': 1, 'cudagraph_capture_sizes': [1, 2, 3, 4, 5, 6, 8, 10, 12, 14, 16, 20, 24, 28, 32, 36, 40, 44, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120, 128, 136, 144, 152, 160, 168, 176, 184, 192, 200, 208, 216, 224, 232, 240, 248, 256, 272, 288, 304, 320, 336, 352, 368, 384, 400, 416, 432, 448, 464, 480, 496, 512], 'prefill_cudagraph_capture_token_sizes': [1, 2, 4, 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120, 128, 136, 144, 152, 160, 168, 176, 184, 192, 200, 208, 216, 224, 232, 240, 248, 256, 272, 288, 304, 320, 336, 352, 368, 384, 400, 416, 432, 448, 464, 480, 496, 512], 'max_prefill_cudagraph_capture_tokens': 512, 'decode_cudagraph_capture_request_sizes': [1, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50, 52, 54, 56, 58, 60, 62, 64], 'max_decode_cudagraph_capture_requests': 64, 'max_decode_cudagraph_capture_tokens': None, 'cudagraph_copy_inputs': False, 'cudagraph_specialize_lora': True, 'use_inductor_graph_partition': False, 'pass_config': {'fuse_norm_quant': True, 'fuse_act_quant': True, 'fuse_attn_quant': False, 'fuse_allreduce_rms': False, 'enable_qk_norm_rope_fusion': False, 'fuse_rope_kvcache_cat_mla': False, 'fuse_act_padding': False, 'fuse_mla_dual_rms_norm': None, 'fuse_rope_kvcache': None, 'fuse_qk_norm_rope_kvcache': False}, 'max_cudagraph_capture_size': 512, 'dynamic_shapes_config': {'type': <DynamicShapesType.BACKED: 'backed'>, 'evaluate_guards': False, 'assume_32_bit_indexing': False}, 'local_cache_dir': None, 'fast_moe_cold_start': False, 'static_all_moe_layers': []}, kernel_config=KernelConfig(ir_op_priority=IrOpPriorityConfig(rms_norm=['vllm_c', 'native'], fused_add_rms_norm=['vllm_c', 'native'], gelu_and_mul_sparse=['native'], rotary_embedding=['vllm_c', 'native'], rotary_embedding_query_only=['vllm_c', 'native']), enable_flashinfer_autotune=True, enable_flashinfer_mm_encoder_autotune=False, enable_rocm_segmented_attn_autotune=False, enable_rocm_aiter_gemm_warmup=False, enable_cutedsl_warmup=True, enable_jit_warmup=True, deepep_v2_do_expand=False, deepep_v2_do_cpu_sync=False, monokernel=False, amd_kernels=AmdKernelsConfig(enabled=True, serving_transient_gib=None, disabled_routes=[], indexer_max_ctx=0, prefill_warmup=True), moe_backend='auto', step5_attention_backend='native', sparse_indexer_topk_backend='auto', flashinfer_sparse_mla_kernel='auto', linear_backend='auto', linear_backend_per_quant=None, rdna_hybrid_w4a16_prefill_dequant='disable', b12x_moe_uncompressed_scales=False)`.

| Session | Traces | Steps per rank | Period ms per rank | Span ms per rank | Gap ms per rank | Requests ok |
| --- | ---: | --- | --- | --- | --- | ---: |
| dec1 | 2 | 40, 40 | 42.0, 42.0 | 10.9, 10.9 | 31.1, 31.1 | 1 |
| dec1s | 2 | 40, 40 | 44.3, 44.3 | 12.8, 12.4 | 31.5, 31.9 | 1 |
| dec8 | 2 | 40, 40 | 58.3, 58.3 | 12.2, 12.2 | 46.1, 46.1 | 8 |
| prefill32768 | 2 | 6, 6 | 651.0, 651.0 | 184.2, 184.2 | 466.4, 466.4 | 1 |
| prefill8192 | 2 | 6, 6 | 585.4, 585.4 | 153.2, 153.2 | 401.7, 401.6 | 1 |

**qwen3.8-27b-fp8_tp2_target_nospec** (boot 162 s; docker_run 2026-12-22T22:59:47Z, booted 2026-12-22T23:02:29Z, stopped 2026-12-22T23:07:52Z); the engine reports `(EngineCore pid=486) INFO 12-22 23:00:38 [core.py:162] Initializing a V1 LLM engine (v0.36.0rc2.dev10+g0a987f57c) with config: model='/models/qwen3.8-27b-fp8', speculative_config=None, tokenizer='/models/qwen3.8-27b-fp8', skip_tokenizer_init=False, tokenizer_mode=auto, revision=None, tokenizer_revision=None, trust_remote_code=False, dtype=torch.bfloat16, max_seq_len=262144, download_dir=None, load_format=auto, tensor_parallel_size=2, pipeline_parallel_size=1, data_parallel_size=1, decode_context_parallel_size=1, dcp_comm_backend=ag_rs, disable_custom_all_reduce=True, quantization=fp8, quantization_config=None, enforce_eager=False, aux_output_config=AuxOutputConfig(enable_return_routed_experts=False, compact_layers=False, max_bytes=None, object_key_prefix=None, object_store='mooncake', object_store_extra_config={}), kv_cache_dtype=fp8, device_config=xpu, structured_outputs_config=StructuredOutputsConfig(backend='auto', disable_any_whitespace=False, disable_additional_properties=False, reasoning_parser='qwen3', reasoning_parser_plugin='', enable_in_reasoning=False), observability_config=ObservabilityConfig(show_hidden_metrics_for_version=None, otlp_traces_endpoint=None, collect_detailed_traces=None, per_request_spec_decode_metrics='none', kv_cache_metrics=False, kv_cache_metrics_sample=0.01, custom_histogram_buckets=None, cudagraph_metrics=False, enable_layerwise_nvtx_tracing=False, enable_mfu_metrics=False, enable_mm_processor_stats=False, enable_logging_iteration_details=False, jit_monitor_mode='warn', jit_monitor_verbose=False), seed=0, served_model_name=/models/qwen3.8-27b-fp8, enable_prefix_caching=True, enable_chunked_prefill=True, pooler_config=None, compilation_config={'mode': <CompilationMode.NONE: 0>, 'debug_dump_path': None, 'cache_dir': '', 'compile_cache_save_format': 'binary', 'backend': 'inductor', 'custom_ops': ['+quant_fp8', 'all'], 'ir_enable_torch_wrap': False, 'splitting_ops': [], 'compile_mm_encoder': False, 'cudagraph_mm_encoder': False, 'encoder_cudagraph_token_budgets': [], 'encoder_cudagraph_max_token_budget': 5120, 'encoder_cudagraph_max_vision_items_per_batch': 0, 'encoder_cudagraph_max_frames_per_batch': None, 'cudagraph_decoder_replay': True, 'decoder_replay_cudagraph_capture_sizes': [], 'decoder_replay_trim_threshold': 768, 'compile_sizes': [], 'compile_ranges_endpoints': [2048], 'inductor_compile_config': {'enable_auto_functionalized_v2': False, 'combo_kernels': True, 'benchmark_combo_kernel': True}, 'inductor_passes': {}, 'cudagraph_mode': <CUDAGraphMode.FULL_AND_PIECEWISE: (2, 1)>, 'use_breakable_cudagraph': True, 'cudagraph_num_of_warmups': 1, 'cudagraph_capture_sizes': [1, 2, 4, 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120, 128], 'prefill_cudagraph_capture_token_sizes': [1, 2, 4, 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120, 128], 'max_prefill_cudagraph_capture_tokens': 128, 'decode_cudagraph_capture_request_sizes': [1, 2, 4, 8, 16, 24, 32, 40, 48, 56, 64], 'max_decode_cudagraph_capture_requests': 64, 'max_decode_cudagraph_capture_tokens': None, 'cudagraph_copy_inputs': False, 'cudagraph_specialize_lora': True, 'use_inductor_graph_partition': False, 'pass_config': {'fuse_norm_quant': True, 'fuse_act_quant': True, 'fuse_attn_quant': False, 'fuse_allreduce_rms': False, 'enable_qk_norm_rope_fusion': False, 'fuse_rope_kvcache_cat_mla': False, 'fuse_act_padding': False, 'fuse_mla_dual_rms_norm': None, 'fuse_rope_kvcache': None, 'fuse_qk_norm_rope_kvcache': False}, 'max_cudagraph_capture_size': 128, 'dynamic_shapes_config': {'type': <DynamicShapesType.BACKED: 'backed'>, 'evaluate_guards': False, 'assume_32_bit_indexing': False}, 'local_cache_dir': None, 'fast_moe_cold_start': False, 'static_all_moe_layers': []}, kernel_config=KernelConfig(ir_op_priority=IrOpPriorityConfig(rms_norm=['vllm_c', 'native'], fused_add_rms_norm=['vllm_c', 'native'], gelu_and_mul_sparse=['native'], rotary_embedding=['vllm_c', 'native'], rotary_embedding_query_only=['vllm_c', 'native']), enable_flashinfer_autotune=True, enable_flashinfer_mm_encoder_autotune=False, enable_rocm_segmented_attn_autotune=False, enable_rocm_aiter_gemm_warmup=False, enable_cutedsl_warmup=True, enable_jit_warmup=True, deepep_v2_do_expand=False, deepep_v2_do_cpu_sync=False, monokernel=False, amd_kernels=AmdKernelsConfig(enabled=True, serving_transient_gib=None, disabled_routes=[], indexer_max_ctx=0, prefill_warmup=True), moe_backend='auto', step5_attention_backend='native', sparse_indexer_topk_backend='auto', flashinfer_sparse_mla_kernel='auto', linear_backend='auto', linear_backend_per_quant=None, rdna_hybrid_w4a16_prefill_dequant='disable', b12x_moe_uncompressed_scales=False)`.

| Session | Traces | Steps per rank | Period ms per rank | Span ms per rank | Gap ms per rank | Requests ok |
| --- | ---: | --- | --- | --- | --- | ---: |
| dec1 | 2 | 40, 40 | 30.4, 30.4 | 28.8, 28.8 | 1.7, 1.6 | 1 |
| dec1s | 2 | 40, 40 | 32.1, 32.1 | 29.5, 29.6 | 2.6, 2.4 | 1 |
| dec8 | 2 | 40, 40 | 34.4, 34.4 | 32.6, 32.5 | 1.8, 1.9 | 8 |
| prefill32768 | 2 | 6, 6 | 639.2, 639.2 | 183.6, 183.6 | 455.4, 455.3 | 1 |
| prefill8192 | 2 | 6, 6 | 576.3, 576.3 | 152.7, 152.7 | 393.1, 393.1 | 1 |

The summarizer's identifier cells are code spans on the rig's own output:
the 20 launch-3 trace summaries pass markdownlint with the
repository configuration alone (0 issues), while the launch-2 dec1s summaries
of both postures and both ranks — the control, run in the same scratch repo
with the same configuration — still report 8 MD037 issues, four in each
rank-0 summary (the rank that reports usage; the rank-1 summaries carry no
usage identifier and are clean). The dec1s rank-0 summary of each launch-3
posture carries the two `_report_` identifiers as code spans in both name
tables (8 cells; the unquoted trigger form 0 times); the
launch-2 bytes are unchanged.

Upstream read (law 14): both warning literals are the base tag's own
(`vllm/entrypoints/serve/profile/api_router.py:63-68` and
`rust/src/server/src/routes.rs:301-309`); no runtime change is made. Launch 3 is
the green record of the CPU-only serving trace; the step tables above are the
registry's P2.2 reference numbers for this posture.
