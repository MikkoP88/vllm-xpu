# Trace prefill32768_rank0.1797950572753006372.pt.trace.json.gz

Events: 83606 total, 83594 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 4116.0 |
| cpu_op | 82513 | 1459.9 |
| user_annotation | 1080 | 1253.9 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 4116.0 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 6 | 1102.6 |
| cpu_op | record_param_comms | 1074 | 158.9 |
| cpu_op | vllm::reduce_scatter | 768 | 151.9 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 2016 | 119.4 |
| cpu_op | vllm::all_gather | 300 | 102.0 |
| cpu_op | c10d::_reduce_scatter_base_ | 768 | 99.3 |
| cpu_op | vllm::gdn_attention_core_xpu | 288 | 93.5 |
| cpu_op | c10d::_allgather_base_ | 300 | 79.0 |
| user_annotation | xccl:_reduce_scatter_base | 768 | 77.3 |
| cpu_op | _xpu_C::gdn_attention | 288 | 73.4 |
| user_annotation | xccl:_all_gather_base | 300 | 70.8 |
| cpu_op | vllm::fla_rms_norm_gated | 288 | 61.7 |
| cpu_op | aten::zeros | 2612 | 44.3 |
| cpu_op | aten::zero_ | 2618 | 33.7 |
| cpu_op | aten::copy_ | 2124 | 32.8 |
| cpu_op | aten::fill_ | 2644 | 31.9 |
| cpu_op | aten::linear | 294 | 29.2 |
| cpu_op | vllm::xpu_fused_add_gemma_rms_norm | 768 | 27.3 |
| cpu_op | aten::matmul | 294 | 27.2 |

## Totals

- mean_period_us: 641488.0
- median_period_us: 792017.1
- min_period_us: 192518.6
- max_period_us: 826622.3
- mean_span_us: 183770.2
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 457859.7
- max_gap_us: 645937.0
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093542484774.5 | 190294.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 2224.3 |
| 2 | 7093542677293.1 | 183119.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 406284.4 |
| 3 | 7093543266696.8 | 182200.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 609816.9 |
| 4 | 7093544058713.9 | 181842.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 625035.7 |
| 5 | 7093544865592.1 | 180685.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 645937.0 |
| 6 | 7093545692214.4 | 184479.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 4116.0 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 6 | 1102.6 |
| cpu_op | record_param_comms | 1074 | 158.9 |
| cpu_op | vllm::reduce_scatter | 768 | 151.9 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 2016 | 119.4 |
| cpu_op | vllm::all_gather | 300 | 102.0 |
| cpu_op | c10d::_reduce_scatter_base_ | 768 | 99.3 |
| cpu_op | vllm::gdn_attention_core_xpu | 288 | 93.5 |
| cpu_op | c10d::_allgather_base_ | 300 | 79.0 |
| user_annotation | xccl:_reduce_scatter_base | 768 | 77.3 |
| cpu_op | _xpu_C::gdn_attention | 288 | 73.4 |
| user_annotation | xccl:_all_gather_base | 300 | 70.8 |
| cpu_op | vllm::fla_rms_norm_gated | 288 | 61.7 |
| cpu_op | aten::zeros | 2612 | 44.3 |
| cpu_op | aten::zero_ | 2618 | 33.7 |
| cpu_op | aten::copy_ | 2124 | 32.8 |
| cpu_op | aten::fill_ | 2644 | 31.9 |
| cpu_op | aten::linear | 294 | 29.2 |
| cpu_op | vllm::xpu_fused_add_gemma_rms_norm | 768 | 27.3 |
| cpu_op | aten::matmul | 294 | 27.2 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
