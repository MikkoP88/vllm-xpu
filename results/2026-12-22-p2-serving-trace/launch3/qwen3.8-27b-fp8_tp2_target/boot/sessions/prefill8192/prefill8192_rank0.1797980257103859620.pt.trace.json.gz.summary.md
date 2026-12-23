# Trace prefill8192_rank0.1797980257103859620.pt.trace.json.gz

Events: 72062 total, 72050 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 3816.2 |
| cpu_op | 71128 | 1201.7 |
| user_annotation | 921 | 1025.4 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 3816.2 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 4 | 732.3 |
| user_annotation | `execute_context_1(1792)_generation_0(0)` | 1 | 186.5 |
| cpu_op | `vllm::reduce_scatter` | 640 | 128.9 |
| cpu_op | `record_param_comms` | 915 | 113.4 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 1700 | 104.7 |
| cpu_op | `c10d::_reduce_scatter_base_` | 640 | 84.6 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 240 | 81.8 |
| user_annotation | `xccl:_reduce_scatter_base` | 640 | 65.8 |
| cpu_op | `vllm::all_gather` | 255 | 64.4 |
| cpu_op | `_xpu_C::gdn_attention` | 240 | 61.5 |
| cpu_op | `vllm::fla_rms_norm_gated` | 240 | 52.9 |
| cpu_op | `c10d::_allgather_base_` | 255 | 44.4 |
| cpu_op | `aten::zeros` | 2182 | 37.6 |
| user_annotation | `xccl:_all_gather_base` | 255 | 37.2 |
| cpu_op | `aten::copy_` | 1962 | 30.4 |
| cpu_op | `aten::zero_` | 2188 | 28.5 |
| cpu_op | `aten::fill_` | 2244 | 27.4 |
| cpu_op | `aten::linear` | 250 | 25.3 |
| cpu_op | `aten::matmul` | 250 | 23.7 |

## Totals

- mean_period_us: 585418.7
- median_period_us: 723223.9
- min_period_us: 194451.5
- max_period_us: 758144.2
- mean_span_us: 153166.6
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 401655.9
- max_gap_us: 571663.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123227095786.2 | 187786.7 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 6664.8 |
| 2 | 7123227290237.7 | 182249.9 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 328954.0 |
| 3 | 7123227801441.5 | 181170.9 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 542053.0 |
| 4 | 7123228524665.4 | 181126.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 558943.8 |
| 5 | 7123229264735.3 | 186480.3 | 1 | 1792 | 0 | 0 | 0 | 0 | 0.0 | 571663.9 |
| 6 | 7123230022879.6 | 185.4 | 0 | 0 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 3816.2 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 4 | 732.3 |
| user_annotation | `execute_context_1(1792)_generation_0(0)` | 1 | 186.5 |
| cpu_op | `vllm::reduce_scatter` | 640 | 128.9 |
| cpu_op | `record_param_comms` | 915 | 113.4 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 1700 | 104.7 |
| cpu_op | `c10d::_reduce_scatter_base_` | 640 | 84.6 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 240 | 81.8 |
| user_annotation | `xccl:_reduce_scatter_base` | 640 | 65.8 |
| cpu_op | `vllm::all_gather` | 255 | 64.4 |
| cpu_op | `_xpu_C::gdn_attention` | 240 | 61.5 |
| cpu_op | `vllm::fla_rms_norm_gated` | 240 | 52.9 |
| cpu_op | `c10d::_allgather_base_` | 255 | 44.4 |
| cpu_op | `aten::zeros` | 2182 | 37.6 |
| user_annotation | `xccl:_all_gather_base` | 255 | 37.2 |
| cpu_op | `aten::copy_` | 1962 | 30.4 |
| cpu_op | `aten::zero_` | 2188 | 28.5 |
| cpu_op | `aten::fill_` | 2244 | 27.4 |
| cpu_op | `aten::linear` | 250 | 25.3 |
| cpu_op | `aten::matmul` | 250 | 23.7 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
