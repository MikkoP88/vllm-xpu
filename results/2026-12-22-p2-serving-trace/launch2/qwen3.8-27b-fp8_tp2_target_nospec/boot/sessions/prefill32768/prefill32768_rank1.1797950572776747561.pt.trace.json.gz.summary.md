# Trace prefill32768_rank1.1797950572776747561.pt.trace.json.gz

Events: 83606 total, 83594 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 4115.9 |
| cpu_op | 82513 | 1399.6 |
| user_annotation | 1080 | 1227.8 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 4115.9 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 6 | 1102.7 |
| cpu_op | vllm::reduce_scatter | 768 | 154.6 |
| cpu_op | record_param_comms | 1074 | 132.9 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 2016 | 122.8 |
| cpu_op | c10d::_reduce_scatter_base_ | 768 | 100.9 |
| cpu_op | vllm::gdn_attention_core_xpu | 288 | 93.9 |
| user_annotation | xccl:_reduce_scatter_base | 768 | 78.4 |
| cpu_op | vllm::all_gather | 300 | 77.7 |
| cpu_op | _xpu_C::gdn_attention | 288 | 72.8 |
| cpu_op | vllm::fla_rms_norm_gated | 288 | 63.3 |
| cpu_op | c10d::_allgather_base_ | 300 | 53.8 |
| user_annotation | xccl:_all_gather_base | 300 | 45.3 |
| cpu_op | aten::zeros | 2612 | 44.9 |
| cpu_op | aten::zero_ | 2618 | 33.9 |
| cpu_op | aten::copy_ | 2124 | 33.5 |
| cpu_op | aten::fill_ | 2644 | 32.1 |
| cpu_op | aten::linear | 294 | 30.4 |
| cpu_op | aten::matmul | 294 | 28.4 |
| cpu_op | aten::mm | 294 | 27.9 |

## Totals

- mean_period_us: 641490.7
- median_period_us: 792010.5
- min_period_us: 192338.8
- max_period_us: 826675.8
- mean_span_us: 183782.3
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 457839.1
- max_gap_us: 645987.8
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093542484820.2 | 190251.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 2087.5 |
| 2 | 7093542677159.0 | 183268.7 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 406280.7 |
| 3 | 7093543266708.4 | 182202.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 609808.4 |
| 4 | 7093544058718.8 | 181848.0 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 625031.1 |
| 5 | 7093544865597.9 | 180688.0 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 645987.8 |
| 6 | 7093545692273.8 | 184435.8 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 4115.9 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 6 | 1102.7 |
| cpu_op | vllm::reduce_scatter | 768 | 154.6 |
| cpu_op | record_param_comms | 1074 | 132.9 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 2016 | 122.8 |
| cpu_op | c10d::_reduce_scatter_base_ | 768 | 100.9 |
| cpu_op | vllm::gdn_attention_core_xpu | 288 | 93.9 |
| user_annotation | xccl:_reduce_scatter_base | 768 | 78.4 |
| cpu_op | vllm::all_gather | 300 | 77.7 |
| cpu_op | _xpu_C::gdn_attention | 288 | 72.8 |
| cpu_op | vllm::fla_rms_norm_gated | 288 | 63.3 |
| cpu_op | c10d::_allgather_base_ | 300 | 53.8 |
| user_annotation | xccl:_all_gather_base | 300 | 45.3 |
| cpu_op | aten::zeros | 2612 | 44.9 |
| cpu_op | aten::zero_ | 2618 | 33.9 |
| cpu_op | aten::copy_ | 2124 | 33.5 |
| cpu_op | aten::fill_ | 2644 | 32.1 |
| cpu_op | aten::linear | 294 | 30.4 |
| cpu_op | aten::matmul | 294 | 28.4 |
| cpu_op | aten::mm | 294 | 27.9 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
