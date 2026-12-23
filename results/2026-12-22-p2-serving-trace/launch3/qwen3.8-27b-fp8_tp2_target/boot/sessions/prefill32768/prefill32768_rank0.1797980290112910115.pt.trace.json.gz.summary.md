# Trace prefill32768_rank0.1797980290112910115.pt.trace.json.gz

Events: 85356 total, 85344 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 4184.8 |
| cpu_op | 84239 | 1442.4 |
| user_annotation | 1104 | 1235.0 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 4184.8 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 6 | 1105.1 |
| cpu_op | `vllm::reduce_scatter` | 768 | 155.6 |
| cpu_op | `record_param_comms` | 1098 | 138.3 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 2040 | 125.9 |
| cpu_op | `c10d::_reduce_scatter_base_` | 768 | 102.4 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 288 | 95.3 |
| user_annotation | `xccl:_reduce_scatter_base` | 768 | 79.6 |
| cpu_op | `vllm::all_gather` | 306 | 78.4 |
| cpu_op | `_xpu_C::gdn_attention` | 288 | 74.3 |
| cpu_op | `vllm::fla_rms_norm_gated` | 288 | 63.7 |
| cpu_op | `c10d::_allgather_base_` | 306 | 54.3 |
| user_annotation | `xccl:_all_gather_base` | 306 | 45.5 |
| cpu_op | `aten::zeros` | 2618 | 45.2 |
| cpu_op | `aten::copy_` | 2196 | 34.8 |
| cpu_op | `aten::zero_` | 2625 | 34.3 |
| cpu_op | `aten::fill_` | 2681 | 32.8 |
| cpu_op | `aten::linear` | 300 | 31.0 |
| cpu_op | `aten::matmul` | 300 | 29.0 |
| cpu_op | `aten::mm` | 300 | 28.5 |

## Totals

- mean_period_us: 651038.3
- median_period_us: 810751.4
- min_period_us: 195935.1
- max_period_us: 841566.8
- mean_span_us: 184179.7
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 466400.5
- max_gap_us: 659489.8
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123259763072.9 | 189299.9 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 6635.2 |
| 2 | 7123259959008.0 | 183254.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 398645.0 |
| 3 | 7123260540907.3 | 184636.8 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 626114.5 |
| 4 | 7123261351658.6 | 183921.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 641117.9 |
| 5 | 7123262176697.8 | 182077.0 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 659489.8 |
| 6 | 7123263018264.6 | 181889.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 4184.8 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 6 | 1105.1 |
| cpu_op | `vllm::reduce_scatter` | 768 | 155.6 |
| cpu_op | `record_param_comms` | 1098 | 138.3 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 2040 | 125.9 |
| cpu_op | `c10d::_reduce_scatter_base_` | 768 | 102.4 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 288 | 95.3 |
| user_annotation | `xccl:_reduce_scatter_base` | 768 | 79.6 |
| cpu_op | `vllm::all_gather` | 306 | 78.4 |
| cpu_op | `_xpu_C::gdn_attention` | 288 | 74.3 |
| cpu_op | `vllm::fla_rms_norm_gated` | 288 | 63.7 |
| cpu_op | `c10d::_allgather_base_` | 306 | 54.3 |
| user_annotation | `xccl:_all_gather_base` | 306 | 45.5 |
| cpu_op | `aten::zeros` | 2618 | 45.2 |
| cpu_op | `aten::copy_` | 2196 | 34.8 |
| cpu_op | `aten::zero_` | 2625 | 34.3 |
| cpu_op | `aten::fill_` | 2681 | 32.8 |
| cpu_op | `aten::linear` | 300 | 31.0 |
| cpu_op | `aten::matmul` | 300 | 29.0 |
| cpu_op | `aten::mm` | 300 | 28.5 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
