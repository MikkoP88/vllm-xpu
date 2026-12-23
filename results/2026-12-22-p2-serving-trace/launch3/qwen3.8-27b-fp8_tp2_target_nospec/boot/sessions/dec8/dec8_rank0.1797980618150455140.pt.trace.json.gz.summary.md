# Trace dec8_rank0.1797980618150455140.pt.trace.json.gz

Events: 11811 total, 11801 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1407.4 |
| cpu_op | 11680 | 3674.0 |
| user_annotation | 120 | 1313.1 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 1407.4 |
| user_annotation | `execute_context_0(0)_generation_8(8)` | 40 | 1303.2 |
| cpu_op | `aten::copy_` | 720 | 1189.8 |
| cpu_op | `aten::to` | 360 | 1184.1 |
| cpu_op | `aten::_to_copy` | 200 | 1183.7 |
| cpu_op | `vllm::all_gather` | 40 | 12.9 |
| cpu_op | `record_param_comms` | 80 | 10.5 |
| cpu_op | `vllm::all_reduce` | 40 | 8.0 |
| cpu_op | `c10d::_allgather_base_` | 40 | 7.7 |
| cpu_op | `Torch-Compiled Region: 0/0` | 40 | 7.6 |
| user_annotation | `xccl:_all_gather_base` | 40 | 6.6 |
| cpu_op | `aten::slice` | 1760 | 5.9 |
| cpu_op | `c10d::allreduce_` | 40 | 4.7 |
| cpu_op | `aten::index` | 120 | 4.6 |
| cpu_op | `aten::linear` | 40 | 4.3 |
| cpu_op | `## Call CompiledFxGraph f2gwet7wwuii2zgynr4ecq4jlliaenfwmj5mcz3xpw6wqrqrq7f6 ##` | 40 | 4.3 |
| cpu_op | `aten::matmul` | 40 | 4.0 |
| cpu_op | `aten::mm` | 40 | 3.9 |
| user_annotation | `xccl:all_reduce` | 40 | 3.3 |
| cpu_op | `aten::fill_` | 360 | 3.0 |

## Totals

- mean_period_us: 34388.0
- median_period_us: 35118.3
- min_period_us: 4991.6
- max_period_us: 36352.0
- mean_span_us: 32579.4
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 1827.9
- max_gap_us: 2150.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123590747863.8 | 3128.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1863.4 |
| 2 | 7123590752855.4 | 33773.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 2044.8 |
| 3 | 7123590788673.9 | 33198.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1886.1 |
| 4 | 7123590823758.4 | 33270.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1829.9 |
| 5 | 7123590858858.7 | 33270.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1822.2 |
| 6 | 7123590893951.8 | 33284.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1814.0 |
| 7 | 7123590929049.8 | 33241.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1821.6 |
| 8 | 7123590964113.3 | 33220.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1881.9 |
| 9 | 7123590999216.0 | 34201.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 2150.9 |
| 10 | 7123591035568.0 | 33251.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1874.4 |
| 11 | 7123591070693.8 | 33212.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1812.8 |
| 12 | 7123591105719.3 | 33244.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1804.6 |
| 13 | 7123591140768.6 | 33270.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1799.4 |
| 14 | 7123591175838.2 | 33274.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1843.8 |
| 15 | 7123591210956.4 | 33194.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1796.5 |
| 16 | 7123591245947.0 | 33355.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1803.8 |
| 17 | 7123591281106.7 | 33295.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1797.1 |
| 18 | 7123591316199.6 | 33322.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1801.3 |
| 19 | 7123591351323.0 | 33366.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1788.3 |
| 20 | 7123591386477.5 | 33379.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1795.7 |
| 21 | 7123591421653.0 | 33325.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1828.3 |
| 22 | 7123591456807.3 | 33248.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1783.0 |
| 23 | 7123591491838.6 | 33360.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1796.5 |
| 24 | 7123591526995.3 | 33301.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1793.4 |
| 25 | 7123591562090.6 | 33326.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1797.0 |
| 26 | 7123591597213.7 | 33300.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1794.1 |
| 27 | 7123591632308.3 | 33315.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1813.7 |
| 28 | 7123591667437.2 | 33278.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1864.8 |
| 29 | 7123591702580.4 | 33233.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1797.8 |
| 30 | 7123591737611.7 | 33323.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1800.0 |
| 31 | 7123591772735.3 | 33366.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1797.1 |
| 32 | 7123591807898.7 | 33361.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1794.2 |
| 33 | 7123591843054.1 | 33368.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1825.1 |
| 34 | 7123591878247.8 | 33277.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1799.1 |
| 35 | 7123591913324.1 | 33405.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1792.9 |
| 36 | 7123591948522.0 | 33307.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1797.9 |
| 37 | 7123591983627.6 | 33357.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1788.3 |
| 38 | 7123592018772.8 | 33296.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1790.0 |
| 39 | 7123592053859.5 | 33336.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1800.7 |
| 40 | 7123592088996.2 | 33331.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 1407.4 |
| user_annotation | `execute_context_0(0)_generation_8(8)` | 40 | 1303.2 |
| cpu_op | `aten::copy_` | 720 | 1189.8 |
| cpu_op | `aten::to` | 360 | 1184.1 |
| cpu_op | `aten::_to_copy` | 200 | 1183.7 |
| cpu_op | `vllm::all_gather` | 40 | 12.9 |
| cpu_op | `record_param_comms` | 80 | 10.5 |
| cpu_op | `vllm::all_reduce` | 40 | 8.0 |
| cpu_op | `c10d::_allgather_base_` | 40 | 7.7 |
| cpu_op | `Torch-Compiled Region: 0/0` | 40 | 7.6 |
| user_annotation | `xccl:_all_gather_base` | 40 | 6.6 |
| cpu_op | `aten::slice` | 1760 | 5.9 |
| cpu_op | `c10d::allreduce_` | 40 | 4.7 |
| cpu_op | `aten::index` | 120 | 4.6 |
| cpu_op | `aten::linear` | 40 | 4.3 |
| cpu_op | `## Call CompiledFxGraph f2gwet7wwuii2zgynr4ecq4jlliaenfwmj5mcz3xpw6wqrqrq7f6 ##` | 40 | 4.3 |
| cpu_op | `aten::matmul` | 40 | 4.0 |
| cpu_op | `aten::mm` | 40 | 3.9 |
| user_annotation | `xccl:all_reduce` | 40 | 3.3 |
| cpu_op | `aten::fill_` | 360 | 3.0 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
