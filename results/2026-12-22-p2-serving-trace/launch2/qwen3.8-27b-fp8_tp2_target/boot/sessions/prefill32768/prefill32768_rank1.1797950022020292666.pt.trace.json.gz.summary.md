# Trace prefill32768_rank1.1797950022020292666.pt.trace.json.gz

Events: 85356 total, 85344 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 4191.7 |
| cpu_op | 84239 | 1480.3 |
| user_annotation | 1104 | 1261.7 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 4191.7 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 6 | 1126.3 |
| cpu_op | vllm::reduce_scatter | 768 | 159.9 |
| cpu_op | record_param_comms | 1098 | 144.0 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 2040 | 129.4 |
| cpu_op | c10d::_reduce_scatter_base_ | 768 | 105.1 |
| cpu_op | vllm::gdn_attention_core_xpu | 288 | 96.6 |
| user_annotation | xccl:_reduce_scatter_base | 768 | 81.9 |
| cpu_op | vllm::all_gather | 306 | 81.8 |
| cpu_op | _xpu_C::gdn_attention | 288 | 75.9 |
| cpu_op | vllm::fla_rms_norm_gated | 288 | 64.0 |
| cpu_op | c10d::_allgather_base_ | 306 | 57.0 |
| user_annotation | xccl:_all_gather_base | 306 | 48.0 |
| cpu_op | aten::zeros | 2618 | 46.2 |
| cpu_op | aten::copy_ | 2196 | 35.6 |
| cpu_op | aten::zero_ | 2625 | 35.2 |
| cpu_op | aten::fill_ | 2681 | 33.6 |
| cpu_op | aten::linear | 300 | 31.1 |
| cpu_op | aten::matmul | 300 | 29.0 |
| cpu_op | aten::empty | 9716 | 28.7 |

## Totals

- mean_period_us: 652786.9
- median_period_us: 812995.5
- min_period_us: 200949.9
- max_period_us: 845711.9
- mean_span_us: 187711.2
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 464606.0
- max_gap_us: 656863.3
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7092991656886.0 | 193469.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 7480.3 |
| 2 | 7092991857836.0 | 186386.9 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 393257.3 |
| 3 | 7092992437480.2 | 185789.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 627205.8 |
| 4 | 7092993250475.7 | 186410.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 638223.1 |
| 5 | 7092994075108.9 | 188848.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 656863.3 |
| 6 | 7092994920820.7 | 185362.4 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 4191.7 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 6 | 1126.3 |
| cpu_op | vllm::reduce_scatter | 768 | 159.9 |
| cpu_op | record_param_comms | 1098 | 144.0 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 2040 | 129.4 |
| cpu_op | c10d::_reduce_scatter_base_ | 768 | 105.1 |
| cpu_op | vllm::gdn_attention_core_xpu | 288 | 96.6 |
| user_annotation | xccl:_reduce_scatter_base | 768 | 81.9 |
| cpu_op | vllm::all_gather | 306 | 81.8 |
| cpu_op | _xpu_C::gdn_attention | 288 | 75.9 |
| cpu_op | vllm::fla_rms_norm_gated | 288 | 64.0 |
| cpu_op | c10d::_allgather_base_ | 306 | 57.0 |
| user_annotation | xccl:_all_gather_base | 306 | 48.0 |
| cpu_op | aten::zeros | 2618 | 46.2 |
| cpu_op | aten::copy_ | 2196 | 35.6 |
| cpu_op | aten::zero_ | 2625 | 35.2 |
| cpu_op | aten::fill_ | 2681 | 33.6 |
| cpu_op | aten::linear | 300 | 31.1 |
| cpu_op | aten::matmul | 300 | 29.0 |
| cpu_op | aten::empty | 9716 | 28.7 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
