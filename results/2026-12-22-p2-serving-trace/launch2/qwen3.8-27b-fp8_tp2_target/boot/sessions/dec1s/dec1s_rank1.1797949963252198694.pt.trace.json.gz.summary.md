# Trace dec1s_rank1.1797949963252198694.pt.trace.json.gz

Events: 116239 total, 116227 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1753.7 |
| cpu_op | 21160 | 2100.1 |
| python_function | 94946 | 73843.4 |
| user_annotation | 120 | 495.5 |

python_function events: 94946.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | threading.py(1045): _bootstrap | 4 | 7014.2 |
| python_function | threading.py(1083): _bootstrap_inner | 4 | 7014.2 |
| python_function | torch/utils/_contextlib.py(154): inference_mode | 241 | 4612.6 |
| python_function | tqdm/_monitor.py(69): run | 2 | 3507.1 |
| python_function | threading.py(1025): run | 2 | 3507.1 |
| python_function | threading.py(671): wait | 2 | 3507.1 |
| python_function | threading.py(376): wait | 2 | 3507.1 |
| Trace | PyTorch Profiler (0) | 1 | 1753.7 |
| python_function | vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor | 1 | 1753.6 |
| python_function | multiprocessing/connection.py(261): recv | 1 | 1753.5 |
| python_function | multiprocessing/connection.py(452): _recv_bytes | 1 | 1753.5 |
| python_function | multiprocessing/connection.py(417): _recv | 1 | 1753.5 |
| python_function | vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop | 1 | 1753.5 |
| python_function | <string>(1): <module> | 1 | 1753.5 |
| python_function | multiprocessing/spawn.py(122): spawn_main | 1 | 1753.5 |
| python_function | multiprocessing/spawn.py(135): _main | 1 | 1753.5 |
| python_function | multiprocessing/process.py(320): _bootstrap | 1 | 1753.5 |
| python_function | multiprocessing/process.py(108): run | 1 | 1753.5 |
| python_function | vllm/v1/executor/multiproc_executor.py(1129): worker_main | 1 | 1753.5 |
| python_function | vllm/v1/executor/multiproc_executor.py(1251): worker_busy_loop | 1 | 1753.5 |

## Totals

- mean_period_us: 43750.6
- median_period_us: 43784.0
- min_period_us: 41160.9
- max_period_us: 44704.2
- mean_span_us: 12238.3
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 31513.6
- max_gap_us: 31782.4
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7092935037842.5 | 9571.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31589.0 |
| 2 | 7092935079003.4 | 12332.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31453.7 |
| 3 | 7092935122789.7 | 12348.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31457.7 |
| 4 | 7092935166595.4 | 12233.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31483.6 |
| 5 | 7092935210312.8 | 12231.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31497.1 |
| 6 | 7092935254041.1 | 12250.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31497.7 |
| 7 | 7092935297789.3 | 12304.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31440.7 |
| 8 | 7092935341534.8 | 12233.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31447.2 |
| 9 | 7092935385215.3 | 12278.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31565.7 |
| 10 | 7092935429059.2 | 12262.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31506.7 |
| 11 | 7092935472828.5 | 12265.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31476.5 |
| 12 | 7092935516570.7 | 12223.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31443.0 |
| 13 | 7092935560237.2 | 12242.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31667.6 |
| 14 | 7092935604147.6 | 12250.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31366.3 |
| 15 | 7092935647764.7 | 12312.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31295.0 |
| 16 | 7092935691372.5 | 12306.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31457.2 |
| 17 | 7092935735135.8 | 13142.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31561.3 |
| 18 | 7092935779840.0 | 12510.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31441.1 |
| 19 | 7092935823792.0 | 12413.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31445.5 |
| 20 | 7092935867651.1 | 12286.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31593.8 |
| 21 | 7092935911531.4 | 12272.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31522.0 |
| 22 | 7092935955325.7 | 12289.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31513.6 |
| 23 | 7092935999128.2 | 12278.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31512.2 |
| 24 | 7092936042918.6 | 12307.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31503.2 |
| 25 | 7092936086729.7 | 12304.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31503.7 |
| 26 | 7092936130538.1 | 12277.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31506.1 |
| 27 | 7092936174322.1 | 12243.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31501.7 |
| 28 | 7092936218067.1 | 12240.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31558.3 |
| 29 | 7092936261865.4 | 12273.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31486.1 |
| 30 | 7092936305624.7 | 12239.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31501.7 |
| 31 | 7092936349365.9 | 12212.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31536.2 |
| 32 | 7092936393114.1 | 12238.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31533.3 |
| 33 | 7092936436886.0 | 12278.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31489.4 |
| 34 | 7092936480654.1 | 12240.4 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31510.0 |
| 35 | 7092936524404.5 | 12251.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31782.4 |
| 36 | 7092936568438.0 | 12354.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31621.8 |
| 37 | 7092936612413.9 | 12338.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31617.8 |
| 38 | 7092936656370.2 | 12297.4 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31618.3 |
| 39 | 7092936700285.8 | 12302.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31526.5 |
| 40 | 7092936744114.5 | 12290.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | threading.py(1045): _bootstrap | 4 | 7014.2 |
| python_function | threading.py(1083): _bootstrap_inner | 4 | 7014.2 |
| python_function | torch/utils/_contextlib.py(154): inference_mode | 241 | 4612.6 |
| python_function | tqdm/_monitor.py(69): run | 2 | 3507.1 |
| python_function | threading.py(1025): run | 2 | 3507.1 |
| python_function | threading.py(671): wait | 2 | 3507.1 |
| python_function | threading.py(376): wait | 2 | 3507.1 |
| Trace | PyTorch Profiler (0) | 1 | 1753.7 |
| python_function | vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor | 1 | 1753.6 |
| python_function | multiprocessing/connection.py(261): recv | 1 | 1753.5 |
| python_function | multiprocessing/connection.py(452): _recv_bytes | 1 | 1753.5 |
| python_function | multiprocessing/connection.py(417): _recv | 1 | 1753.5 |
| python_function | vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop | 1 | 1753.5 |
| python_function | <string>(1): <module> | 1 | 1753.5 |
| python_function | multiprocessing/spawn.py(122): spawn_main | 1 | 1753.5 |
| python_function | multiprocessing/spawn.py(135): _main | 1 | 1753.5 |
| python_function | multiprocessing/process.py(320): _bootstrap | 1 | 1753.5 |
| python_function | multiprocessing/process.py(108): run | 1 | 1753.5 |
| python_function | vllm/v1/executor/multiproc_executor.py(1129): worker_main | 1 | 1753.5 |
| python_function | vllm/v1/executor/multiproc_executor.py(1251): worker_busy_loop | 1 | 1753.5 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
