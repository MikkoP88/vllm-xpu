# Trace prefill32768_rank1.1797980827978418016.pt.trace.json.gz

Events: 83606 total, 83594 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 4090.4 |
| cpu_op | 82513 | 1423.4 |
| user_annotation | 1080 | 1237.5 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 4090.4 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 6 | 1101.8 |
| cpu_op | `vllm::reduce_scatter` | 768 | 154.2 |
| cpu_op | `record_param_comms` | 1074 | 143.2 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 2016 | 122.9 |
| cpu_op | `c10d::_reduce_scatter_base_` | 768 | 100.9 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 288 | 94.3 |
| cpu_op | `vllm::all_gather` | 300 | 87.0 |
| user_annotation | `xccl:_reduce_scatter_base` | 768 | 78.9 |
| cpu_op | `_xpu_C::gdn_attention` | 288 | 73.8 |
| cpu_op | `c10d::_allgather_base_` | 300 | 63.6 |
| cpu_op | `vllm::fla_rms_norm_gated` | 288 | 62.4 |
| user_annotation | `xccl:_all_gather_base` | 300 | 55.4 |
| cpu_op | `aten::zeros` | 2612 | 44.6 |
| cpu_op | `aten::zero_` | 2618 | 33.7 |
| cpu_op | `aten::copy_` | 2124 | 33.0 |
| cpu_op | `aten::fill_` | 2644 | 31.8 |
| cpu_op | `aten::linear` | 294 | 29.4 |
| cpu_op | `aten::matmul` | 294 | 27.3 |
| cpu_op | `vllm::xpu_fused_add_gemma_rms_norm` | 768 | 27.3 |

## Totals

- mean_period_us: 639215.1
- median_period_us: 787226.0
- min_period_us: 189446.5
- max_period_us: 821796.5
- mean_span_us: 183627.2
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 455324.9
- max_gap_us: 638966.6
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123797686354.7 | 187462.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 1983.9 |
| 2 | 7123797875801.2 | 183344.4 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 408283.0 |
| 3 | 7123798467428.7 | 182712.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 604513.7 |
| 4 | 7123799254654.7 | 183101.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 622877.4 |
| 5 | 7123800060633.6 | 182829.9 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 638966.6 |
| 6 | 7123800882430.2 | 182312.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 4090.4 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 6 | 1101.8 |
| cpu_op | `vllm::reduce_scatter` | 768 | 154.2 |
| cpu_op | `record_param_comms` | 1074 | 143.2 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 2016 | 122.9 |
| cpu_op | `c10d::_reduce_scatter_base_` | 768 | 100.9 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 288 | 94.3 |
| cpu_op | `vllm::all_gather` | 300 | 87.0 |
| user_annotation | `xccl:_reduce_scatter_base` | 768 | 78.9 |
| cpu_op | `_xpu_C::gdn_attention` | 288 | 73.8 |
| cpu_op | `c10d::_allgather_base_` | 300 | 63.6 |
| cpu_op | `vllm::fla_rms_norm_gated` | 288 | 62.4 |
| user_annotation | `xccl:_all_gather_base` | 300 | 55.4 |
| cpu_op | `aten::zeros` | 2612 | 44.6 |
| cpu_op | `aten::zero_` | 2618 | 33.7 |
| cpu_op | `aten::copy_` | 2124 | 33.0 |
| cpu_op | `aten::fill_` | 2644 | 31.8 |
| cpu_op | `aten::linear` | 294 | 29.4 |
| cpu_op | `aten::matmul` | 294 | 27.3 |
| cpu_op | `vllm::xpu_fused_add_gemma_rms_norm` | 768 | 27.3 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
