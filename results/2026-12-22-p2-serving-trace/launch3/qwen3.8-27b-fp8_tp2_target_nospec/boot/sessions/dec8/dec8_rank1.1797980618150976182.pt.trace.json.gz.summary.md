# Trace dec8_rank1.1797980618150976182.pt.trace.json.gz

Events: 11811 total, 11801 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1407.4 |
| cpu_op | 11680 | 3682.4 |
| user_annotation | 120 | 1314.3 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 1407.4 |
| user_annotation | `execute_context_0(0)_generation_8(8)` | 40 | 1301.6 |
| cpu_op | `aten::copy_` | 720 | 1190.1 |
| cpu_op | `aten::to` | 360 | 1184.1 |
| cpu_op | `aten::_to_copy` | 200 | 1183.7 |
| cpu_op | `vllm::all_gather` | 40 | 15.8 |
| cpu_op | `record_param_comms` | 80 | 13.3 |
| cpu_op | `c10d::_allgather_base_` | 40 | 10.6 |
| user_annotation | `xccl:_all_gather_base` | 40 | 9.4 |
| cpu_op | `vllm::all_reduce` | 40 | 7.9 |
| cpu_op | `Torch-Compiled Region: 0/0` | 40 | 7.6 |
| cpu_op | `aten::slice` | 1760 | 5.8 |
| cpu_op | `c10d::allreduce_` | 40 | 4.7 |
| cpu_op | `aten::index` | 120 | 4.6 |
| cpu_op | `## Call CompiledFxGraph fiezjegmwvcy7pbz2w6pwgmcizkd4iyj4r2dojuqlq4dpaymfvdf ##` | 40 | 4.2 |
| cpu_op | `aten::linear` | 40 | 4.2 |
| cpu_op | `aten::matmul` | 40 | 3.9 |
| cpu_op | `aten::mm` | 40 | 3.8 |
| user_annotation | `xccl:all_reduce` | 40 | 3.3 |
| cpu_op | `aten::fill_` | 360 | 2.9 |

## Totals

- mean_period_us: 34387.5
- median_period_us: 35119.1
- min_period_us: 4996.9
- max_period_us: 36382.3
- mean_span_us: 32541.1
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 1865.6
- max_gap_us: 2406.8
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123590747880.4 | 3182.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1814.5 |
| 2 | 7123590752877.3 | 33312.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 2406.8 |
| 3 | 7123590788596.4 | 33125.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 2001.7 |
| 4 | 7123590823723.6 | 33262.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1846.4 |
| 5 | 7123590858832.2 | 33259.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1877.3 |
| 6 | 7123590893968.9 | 33233.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1831.4 |
| 7 | 7123590929034.1 | 33221.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1853.6 |
| 8 | 7123590964108.7 | 33305.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1842.7 |
| 9 | 7123590999256.7 | 34421.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1960.9 |
| 10 | 7123591035639.0 | 33170.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1892.1 |
| 11 | 7123591070701.2 | 33169.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1852.7 |
| 12 | 7123591105723.4 | 33196.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1843.2 |
| 13 | 7123591140762.6 | 33230.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1844.3 |
| 14 | 7123591175837.1 | 33251.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1845.3 |
| 15 | 7123591210933.3 | 33189.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1809.8 |
| 16 | 7123591245933.0 | 33334.1 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1834.6 |
| 17 | 7123591281101.6 | 33267.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1829.8 |
| 18 | 7123591316198.4 | 33354.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1764.3 |
| 19 | 7123591351317.6 | 33345.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1822.6 |
| 20 | 7123591386485.8 | 33339.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1877.3 |
| 21 | 7123591421702.5 | 33235.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1856.9 |
| 22 | 7123591456794.8 | 33226.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1822.3 |
| 23 | 7123591491843.4 | 33323.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1827.0 |
| 24 | 7123591526994.4 | 33260.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1832.6 |
| 25 | 7123591562087.1 | 33283.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1843.2 |
| 26 | 7123591597213.9 | 33264.9 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1872.5 |
| 27 | 7123591632351.2 | 33262.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1823.6 |
| 28 | 7123591667437.3 | 33238.0 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1903.4 |
| 29 | 7123591702578.8 | 33169.4 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1862.8 |
| 30 | 7123591737610.9 | 33277.5 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1841.1 |
| 31 | 7123591772729.6 | 33361.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1808.0 |
| 32 | 7123591807899.3 | 33333.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1816.2 |
| 33 | 7123591843049.1 | 33325.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1865.6 |
| 34 | 7123591878240.5 | 33246.3 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1877.7 |
| 35 | 7123591913364.6 | 33263.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1891.1 |
| 36 | 7123591948519.5 | 33261.7 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1845.0 |
| 37 | 7123591983626.2 | 33269.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1876.0 |
| 38 | 7123592018771.9 | 33278.8 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1806.8 |
| 39 | 7123592053857.5 | 33302.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | 1834.6 |
| 40 | 7123592088994.7 | 33285.6 | 0 | 0 | 8 | 8 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 1407.4 |
| user_annotation | `execute_context_0(0)_generation_8(8)` | 40 | 1301.6 |
| cpu_op | `aten::copy_` | 720 | 1190.1 |
| cpu_op | `aten::to` | 360 | 1184.1 |
| cpu_op | `aten::_to_copy` | 200 | 1183.7 |
| cpu_op | `vllm::all_gather` | 40 | 15.8 |
| cpu_op | `record_param_comms` | 80 | 13.3 |
| cpu_op | `c10d::_allgather_base_` | 40 | 10.6 |
| user_annotation | `xccl:_all_gather_base` | 40 | 9.4 |
| cpu_op | `vllm::all_reduce` | 40 | 7.9 |
| cpu_op | `Torch-Compiled Region: 0/0` | 40 | 7.6 |
| cpu_op | `aten::slice` | 1760 | 5.8 |
| cpu_op | `c10d::allreduce_` | 40 | 4.7 |
| cpu_op | `aten::index` | 120 | 4.6 |
| cpu_op | `## Call CompiledFxGraph fiezjegmwvcy7pbz2w6pwgmcizkd4iyj4r2dojuqlq4dpaymfvdf ##` | 40 | 4.2 |
| cpu_op | `aten::linear` | 40 | 4.2 |
| cpu_op | `aten::matmul` | 40 | 3.9 |
| cpu_op | `aten::mm` | 40 | 3.8 |
| user_annotation | `xccl:all_reduce` | 40 | 3.3 |
| cpu_op | `aten::fill_` | 360 | 2.9 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
