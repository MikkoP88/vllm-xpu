# Trace dec1_rank1.1797950306489614520.pt.trace.json.gz

Events: 11771 total, 11761 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1217.0 |
| cpu_op | 11640 | 3231.5 |
| user_annotation | 120 | 1155.7 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 1217.0 |
| user_annotation | execute_context_0(0)_generation_1(1) | 40 | 1149.9 |
| cpu_op | aten::copy_ | 720 | 1047.3 |
| cpu_op | aten::to | 400 | 1043.5 |
| cpu_op | aten::_to_copy | 200 | 1043.1 |
| cpu_op | Torch-Compiled Region: 0/1 | 40 | 8.5 |
| cpu_op | vllm::all_gather | 40 | 7.3 |
| cpu_op | vllm::all_reduce | 40 | 6.7 |
| cpu_op | record_param_comms | 80 | 6.4 |
| cpu_op | aten::slice | 1760 | 5.7 |
| cpu_op | ## Call CompiledFxGraph fupctrv5xbkrie45of27tbwlhfwc52lfejcfzkgyt7re4btxf6mu ## | 40 | 5.5 |
| cpu_op | aten::index | 120 | 5.0 |
| cpu_op | aten::linear | 40 | 4.6 |
| cpu_op | aten::matmul | 40 | 4.2 |
| cpu_op | c10d::_allgather_base_ | 40 | 4.2 |
| cpu_op | aten::mm | 40 | 4.2 |
| cpu_op | c10d::allreduce_ | 40 | 4.0 |
| user_annotation | xccl:_all_gather_base | 40 | 3.0 |
| user_annotation | xccl:all_reduce | 40 | 2.8 |
| cpu_op | aten::fill_ | 320 | 2.7 |

## Totals

- mean_period_us: 30370.8
- median_period_us: 30982.0
- min_period_us: 5673.7
- max_period_us: 32476.8
- mean_span_us: 28747.9
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 1639.7
- max_gap_us: 1957.4
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093279240259.5 | 3716.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1957.4 |
| 2 | 7093279245933.2 | 30664.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1812.0 |
| 3 | 7093279278410.0 | 29561.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1653.7 |
| 4 | 7093279309625.5 | 29441.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1625.5 |
| 5 | 7093279340692.5 | 29362.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1634.7 |
| 6 | 7093279371690.1 | 29407.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1601.7 |
| 7 | 7093279402698.8 | 29304.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1672.7 |
| 8 | 7093279433675.8 | 29283.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1613.3 |
| 9 | 7093279464572.8 | 29382.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1618.5 |
| 10 | 7093279495573.6 | 29334.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1623.5 |
| 11 | 7093279526531.2 | 29349.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1615.5 |
| 12 | 7093279557496.1 | 29297.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1620.7 |
| 13 | 7093279588414.7 | 29452.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1623.6 |
| 14 | 7093279619491.1 | 29338.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1688.5 |
| 15 | 7093279650517.9 | 29297.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1612.3 |
| 16 | 7093279681427.4 | 29387.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1621.6 |
| 17 | 7093279712436.4 | 29243.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1614.7 |
| 18 | 7093279743294.3 | 29365.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1611.2 |
| 19 | 7093279774271.1 | 29338.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1608.5 |
| 20 | 7093279805217.7 | 29386.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1609.3 |
| 21 | 7093279836213.7 | 29299.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1698.8 |
| 22 | 7093279867211.9 | 29233.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1623.1 |
| 23 | 7093279898068.2 | 29439.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1626.0 |
| 24 | 7093279929133.8 | 29332.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1613.1 |
| 25 | 7093279960079.7 | 29409.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1611.5 |
| 26 | 7093279991100.7 | 29321.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1614.5 |
| 27 | 7093280022036.9 | 29393.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1617.9 |
| 28 | 7093280053047.8 | 29343.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1679.6 |
| 29 | 7093280084071.0 | 29233.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1668.8 |
| 30 | 7093280114973.2 | 29345.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1606.2 |
| 31 | 7093280145924.5 | 29348.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1604.5 |
| 32 | 7093280176877.2 | 29410.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1628.5 |
| 33 | 7093280207916.3 | 29419.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1611.8 |
| 34 | 7093280238947.3 | 29437.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1619.2 |
| 35 | 7093280270003.6 | 29252.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1671.1 |
| 36 | 7093280300926.8 | 29275.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1604.5 |
| 37 | 7093280331807.3 | 29370.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1611.9 |
| 38 | 7093280362789.2 | 29323.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1603.7 |
| 39 | 7093280393715.9 | 29409.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1596.2 |
| 40 | 7093280424722.0 | 29403.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 1217.0 |
| user_annotation | execute_context_0(0)_generation_1(1) | 40 | 1149.9 |
| cpu_op | aten::copy_ | 720 | 1047.3 |
| cpu_op | aten::to | 400 | 1043.5 |
| cpu_op | aten::_to_copy | 200 | 1043.1 |
| cpu_op | Torch-Compiled Region: 0/1 | 40 | 8.5 |
| cpu_op | vllm::all_gather | 40 | 7.3 |
| cpu_op | vllm::all_reduce | 40 | 6.7 |
| cpu_op | record_param_comms | 80 | 6.4 |
| cpu_op | aten::slice | 1760 | 5.7 |
| cpu_op | ## Call CompiledFxGraph fupctrv5xbkrie45of27tbwlhfwc52lfejcfzkgyt7re4btxf6mu ## | 40 | 5.5 |
| cpu_op | aten::index | 120 | 5.0 |
| cpu_op | aten::linear | 40 | 4.6 |
| cpu_op | aten::matmul | 40 | 4.2 |
| cpu_op | c10d::_allgather_base_ | 40 | 4.2 |
| cpu_op | aten::mm | 40 | 4.2 |
| cpu_op | c10d::allreduce_ | 40 | 4.0 |
| user_annotation | xccl:_all_gather_base | 40 | 3.0 |
| user_annotation | xccl:all_reduce | 40 | 2.8 |
| cpu_op | aten::fill_ | 320 | 2.7 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
