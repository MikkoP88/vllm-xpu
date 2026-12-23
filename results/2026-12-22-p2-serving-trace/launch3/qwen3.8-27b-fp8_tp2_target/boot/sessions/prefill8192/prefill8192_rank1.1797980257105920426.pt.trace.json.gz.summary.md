# Trace prefill8192_rank1.1797980257105920426.pt.trace.json.gz

Events: 72062 total, 72050 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 3816.3 |
| cpu_op | 71128 | 1236.5 |
| user_annotation | 921 | 1042.4 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 3816.3 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 4 | 732.4 |
| user_annotation | `execute_context_1(1792)_generation_0(0)` | 1 | 186.5 |
| cpu_op | `record_param_comms` | 915 | 129.9 |
| cpu_op | `vllm::reduce_scatter` | 640 | 125.6 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 1700 | 102.3 |
| cpu_op | `c10d::_reduce_scatter_base_` | 640 | 82.4 |
| cpu_op | `vllm::all_gather` | 255 | 81.5 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 240 | 80.8 |
| user_annotation | `xccl:_reduce_scatter_base` | 640 | 63.9 |
| cpu_op | `c10d::_allgather_base_` | 255 | 61.5 |
| cpu_op | `_xpu_C::gdn_attention` | 240 | 60.8 |
| user_annotation | `xccl:_all_gather_base` | 255 | 54.5 |
| cpu_op | `vllm::fla_rms_norm_gated` | 240 | 51.8 |
| cpu_op | `aten::zeros` | 2182 | 37.1 |
| cpu_op | `aten::copy_` | 1962 | 30.2 |
| cpu_op | `aten::zero_` | 2188 | 28.0 |
| cpu_op | `aten::fill_` | 2244 | 26.9 |
| cpu_op | `aten::linear` | 250 | 24.7 |
| cpu_op | `aten::matmul` | 250 | 23.1 |

## Totals

- mean_period_us: 585414.3
- median_period_us: 723226.1
- min_period_us: 194440.5
- max_period_us: 758115.6
- mean_span_us: 153179.1
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 401630.9
- max_gap_us: 571621.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123227095756.6 | 187808.5 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 6632.0 |
| 2 | 7123227290197.1 | 182284.0 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 328936.0 |
| 3 | 7123227801417.0 | 181190.7 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 542035.4 |
| 4 | 7123228524643.1 | 181140.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 558929.1 |
| 5 | 7123229264712.3 | 186493.7 | 1 | 1792 | 0 | 0 | 0 | 0 | 0.0 | 571621.9 |
| 6 | 7123230022827.9 | 157.8 | 0 | 0 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 3816.3 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 4 | 732.4 |
| user_annotation | `execute_context_1(1792)_generation_0(0)` | 1 | 186.5 |
| cpu_op | `record_param_comms` | 915 | 129.9 |
| cpu_op | `vllm::reduce_scatter` | 640 | 125.6 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 1700 | 102.3 |
| cpu_op | `c10d::_reduce_scatter_base_` | 640 | 82.4 |
| cpu_op | `vllm::all_gather` | 255 | 81.5 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 240 | 80.8 |
| user_annotation | `xccl:_reduce_scatter_base` | 640 | 63.9 |
| cpu_op | `c10d::_allgather_base_` | 255 | 61.5 |
| cpu_op | `_xpu_C::gdn_attention` | 240 | 60.8 |
| user_annotation | `xccl:_all_gather_base` | 255 | 54.5 |
| cpu_op | `vllm::fla_rms_norm_gated` | 240 | 51.8 |
| cpu_op | `aten::zeros` | 2182 | 37.1 |
| cpu_op | `aten::copy_` | 1962 | 30.2 |
| cpu_op | `aten::zero_` | 2188 | 28.0 |
| cpu_op | `aten::fill_` | 2244 | 26.9 |
| cpu_op | `aten::linear` | 250 | 24.7 |
| cpu_op | `aten::matmul` | 250 | 23.1 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
