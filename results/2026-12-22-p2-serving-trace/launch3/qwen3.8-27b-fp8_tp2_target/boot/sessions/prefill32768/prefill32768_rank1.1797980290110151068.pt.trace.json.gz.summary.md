# Trace prefill32768_rank1.1797980290110151068.pt.trace.json.gz

Events: 85356 total, 85344 complete; steps: 6; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 4184.8 |
| cpu_op | 84239 | 1492.7 |
| user_annotation | 1104 | 1259.7 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 4184.8 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 6 | 1105.2 |
| cpu_op | `record_param_comms` | 1098 | 162.5 |
| cpu_op | `vllm::reduce_scatter` | 768 | 151.6 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 2040 | 123.2 |
| cpu_op | `vllm::all_gather` | 306 | 103.3 |
| cpu_op | `c10d::_reduce_scatter_base_` | 768 | 99.8 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 288 | 93.1 |
| cpu_op | `c10d::_allgather_base_` | 306 | 79.3 |
| user_annotation | `xccl:_reduce_scatter_base` | 768 | 77.5 |
| cpu_op | `_xpu_C::gdn_attention` | 288 | 72.7 |
| user_annotation | `xccl:_all_gather_base` | 306 | 70.9 |
| cpu_op | `vllm::fla_rms_norm_gated` | 288 | 61.9 |
| cpu_op | `aten::zeros` | 2618 | 44.3 |
| cpu_op | `aten::copy_` | 2196 | 34.5 |
| cpu_op | `aten::zero_` | 2625 | 33.5 |
| cpu_op | `aten::fill_` | 2681 | 32.1 |
| cpu_op | `aten::linear` | 300 | 30.0 |
| cpu_op | `aten::matmul` | 300 | 28.1 |
| cpu_op | `aten::mm` | 300 | 27.6 |

## Totals

- mean_period_us: 651033.5
- median_period_us: 810749.7
- min_period_us: 195903.9
- max_period_us: 841547.5
- mean_span_us: 184199.0
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 466374.8
- max_gap_us: 659476.3
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123259763077.8 | 189349.7 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 6554.2 |
| 2 | 7123259958981.7 | 183272.1 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 398633.1 |
| 3 | 7123260540886.9 | 184665.0 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 626084.7 |
| 4 | 7123261351636.6 | 183935.8 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 641125.6 |
| 5 | 7123262176698.0 | 182071.3 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | 659476.3 |
| 6 | 7123263018245.5 | 181900.2 | 1 | 1600 | 0 | 0 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 4184.8 |
| user_annotation | `execute_context_1(1600)_generation_0(0)` | 6 | 1105.2 |
| cpu_op | `record_param_comms` | 1098 | 162.5 |
| cpu_op | `vllm::reduce_scatter` | 768 | 151.6 |
| cpu_op | `_xpu_C::fp8_gemm_w8a16` | 2040 | 123.2 |
| cpu_op | `vllm::all_gather` | 306 | 103.3 |
| cpu_op | `c10d::_reduce_scatter_base_` | 768 | 99.8 |
| cpu_op | `vllm::gdn_attention_core_xpu` | 288 | 93.1 |
| cpu_op | `c10d::_allgather_base_` | 306 | 79.3 |
| user_annotation | `xccl:_reduce_scatter_base` | 768 | 77.5 |
| cpu_op | `_xpu_C::gdn_attention` | 288 | 72.7 |
| user_annotation | `xccl:_all_gather_base` | 306 | 70.9 |
| cpu_op | `vllm::fla_rms_norm_gated` | 288 | 61.9 |
| cpu_op | `aten::zeros` | 2618 | 44.3 |
| cpu_op | `aten::copy_` | 2196 | 34.5 |
| cpu_op | `aten::zero_` | 2625 | 33.5 |
| cpu_op | `aten::fill_` | 2681 | 32.1 |
| cpu_op | `aten::linear` | 300 | 30.0 |
| cpu_op | `aten::matmul` | 300 | 28.1 |
| cpu_op | `aten::mm` | 300 | 27.6 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
