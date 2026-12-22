# Trace dec1s_rank0.1797950381008384489.pt.trace.json.gz

Events: 1107681 total, 1107669 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 2055.0 |
| cpu_op | 11640 | 3118.6 |
| python_function | 1095908 | 99352.3 |
| user_annotation | 120 | 1180.5 |

python_function events: 1095908.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | threading.py(1045): _bootstrap | 5 | 10274.4 |
| python_function | threading.py(1083): _bootstrap_inner | 5 | 10274.4 |
| python_function | threading.py(1025): run | 3 | 6164.6 |
| python_function | tqdm/_monitor.py(69): run | 2 | 4109.8 |
| python_function | threading.py(671): wait | 2 | 4109.8 |
| python_function | threading.py(376): wait | 2 | 4109.7 |
| python_function | vllm/v1/executor/multiproc_executor.py(1177): enqueue_output | 81 | 3436.5 |
| python_function | vllm/v1/worker/gpu/async_utils.py(201): get_output | 40 | 3425.4 |
| python_function | <built-in method synchronize of torch.Event object at 0x711862acb4b0> | 40 | 3425.1 |
| python_function | torch/utils/_contextlib.py(154): inference_mode | 201 | 2559.3 |
| Trace | PyTorch Profiler (0) | 1 | 2055.0 |
| python_function | vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor | 1 | 2054.9 |
| python_function | multiprocessing/connection.py(261): recv | 1 | 2054.9 |
| python_function | multiprocessing/connection.py(452): _recv_bytes | 1 | 2054.9 |
| python_function | multiprocessing/connection.py(417): _recv | 1 | 2054.9 |
| python_function | vllm/v1/executor/multiproc_executor.py(1234): async_output_busy_loop | 1 | 2054.9 |
| python_function | vllm/usage/usage_lib.py(173): _report_usage_worker | 1 | 2054.9 |
| python_function | vllm/usage/usage_lib.py(255): _report_continuous_usage | 1 | 2054.8 |
| python_function | <string>(1): <module> | 1 | 2054.8 |
| python_function | multiprocessing/spawn.py(122): spawn_main | 1 | 2054.8 |

## Totals

- mean_period_us: 31890.0
- median_period_us: 32396.0
- min_period_us: 10372.4
- max_period_us: 34617.6
- mean_span_us: 29360.2
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 2542.3
- max_gap_us: 3581.8
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093347661088.5 | 6790.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 3581.8 |
| 2 | 7093347671460.9 | 31706.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2911.5 |
| 3 | 7093347706078.5 | 29904.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2652.6 |
| 4 | 7093347738635.2 | 29808.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2523.8 |
| 5 | 7093347770967.3 | 29879.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2496.4 |
| 6 | 7093347803342.8 | 29898.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2503.8 |
| 7 | 7093347835744.8 | 29932.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2509.9 |
| 8 | 7093347868187.1 | 29897.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2500.6 |
| 9 | 7093347900585.0 | 29886.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2493.6 |
| 10 | 7093347932965.5 | 29861.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2503.3 |
| 11 | 7093347965330.2 | 29962.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2487.4 |
| 12 | 7093347997779.9 | 29887.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2487.9 |
| 13 | 7093348030155.2 | 29914.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2500.7 |
| 14 | 7093348062570.0 | 29872.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2529.2 |
| 15 | 7093348094972.0 | 29823.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2492.8 |
| 16 | 7093348127288.5 | 29926.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2480.1 |
| 17 | 7093348159694.7 | 29904.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2488.1 |
| 18 | 7093348192087.3 | 29979.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2490.5 |
| 19 | 7093348224557.0 | 29864.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2507.9 |
| 20 | 7093348256929.5 | 29860.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2493.5 |
| 21 | 7093348289283.7 | 29903.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2514.6 |
| 22 | 7093348321701.8 | 29859.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2498.8 |
| 23 | 7093348354059.9 | 29899.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2478.8 |
| 24 | 7093348386438.5 | 29919.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2505.5 |
| 25 | 7093348418863.4 | 29870.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2487.3 |
| 26 | 7093348451220.7 | 29901.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2494.5 |
| 27 | 7093348483616.7 | 29865.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2482.3 |
| 28 | 7093348515964.9 | 29846.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2518.2 |
| 29 | 7093348548329.5 | 30015.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2540.2 |
| 30 | 7093348580885.6 | 29954.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2507.9 |
| 31 | 7093348613347.6 | 29844.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2466.3 |
| 32 | 7093348645658.2 | 29959.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2498.5 |
| 33 | 7093348678115.9 | 29853.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2481.1 |
| 34 | 7093348710450.0 | 29897.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2491.2 |
| 35 | 7093348742838.6 | 29914.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2522.3 |
| 36 | 7093348775275.6 | 29806.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2490.2 |
| 37 | 7093348807571.8 | 29918.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2493.4 |
| 38 | 7093348839983.3 | 29911.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2502.2 |
| 39 | 7093348872397.3 | 29858.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2541.6 |
| 40 | 7093348904797.6 | 29848.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | threading.py(1045): _bootstrap | 5 | 10274.4 |
| python_function | threading.py(1083): _bootstrap_inner | 5 | 10274.4 |
| python_function | threading.py(1025): run | 3 | 6164.6 |
| python_function | tqdm/_monitor.py(69): run | 2 | 4109.8 |
| python_function | threading.py(671): wait | 2 | 4109.8 |
| python_function | threading.py(376): wait | 2 | 4109.7 |
| python_function | vllm/v1/executor/multiproc_executor.py(1177): enqueue_output | 81 | 3436.5 |
| python_function | vllm/v1/worker/gpu/async_utils.py(201): get_output | 40 | 3425.4 |
| python_function | <built-in method synchronize of torch.Event object at 0x711862acb4b0> | 40 | 3425.1 |
| python_function | torch/utils/_contextlib.py(154): inference_mode | 201 | 2559.3 |
| Trace | PyTorch Profiler (0) | 1 | 2055.0 |
| python_function | vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor | 1 | 2054.9 |
| python_function | multiprocessing/connection.py(261): recv | 1 | 2054.9 |
| python_function | multiprocessing/connection.py(452): _recv_bytes | 1 | 2054.9 |
| python_function | multiprocessing/connection.py(417): _recv | 1 | 2054.9 |
| python_function | vllm/v1/executor/multiproc_executor.py(1234): async_output_busy_loop | 1 | 2054.9 |
| python_function | vllm/usage/usage_lib.py(173): _report_usage_worker | 1 | 2054.9 |
| python_function | vllm/usage/usage_lib.py(255): _report_continuous_usage | 1 | 2054.8 |
| python_function | <string>(1): <module> | 1 | 2054.8 |
| python_function | multiprocessing/spawn.py(122): spawn_main | 1 | 2054.8 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
