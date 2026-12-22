# Trace dec1_rank0.1797950306490471760.pt.trace.json.gz

Events: 11771 total, 11761 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1217.2 |
| cpu_op | 11640 | 3223.8 |
| user_annotation | 120 | 1154.9 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 1217.2 |
| user_annotation | execute_context_0(0)_generation_1(1) | 40 | 1149.0 |
| cpu_op | aten::copy_ | 720 | 1044.5 |
| cpu_op | aten::to | 400 | 1040.7 |
| cpu_op | aten::_to_copy | 200 | 1040.2 |
| cpu_op | Torch-Compiled Region: 0/1 | 40 | 8.7 |
| cpu_op | vllm::all_gather | 40 | 7.4 |
| cpu_op | vllm::all_reduce | 40 | 6.8 |
| cpu_op | record_param_comms | 80 | 6.6 |
| cpu_op | aten::slice | 1760 | 5.8 |
| cpu_op | ## Call CompiledFxGraph fndqph6g344z2jrppbwj7bvdigwdgre74eptodd7sypkaulh6dae ## | 40 | 5.6 |
| cpu_op | aten::index | 120 | 5.0 |
| cpu_op | aten::linear | 40 | 4.6 |
| cpu_op | aten::matmul | 40 | 4.3 |
| cpu_op | c10d::_allgather_base_ | 40 | 4.3 |
| cpu_op | aten::mm | 40 | 4.2 |
| cpu_op | c10d::allreduce_ | 40 | 4.1 |
| user_annotation | xccl:_all_gather_base | 40 | 3.1 |
| user_annotation | xccl:all_reduce | 40 | 2.9 |
| cpu_op | aten::fill_ | 320 | 2.7 |

## Totals

- mean_period_us: 30375.7
- median_period_us: 30996.2
- min_period_us: 4854.5
- max_period_us: 33485.9
- mean_span_us: 28723.9
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 1666.4
- max_gap_us: 1848.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093279240227.7 | 3104.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1749.6 |
| 2 | 7093279245082.1 | 31637.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1848.9 |
| 3 | 7093279278568.1 | 29464.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1684.5 |
| 4 | 7093279309716.9 | 29396.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1672.0 |
| 5 | 7093279340785.1 | 29344.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1624.3 |
| 6 | 7093279371753.4 | 29383.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1640.0 |
| 7 | 7093279402777.1 | 29287.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1715.7 |
| 8 | 7093279433780.6 | 29235.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1648.6 |
| 9 | 7093279464664.2 | 29358.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1656.0 |
| 10 | 7093279495679.1 | 29278.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1647.3 |
| 11 | 7093279526604.7 | 29327.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1635.3 |
| 12 | 7093279557567.3 | 29338.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1658.0 |
| 13 | 7093279588563.5 | 29366.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1666.3 |
| 14 | 7093279619596.0 | 29300.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1721.9 |
| 15 | 7093279650617.9 | 29227.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1653.4 |
| 16 | 7093279681499.1 | 29313.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1632.6 |
| 17 | 7093279712445.6 | 29281.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1641.7 |
| 18 | 7093279743368.3 | 29377.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1702.2 |
| 19 | 7093279774448.5 | 29211.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1628.5 |
| 20 | 7093279805288.7 | 29375.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1654.7 |
| 21 | 7093279836319.1 | 29261.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1719.3 |
| 22 | 7093279867300.2 | 29242.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1659.2 |
| 23 | 7093279898202.0 | 29370.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1643.9 |
| 24 | 7093279929216.1 | 29317.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1660.3 |
| 25 | 7093279960194.3 | 29380.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1649.8 |
| 26 | 7093279991224.5 | 29249.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1669.8 |
| 27 | 7093280022143.7 | 29359.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1634.8 |
| 28 | 7093280053137.7 | 29287.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1718.1 |
| 29 | 7093280084143.7 | 29220.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1645.2 |
| 30 | 7093280115008.9 | 29381.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1625.4 |
| 31 | 7093280146015.2 | 29324.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1666.9 |
| 32 | 7093280177006.7 | 29403.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1639.0 |
| 33 | 7093280208049.4 | 29319.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1657.2 |
| 34 | 7093280239026.6 | 29368.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1634.9 |
| 35 | 7093280270029.8 | 29277.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1729.9 |
| 36 | 7093280301037.1 | 29197.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1641.3 |
| 37 | 7093280331876.3 | 29360.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1652.7 |
| 38 | 7093280362889.8 | 29290.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1623.7 |
| 39 | 7093280393803.7 | 29439.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 1637.1 |
| 40 | 7093280424880.6 | 29294.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 1217.2 |
| user_annotation | execute_context_0(0)_generation_1(1) | 40 | 1149.0 |
| cpu_op | aten::copy_ | 720 | 1044.5 |
| cpu_op | aten::to | 400 | 1040.7 |
| cpu_op | aten::_to_copy | 200 | 1040.2 |
| cpu_op | Torch-Compiled Region: 0/1 | 40 | 8.7 |
| cpu_op | vllm::all_gather | 40 | 7.4 |
| cpu_op | vllm::all_reduce | 40 | 6.8 |
| cpu_op | record_param_comms | 80 | 6.6 |
| cpu_op | aten::slice | 1760 | 5.8 |
| cpu_op | ## Call CompiledFxGraph fndqph6g344z2jrppbwj7bvdigwdgre74eptodd7sypkaulh6dae ## | 40 | 5.6 |
| cpu_op | aten::index | 120 | 5.0 |
| cpu_op | aten::linear | 40 | 4.6 |
| cpu_op | aten::matmul | 40 | 4.3 |
| cpu_op | c10d::_allgather_base_ | 40 | 4.3 |
| cpu_op | aten::mm | 40 | 4.2 |
| cpu_op | c10d::allreduce_ | 40 | 4.1 |
| user_annotation | xccl:_all_gather_base | 40 | 3.1 |
| user_annotation | xccl:all_reduce | 40 | 2.9 |
| cpu_op | aten::fill_ | 320 | 2.7 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
