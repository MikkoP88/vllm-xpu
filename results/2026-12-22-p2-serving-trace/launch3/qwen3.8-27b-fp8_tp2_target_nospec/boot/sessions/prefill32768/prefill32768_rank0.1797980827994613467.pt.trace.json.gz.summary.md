# Trace prefill32768_rank0.1797980827994613467.pt.trace.json.gz

Events: 83606 total, 83594 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 4090.4 |
| cpu_op | 82513 | 1394.7 |
| user_annotation | 1080 | 1224.4 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 4090.4 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 6 | 1101.6 |
| cpu_op | `vllm::reduce_scatter` | 768 | 154.0 |
| cpu_op | `record_param_comms` | 1074 | 130.5 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 2016 | 125.1 |
| cpu_op | `c10d::_reduce_scatter_base_` | 768 | 100.7 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 288 | 95.4 |
| user_annotation | `xccl:_reduce_scatter_base` | 768 | 78.4 |
| cpu_op | `vllm::all_gather` | 300 | 75.0 |
| cpu_op | `_xpu_C::gdn_attention` | 288 | 73.8 |
| cpu_op | `vllm::fla_rms_norm_gated` | 288 | 63.1 |
| cpu_op | `c10d::_allgather_base_` | 300 | 51.5 |
| cpu_op | `aten::zeros` | 2612 | 45.1 |
| user_annotation | `xccl:_all_gather_base` | 300 | 43.2 |
| cpu_op | `aten::zero_` | 2618 | 34.0 |
| cpu_op | `aten::copy_` | 2124 | 33.5 |
| cpu_op | `aten::fill_` | 2644 | 32.2 |
| cpu_op | `aten::linear` | 294 | 30.0 |
| cpu_op | `aten::matmul` | 294 | 27.9 |
| cpu_op | `vllm::xpu_fused_add_gemma_rms_norm` | 768 | 27.6 |

## Totals

- mean_period_us: 639216.8
- median_period_us: 787226.4
- min_period_us: 189614.8
- max_period_us: 821792.1
- mean_span_us: 183598.3
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 455360.5
- max_gap_us: 638972.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123797686352.4 | 187469.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 2145.7 |
| 2 | 7123797875967.3 | 183189.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 408283.8 |
| 3 | 7123798467440.7 | 182707.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 604519.1 |
| 4 | 7123799254667.1 | 183096.4 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 622880.9 |
| 5 | 7123800060644.4 | 182819.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 638972.9 |
| 6 | 7123800882436.5 | 182308.4 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 4090.4 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 6 | 1101.6 |
| cpu_op | `vllm::reduce_scatter` | 768 | 154.0 |
| cpu_op | `record_param_comms` | 1074 | 130.5 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 2016 | 125.1 |
| cpu_op | `c10d::_reduce_scatter_base_` | 768 | 100.7 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 288 | 95.4 |
| user_annotation | `xccl:_reduce_scatter_base` | 768 | 78.4 |
| cpu_op | `vllm::all_gather` | 300 | 75.0 |
| cpu_op | `_xpu_C::gdn_attention` | 288 | 73.8 |
| cpu_op | `vllm::fla_rms_norm_gated` | 288 | 63.1 |
| cpu_op | `c10d::_allgather_base_` | 300 | 51.5 |
| cpu_op | `aten::zeros` | 2612 | 45.1 |
| user_annotation | `xccl:_all_gather_base` | 300 | 43.2 |
| cpu_op | `aten::zero_` | 2618 | 34.0 |
| cpu_op | `aten::copy_` | 2124 | 33.5 |
| cpu_op | `aten::fill_` | 2644 | 32.2 |
| cpu_op | `aten::linear` | 294 | 30.0 |
| cpu_op | `aten::matmul` | 294 | 27.9 |
| cpu_op | `vllm::xpu_fused_add_gemma_rms_norm` | 768 | 27.6 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
