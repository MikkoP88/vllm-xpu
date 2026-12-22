# Trace prefill8192_rank0.1797949989000135547.pt.trace.json.gz

Events: 72064 total, 72050 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 3814.3 |
| cpu_op | 71128 | 1200.6 |
| user_annotation | 921 | 1029.2 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 3814.3 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 4 | 734.8 |
| user_annotation | execute_context_1(1792)_generation_0(0) | 1 | 187.1 |
| cpu_op | vllm::reduce_scatter | 640 | 129.3 |
| cpu_op | record_param_comms | 915 | 114.2 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 1700 | 102.1 |
| cpu_op | c10d::_reduce_scatter_base_ | 640 | 84.8 |
| cpu_op | vllm::gdn_attention_core_xpu | 240 | 81.6 |
| user_annotation | xccl:_reduce_scatter_base | 640 | 65.8 |
| cpu_op | vllm::all_gather | 255 | 65.5 |
| cpu_op | _xpu_C::gdn_attention | 240 | 60.2 |
| cpu_op | vllm::fla_rms_norm_gated | 240 | 52.8 |
| cpu_op | c10d::_allgather_base_ | 255 | 45.2 |
| user_annotation | xccl:_all_gather_base | 255 | 37.9 |
| cpu_op | aten::zeros | 2182 | 36.7 |
| cpu_op | aten::copy_ | 1962 | 30.5 |
| cpu_op | aten::zero_ | 2188 | 27.8 |
| cpu_op | aten::fill_ | 2244 | 26.6 |
| cpu_op | aten::linear | 250 | 25.3 |
| cpu_op | vllm::xpu_fused_add_gemma_rms_norm | 650 | 23.6 |

## Totals

- mean_period_us: 584859.1
- median_period_us: 724411.8
- min_period_us: 194126.8
- max_period_us: 753632.8
- mean_span_us: 153673.4
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 400474.9
- max_gap_us: 566541.0
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7092958995889.5 | 187609.7 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 6517.1 |
| 2 | 7092959190016.2 | 181971.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 329002.2 |
| 3 | 7092959700990.0 | 180869.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 543542.6 |
| 4 | 7092960425401.8 | 184378.8 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 556771.5 |
| 5 | 7092961166552.1 | 187091.8 | 1 | 1792 | 0 | 0 | 0 | 0 | 0.0 | 566541.0 |
| 6 | 7092961920185.0 | 119.1 | 0 | 0 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 3814.3 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 4 | 734.8 |
| user_annotation | execute_context_1(1792)_generation_0(0) | 1 | 187.1 |
| cpu_op | vllm::reduce_scatter | 640 | 129.3 |
| cpu_op | record_param_comms | 915 | 114.2 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 1700 | 102.1 |
| cpu_op | c10d::_reduce_scatter_base_ | 640 | 84.8 |
| cpu_op | vllm::gdn_attention_core_xpu | 240 | 81.6 |
| user_annotation | xccl:_reduce_scatter_base | 640 | 65.8 |
| cpu_op | vllm::all_gather | 255 | 65.5 |
| cpu_op | _xpu_C::gdn_attention | 240 | 60.2 |
| cpu_op | vllm::fla_rms_norm_gated | 240 | 52.8 |
| cpu_op | c10d::_allgather_base_ | 255 | 45.2 |
| user_annotation | xccl:_all_gather_base | 255 | 37.9 |
| cpu_op | aten::zeros | 2182 | 36.7 |
| cpu_op | aten::copy_ | 1962 | 30.5 |
| cpu_op | aten::zero_ | 2188 | 27.8 |
| cpu_op | aten::fill_ | 2244 | 26.6 |
| cpu_op | aten::linear | 250 | 25.3 |
| cpu_op | vllm::xpu_fused_add_gemma_rms_norm | 650 | 23.6 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
