# Trace prefill32768_rank0.1797950022025198455.pt.trace.json.gz

Events: 85358 total, 85344 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 4191.7 |
| cpu_op | 84239 | 1502.2 |
| user_annotation | 1104 | 1277.9 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 4191.7 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 6 | 1126.3 |
| cpu_op | record_param_comms | 1098 | 160.2 |
| cpu_op | vllm::reduce_scatter | 768 | 155.0 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 2040 | 122.8 |
| cpu_op | vllm::all_gather | 306 | 101.7 |
| cpu_op | c10d::_reduce_scatter_base_ | 768 | 101.6 |
| cpu_op | vllm::gdn_attention_core_xpu | 288 | 94.1 |
| user_annotation | xccl:_reduce_scatter_base | 768 | 78.7 |
| cpu_op | c10d::_allgather_base_ | 306 | 77.3 |
| cpu_op | _xpu_C::gdn_attention | 288 | 72.7 |
| user_annotation | xccl:_all_gather_base | 306 | 68.4 |
| cpu_op | vllm::fla_rms_norm_gated | 288 | 63.6 |
| cpu_op | aten::zeros | 2618 | 44.2 |
| cpu_op | aten::copy_ | 2196 | 34.6 |
| cpu_op | aten::zero_ | 2625 | 33.6 |
| cpu_op | aten::fill_ | 2681 | 32.0 |
| cpu_op | aten::linear | 300 | 30.8 |
| cpu_op | aten::matmul | 300 | 28.8 |
| cpu_op | vllm::xpu_fused_add_gemma_rms_norm | 780 | 28.4 |

## Totals

- mean_period_us: 652796.1
- median_period_us: 812997.3
- min_period_us: 200964.8
- max_period_us: 845742.7
- mean_span_us: 187709.9
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 464611.9
- max_gap_us: 656886.0
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7092991656857.9 | 193492.0 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 7472.8 |
| 2 | 7092991857822.7 | 186391.5 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 393265.1 |
| 3 | 7092992437479.3 | 185780.4 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 627217.0 |
| 4 | 7092993250476.7 | 186400.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 638218.8 |
| 5 | 7092994075095.8 | 188856.7 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 656886.0 |
| 6 | 7092994920838.5 | 185338.8 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 4191.7 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 6 | 1126.3 |
| cpu_op | record_param_comms | 1098 | 160.2 |
| cpu_op | vllm::reduce_scatter | 768 | 155.0 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 2040 | 122.8 |
| cpu_op | vllm::all_gather | 306 | 101.7 |
| cpu_op | c10d::_reduce_scatter_base_ | 768 | 101.6 |
| cpu_op | vllm::gdn_attention_core_xpu | 288 | 94.1 |
| user_annotation | xccl:_reduce_scatter_base | 768 | 78.7 |
| cpu_op | c10d::_allgather_base_ | 306 | 77.3 |
| cpu_op | _xpu_C::gdn_attention | 288 | 72.7 |
| user_annotation | xccl:_all_gather_base | 306 | 68.4 |
| cpu_op | vllm::fla_rms_norm_gated | 288 | 63.6 |
| cpu_op | aten::zeros | 2618 | 44.2 |
| cpu_op | aten::copy_ | 2196 | 34.6 |
| cpu_op | aten::zero_ | 2625 | 33.6 |
| cpu_op | aten::fill_ | 2681 | 32.0 |
| cpu_op | aten::linear | 300 | 30.8 |
| cpu_op | aten::matmul | 300 | 28.8 |
| cpu_op | vllm::xpu_fused_add_gemma_rms_norm | 780 | 28.4 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
