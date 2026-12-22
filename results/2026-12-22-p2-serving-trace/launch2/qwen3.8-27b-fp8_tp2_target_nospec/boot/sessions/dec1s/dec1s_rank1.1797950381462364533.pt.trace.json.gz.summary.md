# Trace dec1s_rank1.1797950381462364533.pt.trace.json.gz

Events: 1210207 total, 1210195 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 2054.8 |
| cpu_op | 11640 | 3151.1 |
| python_function | 1198434 | 81939.1 |
| user_annotation | 120 | 1185.6 |

python_function events: 1198434.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | threading.py(1045): _bootstrap | 4 | 8218.6 |
| python_function | threading.py(1083): _bootstrap_inner | 4 | 8218.6 |
| python_function | threading.py(1025): run | 2 | 4109.3 |
| python_function | tqdm/_monitor.py(69): run | 2 | 4109.3 |
| python_function | threading.py(671): wait | 2 | 4109.3 |
| python_function | threading.py(376): wait | 2 | 4109.3 |
| python_function | torch/utils/_contextlib.py(154): inference_mode | 201 | 2561.3 |
| Trace | PyTorch Profiler (0) | 1 | 2054.8 |
| python_function | vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor | 1 | 2054.7 |
| python_function | multiprocessing/connection.py(261): recv | 1 | 2054.6 |
| python_function | multiprocessing/connection.py(452): _recv_bytes | 1 | 2054.6 |
| python_function | multiprocessing/connection.py(417): _recv | 1 | 2054.6 |
| python_function | vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop | 1 | 2054.6 |
| python_function | <string>(1): <module> | 1 | 2054.6 |
| python_function | multiprocessing/spawn.py(122): spawn_main | 1 | 2054.6 |
| python_function | multiprocessing/spawn.py(135): _main | 1 | 2054.6 |
| python_function | multiprocessing/process.py(320): _bootstrap | 1 | 2054.6 |
| python_function | multiprocessing/process.py(108): run | 1 | 2054.6 |
| python_function | vllm/v1/executor/multiproc_executor.py(1129): worker_main | 1 | 2054.6 |
| python_function | vllm/v1/executor/multiproc_executor.py(1251): worker_busy_loop | 1 | 2054.6 |

## Totals

- mean_period_us: 31885.0
- median_period_us: 32393.2
- min_period_us: 10125.0
- max_period_us: 33925.2
- mean_span_us: 29491.9
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 2403.4
- max_gap_us: 3280.7
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7093347661117.5 | 6844.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 3280.7 |
| 2 | 7093347671242.5 | 31347.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2577.8 |
| 3 | 7093347705167.7 | 30479.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2416.9 |
| 4 | 7093347738063.9 | 30221.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2366.6 |
| 5 | 7093347770651.8 | 30044.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2391.4 |
| 6 | 7093347803088.0 | 30176.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2367.4 |
| 7 | 7093347835631.5 | 29952.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2453.7 |
| 8 | 7093347868038.0 | 29953.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2375.7 |
| 9 | 7093347900367.3 | 30037.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2397.4 |
| 10 | 7093347932802.2 | 29931.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2376.4 |
| 11 | 7093347965110.4 | 30113.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2369.9 |
| 12 | 7093347997593.3 | 29921.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2374.0 |
| 13 | 7093348029888.9 | 30135.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2355.9 |
| 14 | 7093348062380.5 | 29918.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2384.3 |
| 15 | 7093348094683.7 | 29975.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2354.5 |
| 16 | 7093348127013.8 | 30074.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2357.7 |
| 17 | 7093348159446.3 | 30006.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2350.5 |
| 18 | 7093348191803.4 | 30057.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2366.0 |
| 19 | 7093348224226.9 | 30107.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2357.8 |
| 20 | 7093348256692.3 | 29981.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2373.1 |
| 21 | 7093348289046.7 | 30007.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2379.9 |
| 22 | 7093348321433.8 | 29976.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2345.3 |
| 23 | 7093348353755.9 | 30063.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2364.4 |
| 24 | 7093348386183.5 | 30046.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2346.4 |
| 25 | 7093348418576.4 | 30046.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2374.5 |
| 26 | 7093348450997.0 | 29992.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2355.9 |
| 27 | 7093348483345.4 | 30011.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2352.5 |
| 28 | 7093348515709.3 | 29977.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2391.8 |
| 29 | 7093348548078.2 | 30089.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2395.3 |
| 30 | 7093348580563.2 | 30112.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2392.6 |
| 31 | 7093348613068.3 | 30010.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2351.6 |
| 32 | 7093348645430.6 | 30048.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2404.5 |
| 33 | 7093348677883.9 | 29962.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2362.1 |
| 34 | 7093348710208.0 | 30003.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2356.9 |
| 35 | 7093348742568.3 | 30070.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2397.1 |
| 36 | 7093348775035.6 | 29944.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2355.7 |
| 37 | 7093348807336.3 | 30044.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2348.9 |
| 38 | 7093348839729.5 | 30003.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2365.1 |
| 39 | 7093348872097.8 | 30091.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2443.1 |
| 40 | 7093348904632.6 | 29891.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | threading.py(1045): _bootstrap | 4 | 8218.6 |
| python_function | threading.py(1083): _bootstrap_inner | 4 | 8218.6 |
| python_function | threading.py(1025): run | 2 | 4109.3 |
| python_function | tqdm/_monitor.py(69): run | 2 | 4109.3 |
| python_function | threading.py(671): wait | 2 | 4109.3 |
| python_function | threading.py(376): wait | 2 | 4109.3 |
| python_function | torch/utils/_contextlib.py(154): inference_mode | 201 | 2561.3 |
| Trace | PyTorch Profiler (0) | 1 | 2054.8 |
| python_function | vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor | 1 | 2054.7 |
| python_function | multiprocessing/connection.py(261): recv | 1 | 2054.6 |
| python_function | multiprocessing/connection.py(452): _recv_bytes | 1 | 2054.6 |
| python_function | multiprocessing/connection.py(417): _recv | 1 | 2054.6 |
| python_function | vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop | 1 | 2054.6 |
| python_function | <string>(1): <module> | 1 | 2054.6 |
| python_function | multiprocessing/spawn.py(122): spawn_main | 1 | 2054.6 |
| python_function | multiprocessing/spawn.py(135): _main | 1 | 2054.6 |
| python_function | multiprocessing/process.py(320): _bootstrap | 1 | 2054.6 |
| python_function | multiprocessing/process.py(108): run | 1 | 2054.6 |
| python_function | vllm/v1/executor/multiproc_executor.py(1129): worker_main | 1 | 2054.6 |
| python_function | vllm/v1/executor/multiproc_executor.py(1251): worker_busy_loop | 1 | 2054.6 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
