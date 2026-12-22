# Trace prefill8192_rank0.1797950530838599175.pt.trace.json.gz

Events: 70565 total, 70553 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 3752.1 |
| cpu_op | 69651 | 1153.5 |
| user_annotation | 901 | 1001.5 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 3752.1 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 4 | 714.9 |
| user_annotation | execute_context_1(1792)_generation_0(0) | 1 | 184.5 |
| cpu_op | vllm::reduce_scatter | 640 | 127.1 |
| cpu_op | record_param_comms | 895 | 108.4 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 1680 | 99.3 |
| cpu_op | c10d::_reduce_scatter_base_ | 640 | 82.8 |
| cpu_op | vllm::gdn_attention_core_xpu | 240 | 79.9 |
| user_annotation | xccl:_reduce_scatter_base | 640 | 64.5 |
| cpu_op | vllm::all_gather | 250 | 62.5 |
| cpu_op | _xpu_C::gdn_attention | 240 | 60.2 |
| cpu_op | vllm::fla_rms_norm_gated | 240 | 51.3 |
| cpu_op | c10d::_allgather_base_ | 250 | 43.3 |
| cpu_op | aten::zeros | 2177 | 36.8 |
| user_annotation | xccl:_all_gather_base | 250 | 36.4 |
| cpu_op | aten::copy_ | 1898 | 28.8 |
| cpu_op | aten::zero_ | 2182 | 27.8 |
| cpu_op | aten::fill_ | 2211 | 26.4 |
| cpu_op | aten::linear | 245 | 24.3 |
| cpu_op | aten::matmul | 245 | 22.7 |

## Totals

- mean_period_us: 576331.7
- median_period_us: 711934.6
- min_period_us: 185697.8
- max_period_us: 740044.0
- mean_span_us: 149915.7
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 396456.6
- max_gap_us: 555587.2
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093500932673.7 | 183631.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 2066.2 |
| 2 | 7093501118371.5 | 177485.5 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 339313.9 |
| 3 | 7093501635170.9 | 176933.9 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 535000.7 |
| 4 | 7093502347105.5 | 176867.9 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 550314.8 |
| 5 | 7093503074288.1 | 184456.8 | 1 | 1792 | 0 | 0 | 0 | 0 | 0.0 | 555587.2 |
| 6 | 7093503814332.2 | 118.7 | 0 | 0 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 3752.1 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 4 | 714.9 |
| user_annotation | execute_context_1(1792)_generation_0(0) | 1 | 184.5 |
| cpu_op | vllm::reduce_scatter | 640 | 127.1 |
| cpu_op | record_param_comms | 895 | 108.4 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 1680 | 99.3 |
| cpu_op | c10d::_reduce_scatter_base_ | 640 | 82.8 |
| cpu_op | vllm::gdn_attention_core_xpu | 240 | 79.9 |
| user_annotation | xccl:_reduce_scatter_base | 640 | 64.5 |
| cpu_op | vllm::all_gather | 250 | 62.5 |
| cpu_op | _xpu_C::gdn_attention | 240 | 60.2 |
| cpu_op | vllm::fla_rms_norm_gated | 240 | 51.3 |
| cpu_op | c10d::_allgather_base_ | 250 | 43.3 |
| cpu_op | aten::zeros | 2177 | 36.8 |
| user_annotation | xccl:_all_gather_base | 250 | 36.4 |
| cpu_op | aten::copy_ | 1898 | 28.8 |
| cpu_op | aten::zero_ | 2182 | 27.8 |
| cpu_op | aten::fill_ | 2211 | 26.4 |
| cpu_op | aten::linear | 245 | 24.3 |
| cpu_op | aten::matmul | 245 | 22.7 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
