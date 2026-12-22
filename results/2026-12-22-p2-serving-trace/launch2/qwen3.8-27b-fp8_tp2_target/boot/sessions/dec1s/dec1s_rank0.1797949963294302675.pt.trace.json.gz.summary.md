# Trace dec1s_rank0.1797949963294302675.pt.trace.json.gz

Events: 124653 total, 124639 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1753.7 |
| cpu_op | 21160 | 2043.7 |
| python_function | 103358 | 83659.8 |
| user_annotation | 120 | 502.4 |

python_function events: 103358.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | threading.py(1045): _bootstrap | 5 | 8767.7 |
| python_function | threading.py(1083): _bootstrap_inner | 5 | 8767.7 |
| python_function | threading.py(1025): run | 3 | 5260.6 |
| python_function | torch/utils/_contextlib.py(154): inference_mode | 241 | 4590.3 |
| python_function | tqdm/_monitor.py(69): run | 2 | 3507.1 |
| python_function | threading.py(671): wait | 2 | 3150.6 |
| python_function | threading.py(376): wait | 2 | 3150.6 |
| python_function | threading.py(337): wait | 81 | 2063.9 |
| Trace | PyTorch Profiler (0) | 1 | 1753.7 |
| python_function | vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor | 1 | 1753.6 |
| python_function | multiprocessing/connection.py(261): recv | 1 | 1753.5 |
| python_function | multiprocessing/connection.py(452): _recv_bytes | 1 | 1753.5 |
| python_function | multiprocessing/connection.py(417): _recv | 1 | 1753.5 |
| python_function | vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop | 1 | 1753.5 |
| python_function | vllm/usage/usage_lib.py(173): _report_usage_worker | 1 | 1753.5 |
| python_function | vllm/usage/usage_lib.py(255): _report_continuous_usage | 1 | 1753.5 |
| python_function | <string>(1): <module> | 1 | 1753.5 |
| python_function | multiprocessing/spawn.py(122): spawn_main | 1 | 1753.5 |
| python_function | multiprocessing/spawn.py(135): _main | 1 | 1753.5 |
| python_function | multiprocessing/process.py(320): _bootstrap | 1 | 1753.5 |

## Totals

- mean_period_us: 43750.7
- median_period_us: 43779.5
- min_period_us: 41167.5
- max_period_us: 44689.7
- mean_span_us: 12407.9
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 31343.4
- max_gap_us: 31455.4
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7092935037843.6 | 9761.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31406.5 |
| 2 | 7092935079011.1 | 12487.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31301.9 |
| 3 | 7092935122800.6 | 12468.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31308.0 |
| 4 | 7092935166576.8 | 12425.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31306.5 |
| 5 | 7092935210308.8 | 12419.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31307.0 |
| 6 | 7092935254034.7 | 12426.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31329.0 |
| 7 | 7092935297790.3 | 12432.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31313.7 |
| 8 | 7092935341536.2 | 12411.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31275.7 |
| 9 | 7092935385222.9 | 12470.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31363.2 |
| 10 | 7092935429056.2 | 12427.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31346.3 |
| 11 | 7092935472829.6 | 12445.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31302.4 |
| 12 | 7092935516577.1 | 12392.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31263.3 |
| 13 | 7092935560233.0 | 12632.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31283.6 |
| 14 | 7092935604149.1 | 12335.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31306.1 |
| 15 | 7092935647790.9 | 12300.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31278.6 |
| 16 | 7092935691369.6 | 12444.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31332.0 |
| 17 | 7092935735145.6 | 13267.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31422.1 |
| 18 | 7092935779835.3 | 12628.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31326.8 |
| 19 | 7092935823790.9 | 12523.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31316.5 |
| 20 | 7092935867631.0 | 12501.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31399.9 |
| 21 | 7092935911531.9 | 12442.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31337.2 |
| 22 | 7092935955311.4 | 12447.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31366.4 |
| 23 | 7092935999125.3 | 12457.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31329.2 |
| 24 | 7092936042911.6 | 12464.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31344.3 |
| 25 | 7092936086720.7 | 12471.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31343.8 |
| 26 | 7092936130536.3 | 12413.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31387.1 |
| 27 | 7092936174336.6 | 12363.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31358.1 |
| 28 | 7092936218058.4 | 12442.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31365.7 |
| 29 | 7092936261867.0 | 12422.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31338.3 |
| 30 | 7092936305628.0 | 12394.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31329.1 |
| 31 | 7092936349351.9 | 12414.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31330.7 |
| 32 | 7092936393096.6 | 12441.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31356.6 |
| 33 | 7092936436894.3 | 12403.4 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31348.6 |
| 34 | 7092936480646.3 | 12417.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31338.9 |
| 35 | 7092936524402.4 | 12444.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31455.4 |
| 36 | 7092936568302.3 | 12730.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31385.8 |
| 37 | 7092936612418.4 | 12560.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31388.4 |
| 38 | 7092936656367.1 | 12502.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31415.5 |
| 39 | 7092936700284.8 | 12448.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31385.7 |
| 40 | 7092936744119.2 | 12432.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | threading.py(1045): _bootstrap | 5 | 8767.7 |
| python_function | threading.py(1083): _bootstrap_inner | 5 | 8767.7 |
| python_function | threading.py(1025): run | 3 | 5260.6 |
| python_function | torch/utils/_contextlib.py(154): inference_mode | 241 | 4590.3 |
| python_function | tqdm/_monitor.py(69): run | 2 | 3507.1 |
| python_function | threading.py(671): wait | 2 | 3150.6 |
| python_function | threading.py(376): wait | 2 | 3150.6 |
| python_function | threading.py(337): wait | 81 | 2063.9 |
| Trace | PyTorch Profiler (0) | 1 | 1753.7 |
| python_function | vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor | 1 | 1753.6 |
| python_function | multiprocessing/connection.py(261): recv | 1 | 1753.5 |
| python_function | multiprocessing/connection.py(452): _recv_bytes | 1 | 1753.5 |
| python_function | multiprocessing/connection.py(417): _recv | 1 | 1753.5 |
| python_function | vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop | 1 | 1753.5 |
| python_function | vllm/usage/usage_lib.py(173): _report_usage_worker | 1 | 1753.5 |
| python_function | vllm/usage/usage_lib.py(255): _report_continuous_usage | 1 | 1753.5 |
| python_function | <string>(1): <module> | 1 | 1753.5 |
| python_function | multiprocessing/spawn.py(122): spawn_main | 1 | 1753.5 |
| python_function | multiprocessing/spawn.py(135): _main | 1 | 1753.5 |
| python_function | multiprocessing/process.py(320): _bootstrap | 1 | 1753.5 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
