# Trace dec8_rank0.1797950349738233292.pt.trace.json.gz

Events: 11811 total, 11801 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1405.4 |
| cpu_op | 11680 | 3672.5 |
| user_annotation | 120 | 1311.4 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 1405.4 |
| user_annotation | execute_context_0(0)_generation_8(8) | 40 | 1301.9 |
| cpu_op | aten::copy_ | 720 | 1190.1 |
| cpu_op | aten::to | 360 | 1184.2 |
| cpu_op | aten::_to_copy | 200 | 1183.9 |
| cpu_op | vllm::all_gather | 40 | 12.5 |
| cpu_op | record_param_comms | 80 | 10.1 |
| cpu_op | vllm::all_reduce | 40 | 7.9 |
| cpu_op | Torch-Compiled Region: 0/0 | 40 | 7.6 |
| cpu_op | c10d::_allgather_base_ | 40 | 7.4 |
| user_annotation | xccl:_all_gather_base | 40 | 6.2 |
| cpu_op | aten::slice | 1760 | 5.6 |
| cpu_op | c10d::allreduce_ | 40 | 4.7 |
| cpu_op | aten::index | 120 | 4.6 |
| cpu_op | aten::linear | 40 | 4.3 |
| cpu_op | ## Call CompiledFxGraph f2gwet7wwuii2zgynr4ecq4jlliaenfwmj5mcz3xpw6wqrqrq7f6 ## | 40 | 4.2 |
| cpu_op | aten::matmul | 40 | 4.0 |
| cpu_op | aten::mm | 40 | 3.9 |
| user_annotation | xccl:all_reduce | 40 | 3.3 |
| cpu_op | aten::fill_ | 360 | 2.9 |

## Totals

- mean_period_us: 34337.5
- median_period_us: 35088.9
- min_period_us: 4903.1
- max_period_us: 35797.7
- mean_span_us: 32546.7
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 1811.2
- max_gap_us: 2015.6
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093322338030.4 | 3119.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1783.7 |
| 2 | 7093322342933.5 | 33782.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 2015.6 |
| 3 | 7093322378731.2 | 33283.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1896.3 |
| 4 | 7093322413911.4 | 33287.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1831.8 |
| 5 | 7093322449030.2 | 33277.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1805.6 |
| 6 | 7093322484113.4 | 33351.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1888.8 |
| 7 | 7093322519353.4 | 33153.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1814.9 |
| 8 | 7093322554321.5 | 33228.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1796.9 |
| 9 | 7093322589346.3 | 33275.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1794.7 |
| 10 | 7093322624416.2 | 33255.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1813.3 |
| 11 | 7093322659485.3 | 33235.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1801.4 |
| 12 | 7093322694521.8 | 33244.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1849.5 |
| 13 | 7093322729615.8 | 33249.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1789.7 |
| 14 | 7093322764655.4 | 33256.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1873.7 |
| 15 | 7093322799785.7 | 33219.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1787.8 |
| 16 | 7093322834792.7 | 33320.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1773.2 |
| 17 | 7093322869886.7 | 33295.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1805.5 |
| 18 | 7093322904987.3 | 33262.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1838.3 |
| 19 | 7093322940088.1 | 33228.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1787.4 |
| 20 | 7093322975104.1 | 33301.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1796.8 |
| 21 | 7093323010202.3 | 33235.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1820.9 |
| 22 | 7093323045258.7 | 33214.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1792.5 |
| 23 | 7093323080266.0 | 33276.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1789.5 |
| 24 | 7093323115332.4 | 33264.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1795.6 |
| 25 | 7093323150392.4 | 33503.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1792.8 |
| 26 | 7093323185688.6 | 33274.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1784.7 |
| 27 | 7093323220747.8 | 33285.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1786.3 |
| 28 | 7093323255819.5 | 33316.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1775.1 |
| 29 | 7093323290911.1 | 33317.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1822.6 |
| 30 | 7093323326051.0 | 33256.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1786.8 |
| 31 | 7093323361094.7 | 33264.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1797.8 |
| 32 | 7093323396157.2 | 33352.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1788.8 |
| 33 | 7093323431298.1 | 33301.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1813.2 |
| 34 | 7093323466412.5 | 33316.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1795.8 |
| 35 | 7093323501525.1 | 33288.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1780.2 |
| 36 | 7093323536593.9 | 33299.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1789.5 |
| 37 | 7093323571682.8 | 33333.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1780.3 |
| 38 | 7093323606796.9 | 33413.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1795.8 |
| 39 | 7093323642006.4 | 33382.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1804.6 |
| 40 | 7093323677193.7 | 33343.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 1405.4 |
| user_annotation | execute_context_0(0)_generation_8(8) | 40 | 1301.9 |
| cpu_op | aten::copy_ | 720 | 1190.1 |
| cpu_op | aten::to | 360 | 1184.2 |
| cpu_op | aten::_to_copy | 200 | 1183.9 |
| cpu_op | vllm::all_gather | 40 | 12.5 |
| cpu_op | record_param_comms | 80 | 10.1 |
| cpu_op | vllm::all_reduce | 40 | 7.9 |
| cpu_op | Torch-Compiled Region: 0/0 | 40 | 7.6 |
| cpu_op | c10d::_allgather_base_ | 40 | 7.4 |
| user_annotation | xccl:_all_gather_base | 40 | 6.2 |
| cpu_op | aten::slice | 1760 | 5.6 |
| cpu_op | c10d::allreduce_ | 40 | 4.7 |
| cpu_op | aten::index | 120 | 4.6 |
| cpu_op | aten::linear | 40 | 4.3 |
| cpu_op | ## Call CompiledFxGraph f2gwet7wwuii2zgynr4ecq4jlliaenfwmj5mcz3xpw6wqrqrq7f6 ## | 40 | 4.2 |
| cpu_op | aten::matmul | 40 | 4.0 |
| cpu_op | aten::mm | 40 | 3.9 |
| user_annotation | xccl:all_reduce | 40 | 3.3 |
| cpu_op | aten::fill_ | 360 | 2.9 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
