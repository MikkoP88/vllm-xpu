# Trace prefill8192_rank1.1797950530837608774.pt.trace.json.gz

Events: 70565 total, 70553 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 3752.1 |
| cpu_op | 69651 | 1159.7 |
| user_annotation | 901 | 1005.7 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 3752.1 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 4 | 715.1 |
| user_annotation | execute_context_1(1792)_generation_0(0) | 1 | 184.5 |
| cpu_op | vllm::reduce_scatter | 640 | 124.7 |
| cpu_op | record_param_comms | 895 | 112.2 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 1680 | 98.4 |
| cpu_op | c10d::_reduce_scatter_base_ | 640 | 81.5 |
| cpu_op | vllm::gdn_attention_core_xpu | 240 | 80.2 |
| cpu_op | vllm::all_gather | 250 | 66.9 |
| user_annotation | xccl:_reduce_scatter_base | 640 | 63.5 |
| cpu_op | _xpu_C::gdn_attention | 240 | 60.3 |
| cpu_op | vllm::fla_rms_norm_gated | 240 | 51.3 |
| cpu_op | c10d::_allgather_base_ | 250 | 47.8 |
| user_annotation | xccl:_all_gather_base | 250 | 40.9 |
| cpu_op | aten::zeros | 2177 | 37.2 |
| cpu_op | aten::copy_ | 1898 | 29.0 |
| cpu_op | aten::zero_ | 2182 | 28.0 |
| cpu_op | aten::fill_ | 2211 | 26.6 |
| cpu_op | aten::linear | 245 | 24.2 |
| cpu_op | aten::matmul | 245 | 22.5 |

## Totals

- mean_period_us: 576330.9
- median_period_us: 711934.0
- min_period_us: 185513.3
- max_period_us: 740050.2
- mean_span_us: 149954.1
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 396409.0
- max_gap_us: 555577.4
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093500932660.7 | 183634.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 1879.1 |
| 2 | 7093501118174.0 | 177677.0 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 339305.0 |
| 3 | 7093501635156.0 | 176943.5 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 534990.5 |
| 4 | 7093502347089.9 | 176882.4 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 550292.8 |
| 5 | 7093503074265.1 | 184472.7 | 1 | 1792 | 0 | 0 | 0 | 0 | 0.0 | 555577.4 |
| 6 | 7093503814315.3 | 114.9 | 0 | 0 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 3752.1 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 4 | 715.1 |
| user_annotation | execute_context_1(1792)_generation_0(0) | 1 | 184.5 |
| cpu_op | vllm::reduce_scatter | 640 | 124.7 |
| cpu_op | record_param_comms | 895 | 112.2 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 1680 | 98.4 |
| cpu_op | c10d::_reduce_scatter_base_ | 640 | 81.5 |
| cpu_op | vllm::gdn_attention_core_xpu | 240 | 80.2 |
| cpu_op | vllm::all_gather | 250 | 66.9 |
| user_annotation | xccl:_reduce_scatter_base | 640 | 63.5 |
| cpu_op | _xpu_C::gdn_attention | 240 | 60.3 |
| cpu_op | vllm::fla_rms_norm_gated | 240 | 51.3 |
| cpu_op | c10d::_allgather_base_ | 250 | 47.8 |
| user_annotation | xccl:_all_gather_base | 250 | 40.9 |
| cpu_op | aten::zeros | 2177 | 37.2 |
| cpu_op | aten::copy_ | 1898 | 29.0 |
| cpu_op | aten::zero_ | 2182 | 28.0 |
| cpu_op | aten::fill_ | 2211 | 26.6 |
| cpu_op | aten::linear | 245 | 24.2 |
| cpu_op | aten::matmul | 245 | 22.5 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
