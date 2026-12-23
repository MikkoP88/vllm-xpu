# Trace dec1_rank1.1797980574832093787.pt.trace.json.gz

Events: 11771 total, 11761 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1219.4 |
| cpu_op | 11640 | 3234.6 |
| user_annotation | 120 | 1157.7 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 1219.4 |
| user_annotation | `execute_context_0(0)_generation_1(1)` | 40 | 1151.9 |
| cpu_op | `aten::copy_` | 720 | 1048.3 |
| cpu_op | `aten::to` | 400 | 1044.3 |
| cpu_op | `aten::_to_copy` | 200 | 1043.8 |
| cpu_op | `Torch-Compiled Region: 0/1` | 40 | 8.5 |
| cpu_op | `vllm::all_gather` | 40 | 7.2 |
| cpu_op | `vllm::all_reduce` | 40 | 6.8 |
| cpu_op | `record_param_comms` | 80 | 6.4 |
| cpu_op | `aten::slice` | 1760 | 5.9 |
| cpu_op | `## Call CompiledFxGraph fupctrv5xbkrie45of27tbwlhfwc52lfejcfzkgyt7re4btxf6mu ##` | 40 | 5.5 |
| cpu_op | `aten::index` | 120 | 4.9 |
| cpu_op | `aten::linear` | 40 | 4.6 |
| cpu_op | `aten::matmul` | 40 | 4.2 |
| cpu_op | `aten::mm` | 40 | 4.2 |
| cpu_op | `c10d::_allgather_base_` | 40 | 4.2 |
| cpu_op | `c10d::allreduce_` | 40 | 4.0 |
| user_annotation | `xccl:_all_gather_base` | 40 | 3.0 |
| user_annotation | `xccl:all_reduce` | 40 | 2.8 |
| cpu_op | `aten::fill_` | 320 | 2.7 |

## Totals

- mean_period_us: 30433.8
- median_period_us: 31033.8
- min_period_us: 5757.1
- max_period_us: 32408.0
- mean_span_us: 28798.1
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 1648.0
- max_gap_us: 1955.6
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123547579890.5 | 3801.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1955.6 |
| 2 | 7123547585647.6 | 30660.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1747.4 |
| 3 | 7123547618055.7 | 29693.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1671.3 |
| 4 | 7123547649420.6 | 29490.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1629.0 |
| 5 | 7123547680540.3 | 29380.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1631.4 |
| 6 | 7123547711551.7 | 29427.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1608.3 |
| 7 | 7123547742587.3 | 29366.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1672.3 |
| 8 | 7123547773625.9 | 29253.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1621.9 |
| 9 | 7123547804501.6 | 29473.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1625.8 |
| 10 | 7123547835600.7 | 29326.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1612.9 |
| 11 | 7123547866540.3 | 29425.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1610.3 |
| 12 | 7123547897576.4 | 29417.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1616.3 |
| 13 | 7123547928610.2 | 29485.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1669.0 |
| 14 | 7123547959764.4 | 29329.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1679.4 |
| 15 | 7123547990773.4 | 29307.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1610.7 |
| 16 | 7123548021691.1 | 29368.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1628.9 |
| 17 | 7123548052688.0 | 29319.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1613.4 |
| 18 | 7123548083620.5 | 29429.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1614.9 |
| 19 | 7123548114665.2 | 30110.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1833.8 |
| 20 | 7123548146609.1 | 29284.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1665.7 |
| 21 | 7123548177559.1 | 29408.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1718.4 |
| 22 | 7123548208685.7 | 29175.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1626.7 |
| 23 | 7123548239488.2 | 29414.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1612.0 |
| 24 | 7123548270514.8 | 29416.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1614.5 |
| 25 | 7123548301546.2 | 29452.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1618.0 |
| 26 | 7123548332617.0 | 29304.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1615.8 |
| 27 | 7123548363537.6 | 29468.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1602.8 |
| 28 | 7123548394608.7 | 29360.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1675.9 |
| 29 | 7123548425645.1 | 29365.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1609.5 |
| 30 | 7123548456620.2 | 29455.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1606.8 |
| 31 | 7123548487682.0 | 29276.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1614.7 |
| 32 | 7123548518572.7 | 29434.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1604.2 |
| 33 | 7123548549611.3 | 29312.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1610.8 |
| 34 | 7123548580534.1 | 29424.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1605.0 |
| 35 | 7123548611563.8 | 29344.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1702.1 |
| 36 | 7123548642610.0 | 29313.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1615.3 |
| 37 | 7123548673539.1 | 29394.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1624.5 |
| 38 | 7123548704558.4 | 29456.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1610.5 |
| 39 | 7123548735625.0 | 29518.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1664.6 |
| 40 | 7123548766808.3 | 29277.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | `PyTorch Profiler (0)` | 1 | 1219.4 |
| user_annotation | `execute_context_0(0)_generation_1(1)` | 40 | 1151.9 |
| cpu_op | `aten::copy_` | 720 | 1048.3 |
| cpu_op | `aten::to` | 400 | 1044.3 |
| cpu_op | `aten::_to_copy` | 200 | 1043.8 |
| cpu_op | `Torch-Compiled Region: 0/1` | 40 | 8.5 |
| cpu_op | `vllm::all_gather` | 40 | 7.2 |
| cpu_op | `vllm::all_reduce` | 40 | 6.8 |
| cpu_op | `record_param_comms` | 80 | 6.4 |
| cpu_op | `aten::slice` | 1760 | 5.9 |
| cpu_op | `## Call CompiledFxGraph fupctrv5xbkrie45of27tbwlhfwc52lfejcfzkgyt7re4btxf6mu ##` | 40 | 5.5 |
| cpu_op | `aten::index` | 120 | 4.9 |
| cpu_op | `aten::linear` | 40 | 4.6 |
| cpu_op | `aten::matmul` | 40 | 4.2 |
| cpu_op | `aten::mm` | 40 | 4.2 |
| cpu_op | `c10d::_allgather_base_` | 40 | 4.2 |
| cpu_op | `c10d::allreduce_` | 40 | 4.0 |
| user_annotation | `xccl:_all_gather_base` | 40 | 3.0 |
| user_annotation | `xccl:all_reduce` | 40 | 2.8 |
| cpu_op | `aten::fill_` | 320 | 2.7 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
