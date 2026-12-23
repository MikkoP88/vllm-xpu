# Trace prefill8192_rank1.1797980796547117978.pt.trace.json.gz

Events: 70565 total, 70553 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 3751.5 |
| cpu_op | 69651 | 1174.0 |
| user_annotation | 901 | 1021.9 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 3751.5 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 4 | 728.8 |
| user_annotation | `execute_context_1(1792)_generation_0(0)` | 1 | 187.4 |
| cpu_op | `vllm::reduce_scatter` | 640 | 127.7 |
| cpu_op | `record_param_comms` | 895 | 111.8 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 1680 | 102.1 |
| cpu_op | `c10d::_reduce_scatter_base_` | 640 | 83.3 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 240 | 81.6 |
| cpu_op | `vllm::all_gather` | 250 | 65.8 |
| user_annotation | `xccl:_reduce_scatter_base` | 640 | 65.0 |
| cpu_op | `_xpu_C::gdn_attention` | 240 | 61.5 |
| cpu_op | `vllm::fla_rms_norm_gated` | 240 | 52.0 |
| cpu_op | `c10d::_allgather_base_` | 250 | 46.3 |
| user_annotation | `xccl:_all_gather_base` | 250 | 39.5 |
| cpu_op | `aten::zeros` | 2177 | 37.2 |
| cpu_op | `aten::copy_` | 1898 | 29.2 |
| cpu_op | `aten::zero_` | 2182 | 27.9 |
| cpu_op | `aten::fill_` | 2211 | 26.5 |
| cpu_op | `aten::linear` | 245 | 24.3 |
| cpu_op | `aten::matmul` | 245 | 22.6 |

## Totals

- mean_period_us: 576294.0
- median_period_us: 710595.0
- min_period_us: 187862.9
- max_period_us: 739805.0
- mean_span_us: 152719.9
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 393057.5
- max_gap_us: 552442.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123766639420.0 | 185908.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 1954.3 |
| 2 | 7123766827282.8 | 181280.0 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 336512.7 |
| 3 | 7123767345075.5 | 180880.5 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 529714.5 |
| 4 | 7123768055670.5 | 180751.5 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 544662.9 |
| 5 | 7123768781084.9 | 187362.1 | 1 | 1792 | 0 | 0 | 0 | 0 | 0.0 | 552442.9 |
| 6 | 7123769520889.9 | 137.0 | 0 | 0 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 3751.5 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 4 | 728.8 |
| user_annotation | `execute_context_1(1792)_generation_0(0)` | 1 | 187.4 |
| cpu_op | `vllm::reduce_scatter` | 640 | 127.7 |
| cpu_op | `record_param_comms` | 895 | 111.8 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 1680 | 102.1 |
| cpu_op | `c10d::_reduce_scatter_base_` | 640 | 83.3 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 240 | 81.6 |
| cpu_op | `vllm::all_gather` | 250 | 65.8 |
| user_annotation | `xccl:_reduce_scatter_base` | 640 | 65.0 |
| cpu_op | `_xpu_C::gdn_attention` | 240 | 61.5 |
| cpu_op | `vllm::fla_rms_norm_gated` | 240 | 52.0 |
| cpu_op | `c10d::_allgather_base_` | 250 | 46.3 |
| user_annotation | `xccl:_all_gather_base` | 250 | 39.5 |
| cpu_op | `aten::zeros` | 2177 | 37.2 |
| cpu_op | `aten::copy_` | 1898 | 29.2 |
| cpu_op | `aten::zero_` | 2182 | 27.9 |
| cpu_op | `aten::fill_` | 2211 | 26.5 |
| cpu_op | `aten::linear` | 245 | 24.3 |
| cpu_op | `aten::matmul` | 245 | 22.6 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
