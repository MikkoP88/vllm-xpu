# Trace prefill8192_rank0.1797980796545186955.pt.trace.json.gz

Events: 70565 total, 70553 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 3751.5 |
| cpu_op | 69651 | 1166.7 |
| user_annotation | 901 | 1018.1 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 3751.5 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 4 | 728.7 |
| user_annotation | `execute_context_1(1792)_generation_0(0)` | 1 | 187.4 |
| cpu_op | `vllm::reduce_scatter` | 640 | 127.5 |
| cpu_op | `record_param_comms` | 895 | 108.3 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 1680 | 103.1 |
| cpu_op | `c10d::_reduce_scatter_base_` | 640 | 83.6 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 240 | 82.3 |
| user_annotation | `xccl:_reduce_scatter_base` | 640 | 65.1 |
| cpu_op | `vllm::all_gather` | 250 | 62.1 |
| cpu_op | `_xpu_C::gdn_attention` | 240 | 61.4 |
| cpu_op | `vllm::fla_rms_norm_gated` | 240 | 52.5 |
| cpu_op | `c10d::_allgather_base_` | 250 | 42.7 |
| cpu_op | `aten::zeros` | 2177 | 37.5 |
| user_annotation | `xccl:_all_gather_base` | 250 | 35.8 |
| cpu_op | `aten::copy_` | 1898 | 29.4 |
| cpu_op | `aten::zero_` | 2182 | 28.2 |
| cpu_op | `aten::fill_` | 2211 | 26.8 |
| cpu_op | `aten::linear` | 245 | 24.4 |
| cpu_op | `vllm::xpu_fused_add_gemma_rms_norm` | 640 | 22.9 |

## Totals

- mean_period_us: 576296.0
- median_period_us: 710599.4
- min_period_us: 188020.6
- max_period_us: 739815.1
- mean_span_us: 152692.9
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 393092.5
- max_gap_us: 552449.2
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123766639419.2 | 185903.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 2117.0 |
| 2 | 7123766827439.8 | 181127.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 336520.5 |
| 3 | 7123767345087.4 | 180876.4 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 529723.0 |
| 4 | 7123768055686.8 | 180744.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 544653.0 |
| 5 | 7123768781084.1 | 187365.9 | 1 | 1792 | 0 | 0 | 0 | 0 | 0.0 | 552449.2 |
| 6 | 7123769520899.2 | 140.0 | 0 | 0 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 3751.5 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 4 | 728.7 |
| user_annotation | `execute_context_1(1792)_generation_0(0)` | 1 | 187.4 |
| cpu_op | `vllm::reduce_scatter` | 640 | 127.5 |
| cpu_op | `record_param_comms` | 895 | 108.3 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 1680 | 103.1 |
| cpu_op | `c10d::_reduce_scatter_base_` | 640 | 83.6 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 240 | 82.3 |
| user_annotation | `xccl:_reduce_scatter_base` | 640 | 65.1 |
| cpu_op | `vllm::all_gather` | 250 | 62.1 |
| cpu_op | `_xpu_C::gdn_attention` | 240 | 61.4 |
| cpu_op | `vllm::fla_rms_norm_gated` | 240 | 52.5 |
| cpu_op | `c10d::_allgather_base_` | 250 | 42.7 |
| cpu_op | `aten::zeros` | 2177 | 37.5 |
| user_annotation | `xccl:_all_gather_base` | 250 | 35.8 |
| cpu_op | `aten::copy_` | 1898 | 29.4 |
| cpu_op | `aten::zero_` | 2182 | 28.2 |
| cpu_op | `aten::fill_` | 2211 | 26.8 |
| cpu_op | `aten::linear` | 245 | 24.4 |
| cpu_op | `vllm::xpu_fused_add_gemma_rms_norm` | 640 | 22.9 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
