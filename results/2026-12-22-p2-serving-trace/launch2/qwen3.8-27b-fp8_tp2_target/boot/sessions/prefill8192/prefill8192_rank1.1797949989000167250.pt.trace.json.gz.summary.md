# Trace prefill8192_rank1.1797949989000167250.pt.trace.json.gz

Events: 72062 total, 72050 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 3814.3 |
| cpu_op | 71128 | 1219.3 |
| user_annotation | 921 | 1034.3 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 3814.3 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 4 | 734.8 |
| user_annotation | execute_context_1(1792)_generation_0(0) | 1 | 187.1 |
| cpu_op | vllm::reduce_scatter | 640 | 128.0 |
| cpu_op | record_param_comms | 915 | 119.2 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 1700 | 104.8 |
| cpu_op | c10d::_reduce_scatter_base_ | 640 | 83.5 |
| cpu_op | vllm::gdn_attention_core_xpu | 240 | 81.6 |
| cpu_op | vllm::all_gather | 255 | 70.2 |
| user_annotation | xccl:_reduce_scatter_base | 640 | 64.8 |
| cpu_op | _xpu_C::gdn_attention | 240 | 61.8 |
| cpu_op | vllm::fla_rms_norm_gated | 240 | 52.0 |
| cpu_op | c10d::_allgather_base_ | 255 | 50.1 |
| user_annotation | xccl:_all_gather_base | 255 | 42.9 |
| cpu_op | aten::zeros | 2182 | 37.5 |
| cpu_op | aten::copy_ | 1962 | 30.7 |
| cpu_op | aten::zero_ | 2188 | 28.4 |
| cpu_op | aten::fill_ | 2244 | 27.3 |
| cpu_op | aten::linear | 250 | 25.0 |
| cpu_op | aten::matmul | 250 | 23.3 |

## Totals

- mean_period_us: 584853.7
- median_period_us: 724394.3
- min_period_us: 194102.9
- max_period_us: 753642.8
- mean_span_us: 153675.4
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 400466.1
- max_gap_us: 566538.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7092958995909.7 | 187579.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 6523.8 |
| 2 | 7092959190012.6 | 181966.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 329007.6 |
| 3 | 7092959700986.4 | 180883.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 543511.0 |
| 4 | 7092960425380.7 | 184405.6 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 556749.0 |
| 5 | 7092961166535.3 | 187103.9 | 1 | 1792 | 0 | 0 | 0 | 0 | 0.0 | 566538.9 |
| 6 | 7092961920178.2 | 114.5 | 0 | 0 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 3814.3 |
| user_annotation | execute_context_1(1600)_generation_0(0) | 4 | 734.8 |
| user_annotation | execute_context_1(1792)_generation_0(0) | 1 | 187.1 |
| cpu_op | vllm::reduce_scatter | 640 | 128.0 |
| cpu_op | record_param_comms | 915 | 119.2 |
| cpu_op | _xpu_C::fp8_gemm_w8a16 | 1700 | 104.8 |
| cpu_op | c10d::_reduce_scatter_base_ | 640 | 83.5 |
| cpu_op | vllm::gdn_attention_core_xpu | 240 | 81.6 |
| cpu_op | vllm::all_gather | 255 | 70.2 |
| user_annotation | xccl:_reduce_scatter_base | 640 | 64.8 |
| cpu_op | _xpu_C::gdn_attention | 240 | 61.8 |
| cpu_op | vllm::fla_rms_norm_gated | 240 | 52.0 |
| cpu_op | c10d::_allgather_base_ | 255 | 50.1 |
| user_annotation | xccl:_all_gather_base | 255 | 42.9 |
| cpu_op | aten::zeros | 2182 | 37.5 |
| cpu_op | aten::copy_ | 1962 | 30.7 |
| cpu_op | aten::zero_ | 2188 | 28.4 |
| cpu_op | aten::fill_ | 2244 | 27.3 |
| cpu_op | aten::linear | 250 | 25.0 |
| cpu_op | aten::matmul | 250 | 23.3 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
