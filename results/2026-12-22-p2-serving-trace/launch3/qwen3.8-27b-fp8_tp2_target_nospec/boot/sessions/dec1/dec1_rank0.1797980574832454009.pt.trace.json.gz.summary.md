# Trace dec1_rank0.1797980574832454009.pt.trace.json.gz

Events: 11771 total, 11761 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1219.6 |
| cpu_op | 11640 | 3220.9 |
| user_annotation | 120 | 1156.7 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 1219.6 |
| user_annotation | `execute_context_0(0)_generation_1(1)` | 40 | 1150.7 |
| cpu_op | `aten::copy_` | 720 | 1043.3 |
| cpu_op | `aten::to` | 400 | 1039.4 |
| cpu_op | `aten::_to_copy` | 200 | 1039.0 |
| cpu_op | `Torch-Compiled Region: 0/1` | 40 | 8.7 |
| cpu_op | `vllm::all_gather` | 40 | 7.4 |
| cpu_op | `vllm::all_reduce` | 40 | 6.8 |
| cpu_op | `record_param_comms` | 80 | 6.5 |
| cpu_op | `## Call CompiledFxGraph fndqph6g344z2jrppbwj7bvdigwdgre74eptodd7sypkaulh6dae ##` | 40 | 5.7 |
| cpu_op | `aten::slice` | 1760 | 5.5 |
| cpu_op | `aten::index` | 120 | 5.0 |
| cpu_op | `aten::linear` | 40 | 4.6 |
| cpu_op | `aten::matmul` | 40 | 4.3 |
| cpu_op | `c10d::_allgather_base_` | 40 | 4.2 |
| cpu_op | `aten::mm` | 40 | 4.2 |
| cpu_op | `c10d::allreduce_` | 40 | 4.1 |
| user_annotation | `xccl:_all_gather_base` | 40 | 3.0 |
| cpu_op | `aten::fill_` | 320 | 2.9 |
| user_annotation | `xccl:all_reduce` | 40 | 2.9 |

## Totals

- mean_period_us: 30436.1
- median_period_us: 31022.0
- min_period_us: 4904.1
- max_period_us: 33608.5
- mean_span_us: 28768.7
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 1681.0
- max_gap_us: 1877.0
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123547579854.3 | 3129.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1774.7 |
| 2 | 7123547584758.4 | 31731.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1877.0 |
| 3 | 7123547618366.9 | 29536.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1756.7 |
| 4 | 7123547649660.4 | 29392.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1697.0 |
| 5 | 7123547680749.5 | 29271.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1660.8 |
| 6 | 7123547711681.9 | 29390.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1644.1 |
| 7 | 7123547742716.5 | 29287.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1709.8 |
| 8 | 7123547773714.2 | 29294.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1645.3 |
| 9 | 7123547804653.5 | 29404.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1649.1 |
| 10 | 7123547835707.3 | 29313.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1648.8 |
| 11 | 7123547866670.0 | 29425.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1646.7 |
| 12 | 7123547897742.5 | 29350.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1649.8 |
| 13 | 7123547928742.3 | 29468.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1640.0 |
| 14 | 7123547959851.0 | 29326.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1714.4 |
| 15 | 7123547990891.6 | 29237.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1646.3 |
| 16 | 7123548021775.5 | 29368.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1646.2 |
| 17 | 7123548052789.7 | 29318.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1639.7 |
| 18 | 7123548083748.1 | 29559.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1716.2 |
| 19 | 7123548115023.8 | 29693.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1862.6 |
| 20 | 7123548146579.7 | 29450.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1713.2 |
| 21 | 7123548177743.7 | 29244.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1792.8 |
| 22 | 7123548208780.7 | 29191.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1661.1 |
| 23 | 7123548239632.8 | 29445.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1642.2 |
| 24 | 7123548270720.1 | 29314.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1658.8 |
| 25 | 7123548301693.8 | 29346.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1642.2 |
| 26 | 7123548332683.0 | 29329.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1659.3 |
| 27 | 7123548363671.6 | 29382.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1641.8 |
| 28 | 7123548394695.6 | 29368.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1713.7 |
| 29 | 7123548425777.5 | 29320.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1645.1 |
| 30 | 7123548456743.4 | 29358.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1648.2 |
| 31 | 7123548487749.8 | 29279.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1629.9 |
| 32 | 7123548518659.6 | 29414.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1640.6 |
| 33 | 7123548549714.8 | 29297.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1644.7 |
| 34 | 7123548580657.0 | 29384.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1637.8 |
| 35 | 7123548611679.1 | 29361.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1711.4 |
| 36 | 7123548642752.0 | 29274.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1659.5 |
| 37 | 7123548673686.3 | 29398.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1654.7 |
| 38 | 7123548704739.5 | 29379.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1637.8 |
| 39 | 7123548735756.8 | 29404.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1700.4 |
| 40 | 7123548766861.6 | 29299.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 1219.6 |
| user_annotation | `execute_context_0(0)_generation_1(1)` | 40 | 1150.7 |
| cpu_op | `aten::copy_` | 720 | 1043.3 |
| cpu_op | `aten::to` | 400 | 1039.4 |
| cpu_op | `aten::_to_copy` | 200 | 1039.0 |
| cpu_op | `Torch-Compiled Region: 0/1` | 40 | 8.7 |
| cpu_op | `vllm::all_gather` | 40 | 7.4 |
| cpu_op | `vllm::all_reduce` | 40 | 6.8 |
| cpu_op | `record_param_comms` | 80 | 6.5 |
| cpu_op | `## Call CompiledFxGraph fndqph6g344z2jrppbwj7bvdigwdgre74eptodd7sypkaulh6dae ##` | 40 | 5.7 |
| cpu_op | `aten::slice` | 1760 | 5.5 |
| cpu_op | `aten::index` | 120 | 5.0 |
| cpu_op | `aten::linear` | 40 | 4.6 |
| cpu_op | `aten::matmul` | 40 | 4.3 |
| cpu_op | `c10d::_allgather_base_` | 40 | 4.2 |
| cpu_op | `aten::mm` | 40 | 4.2 |
| cpu_op | `c10d::allreduce_` | 40 | 4.1 |
| user_annotation | `xccl:_all_gather_base` | 40 | 3.0 |
| cpu_op | `aten::fill_` | 320 | 2.9 |
| user_annotation | `xccl:all_reduce` | 40 | 2.9 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
