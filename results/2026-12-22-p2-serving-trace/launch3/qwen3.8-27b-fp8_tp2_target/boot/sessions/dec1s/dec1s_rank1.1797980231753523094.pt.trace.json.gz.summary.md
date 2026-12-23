# Trace dec1s_rank1.1797980231753523094.pt.trace.json.gz

Events: 116155 total, 116143 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1773.8 |
| cpu_op | 21160 | 2119.2 |
| python_function | 94862 | 74690.4 |
| user_annotation | 120 | 502.7 |

python_function events: 94862.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | `threading.py(1045): _bootstrap` | 4 | 7094.7 |
| python_function | `threading.py(1083): _bootstrap_inner` | 4 | 7094.7 |
| python_function | `torch/utils/_contextlib.py(154): inference_mode` | 241 | 4665.6 |
| python_function | `tqdm/_monitor.py(69): run` | 2 | 3547.3 |
| python_function | `threading.py(1025): run` | 2 | 3547.3 |
| python_function | `threading.py(671): wait` | 2 | 3547.3 |
| python_function | `threading.py(376): wait` | 2 | 3547.3 |
| Trace | `PyTorch Profiler (0)` | 1 | 1773.8 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor` | 1 | 1773.7 |
| python_function | `multiprocessing/connection.py(261): recv` | 1 | 1773.7 |
| python_function | `multiprocessing/connection.py(452): _recv_bytes` | 1 | 1773.7 |
| python_function | `multiprocessing/connection.py(417): _recv` | 1 | 1773.7 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop` | 1 | 1773.7 |
| python_function | `<string>(1): <module>` | 1 | 1773.6 |
| python_function | `multiprocessing/spawn.py(122): spawn_main` | 1 | 1773.6 |
| python_function | `multiprocessing/spawn.py(135): _main` | 1 | 1773.6 |
| python_function | `multiprocessing/process.py(320): _bootstrap` | 1 | 1773.6 |
| python_function | `multiprocessing/process.py(108): run` | 1 | 1773.6 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1129): worker_main` | 1 | 1773.6 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1251): worker_busy_loop` | 1 | 1773.6 |

## Totals

- mean_period_us: 44266.3
- median_period_us: 44539.1
- min_period_us: 42264.3
- max_period_us: 45460.0
- mean_span_us: 12415.1
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 31852.1
- max_gap_us: 32645.8
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123203525286.5 | 9775.4 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32488.9 |
| 2 | 7123203567550.7 | 12808.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31652.0 |
| 3 | 7123203612011.2 | 12573.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31967.3 |
| 4 | 7123203656551.8 | 12454.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32076.7 |
| 5 | 7123203701082.7 | 12445.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32186.7 |
| 6 | 7123203745714.4 | 12504.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32100.6 |
| 7 | 7123203790319.3 | 12415.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32138.9 |
| 8 | 7123203834874.0 | 12425.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32170.0 |
| 9 | 7123203879469.6 | 12457.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32106.9 |
| 10 | 7123203924034.3 | 12462.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32206.0 |
| 11 | 7123203968702.2 | 12454.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32108.7 |
| 12 | 7123204013265.7 | 12439.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32116.8 |
| 13 | 7123204057821.7 | 12456.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32124.6 |
| 14 | 7123204102402.3 | 12398.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32134.1 |
| 15 | 7123204146934.7 | 12519.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32085.1 |
| 16 | 7123204191538.9 | 12447.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32133.0 |
| 17 | 7123204236119.5 | 12428.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32129.8 |
| 18 | 7123204280678.0 | 12450.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32058.1 |
| 19 | 7123204325186.8 | 12440.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32174.5 |
| 20 | 7123204369802.0 | 12476.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32075.8 |
| 21 | 7123204414354.5 | 12442.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32200.9 |
| 22 | 7123204458997.7 | 12444.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32126.1 |
| 23 | 7123204503568.3 | 12435.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32161.8 |
| 24 | 7123204548165.4 | 12814.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 32645.8 |
| 25 | 7123204593625.4 | 12437.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31350.0 |
| 26 | 7123204637413.1 | 12412.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31376.4 |
| 27 | 7123204681201.9 | 12397.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31497.7 |
| 28 | 7123204725097.5 | 12225.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31343.6 |
| 29 | 7123204768666.0 | 12359.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31340.8 |
| 30 | 7123204812366.3 | 12434.8 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31362.0 |
| 31 | 7123204856163.1 | 12363.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31360.8 |
| 32 | 7123204899886.9 | 12349.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31337.2 |
| 33 | 7123204943574.0 | 12388.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31548.8 |
| 34 | 7123204987511.1 | 13095.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31443.5 |
| 35 | 7123205032050.2 | 12792.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31394.3 |
| 36 | 7123205076237.2 | 12582.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31383.3 |
| 37 | 7123205120203.2 | 12448.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31384.2 |
| 38 | 7123205164036.2 | 12456.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31361.9 |
| 39 | 7123205207854.1 | 12440.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31379.6 |
| 40 | 7123205251673.8 | 12451.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | `threading.py(1045): _bootstrap` | 4 | 7094.7 |
| python_function | `threading.py(1083): _bootstrap_inner` | 4 | 7094.7 |
| python_function | `torch/utils/_contextlib.py(154): inference_mode` | 241 | 4665.6 |
| python_function | `tqdm/_monitor.py(69): run` | 2 | 3547.3 |
| python_function | `threading.py(1025): run` | 2 | 3547.3 |
| python_function | `threading.py(671): wait` | 2 | 3547.3 |
| python_function | `threading.py(376): wait` | 2 | 3547.3 |
| Trace | `PyTorch Profiler (0)` | 1 | 1773.8 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor` | 1 | 1773.7 |
| python_function | `multiprocessing/connection.py(261): recv` | 1 | 1773.7 |
| python_function | `multiprocessing/connection.py(452): _recv_bytes` | 1 | 1773.7 |
| python_function | `multiprocessing/connection.py(417): _recv` | 1 | 1773.7 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop` | 1 | 1773.7 |
| python_function | `<string>(1): <module>` | 1 | 1773.6 |
| python_function | `multiprocessing/spawn.py(122): spawn_main` | 1 | 1773.6 |
| python_function | `multiprocessing/spawn.py(135): _main` | 1 | 1773.6 |
| python_function | `multiprocessing/process.py(320): _bootstrap` | 1 | 1773.6 |
| python_function | `multiprocessing/process.py(108): run` | 1 | 1773.6 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1129): worker_main` | 1 | 1773.6 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1251): worker_busy_loop` | 1 | 1773.6 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
