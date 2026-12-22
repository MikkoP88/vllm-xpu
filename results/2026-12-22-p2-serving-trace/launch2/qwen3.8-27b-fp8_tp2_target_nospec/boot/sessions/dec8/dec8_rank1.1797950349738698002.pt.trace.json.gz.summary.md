# Trace dec8_rank1.1797950349738698002.pt.trace.json.gz

Events: 11811 total, 11801 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1405.4 |
| cpu_op | 11680 | 3687.9 |
| user_annotation | 120 | 1313.4 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 1405.4 |
| user_annotation | execute_context_0(0)_generation_8(8) | 40 | 1298.9 |
| cpu_op | aten::copy_ | 720 | 1190.5 |
| cpu_op | aten::to | 360 | 1184.9 |
| cpu_op | aten::_to_copy | 200 | 1184.5 |
| cpu_op | vllm::all_gather | 40 | 17.5 |
| cpu_op | record_param_comms | 80 | 15.1 |
| cpu_op | c10d::_allgather_base_ | 40 | 12.5 |
| user_annotation | xccl:_all_gather_base | 40 | 11.3 |
| cpu_op | vllm::all_reduce | 40 | 7.8 |
| cpu_op | Torch-Compiled Region: 0/0 | 40 | 7.4 |
| cpu_op | aten::slice | 1760 | 5.8 |
| cpu_op | c10d::allreduce_ | 40 | 4.6 |
| cpu_op | aten::index | 120 | 4.5 |
| cpu_op | ## Call CompiledFxGraph fiezjegmwvcy7pbz2w6pwgmcizkd4iyj4r2dojuqlq4dpaymfvdf ## | 40 | 4.2 |
| cpu_op | aten::linear | 40 | 4.2 |
| cpu_op | aten::matmul | 40 | 3.8 |
| cpu_op | aten::mm | 40 | 3.8 |
| user_annotation | xccl:all_reduce | 40 | 3.2 |
| cpu_op | aten::fill_ | 360 | 2.9 |

## Totals

- mean_period_us: 34337.3
- median_period_us: 35087.1
- min_period_us: 4889.2
- max_period_us: 35688.6
- mean_span_us: 32472.4
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 1885.0
- max_gap_us: 2398.6
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093322338030.6 | 3025.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1864.2 |
| 2 | 7093322342919.7 | 33290.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 2398.6 |
| 3 | 7093322378608.3 | 33129.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 2110.3 |
| 4 | 7093322413847.7 | 33194.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1959.6 |
| 5 | 7093322449001.6 | 33188.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1956.7 |
| 6 | 7093322484147.0 | 33195.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1960.1 |
| 7 | 7093322519303.0 | 33136.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1881.3 |
| 8 | 7093322554320.9 | 33175.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1843.3 |
| 9 | 7093322589340.0 | 33221.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1851.8 |
| 10 | 7093322624413.0 | 33205.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1851.6 |
| 11 | 7093322659469.9 | 33252.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1831.5 |
| 12 | 7093322694554.2 | 33184.2 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1868.6 |
| 13 | 7093322729607.0 | 33238.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1808.0 |
| 14 | 7093322764653.4 | 33196.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1923.6 |
| 15 | 7093322799773.8 | 33127.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1884.3 |
| 16 | 7093322834785.5 | 33229.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1866.0 |
| 17 | 7093322869881.0 | 33225.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1863.7 |
| 18 | 7093322904970.4 | 33224.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1837.2 |
| 19 | 7093322940032.5 | 33216.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1853.9 |
| 20 | 7093322975102.9 | 33236.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1850.5 |
| 21 | 7093323010190.0 | 33191.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1908.9 |
| 22 | 7093323045290.4 | 33161.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1810.9 |
| 23 | 7093323080263.0 | 33261.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1806.9 |
| 24 | 7093323115331.4 | 33276.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1781.6 |
| 25 | 7093323150388.9 | 33217.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 2073.7 |
| 26 | 7093323185680.1 | 33225.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1837.0 |
| 27 | 7093323220742.1 | 33194.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1874.4 |
| 28 | 7093323255810.9 | 33220.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1877.5 |
| 29 | 7093323290909.0 | 33216.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1878.7 |
| 30 | 7093323326003.6 | 33238.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1840.1 |
| 31 | 7093323361082.6 | 33219.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1838.6 |
| 32 | 7093323396140.8 | 33306.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1848.9 |
| 33 | 7093323431295.7 | 33257.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1853.0 |
| 34 | 7093323466406.1 | 33302.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1809.1 |
| 35 | 7093323501517.3 | 33280.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1789.6 |
| 36 | 7093323536587.3 | 33290.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1799.3 |
| 37 | 7093323571677.4 | 33302.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1809.4 |
| 38 | 7093323606789.7 | 33293.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1913.5 |
| 39 | 7093323641996.3 | 33288.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1899.8 |
| 40 | 7093323677184.1 | 33256.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 1405.4 |
| user_annotation | execute_context_0(0)_generation_8(8) | 40 | 1298.9 |
| cpu_op | aten::copy_ | 720 | 1190.5 |
| cpu_op | aten::to | 360 | 1184.9 |
| cpu_op | aten::_to_copy | 200 | 1184.5 |
| cpu_op | vllm::all_gather | 40 | 17.5 |
| cpu_op | record_param_comms | 80 | 15.1 |
| cpu_op | c10d::_allgather_base_ | 40 | 12.5 |
| user_annotation | xccl:_all_gather_base | 40 | 11.3 |
| cpu_op | vllm::all_reduce | 40 | 7.8 |
| cpu_op | Torch-Compiled Region: 0/0 | 40 | 7.4 |
| cpu_op | aten::slice | 1760 | 5.8 |
| cpu_op | c10d::allreduce_ | 40 | 4.6 |
| cpu_op | aten::index | 120 | 4.5 |
| cpu_op | ## Call CompiledFxGraph fiezjegmwvcy7pbz2w6pwgmcizkd4iyj4r2dojuqlq4dpaymfvdf ## | 40 | 4.2 |
| cpu_op | aten::linear | 40 | 4.2 |
| cpu_op | aten::matmul | 40 | 3.8 |
| cpu_op | aten::mm | 40 | 3.8 |
| user_annotation | xccl:all_reduce | 40 | 3.2 |
| cpu_op | aten::fill_ | 360 | 2.9 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
