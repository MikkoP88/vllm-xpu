# Trace dec1s_rank0.1797980231795308332.pt.trace.json.gz

Events: 123970 total, 123958 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 1773.7 |
| cpu_op | 21160 | 2045.6 |
| python_function | 102677 | 84302.5 |
| user_annotation | 120 | 518.8 |

python_function events: 102677.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | `threading.py(1045): _bootstrap` | 5 | 8867.6 |
| python_function | `threading.py(1083): _bootstrap_inner` | 5 | 8867.6 |
| python_function | `threading.py(1025): run` | 3 | 5320.6 |
| python_function | `torch/utils/_contextlib.py(154): inference_mode` | 241 | 4613.3 |
| python_function | `tqdm/_monitor.py(69): run` | 2 | 3547.1 |
| python_function | `threading.py(671): wait` | 2 | 3547.1 |
| python_function | `threading.py(376): wait` | 2 | 3547.0 |
| Trace | `PyTorch Profiler (0)` | 1 | 1773.7 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor` | 1 | 1773.5 |
| python_function | `multiprocessing/connection.py(261): recv` | 1 | 1773.5 |
| python_function | `multiprocessing/connection.py(452): _recv_bytes` | 1 | 1773.5 |
| python_function | `multiprocessing/connection.py(417): _recv` | 1 | 1773.5 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop` | 1 | 1773.5 |
| python_function | `vllm/usage/usage_lib.py(173): _report_usage_worker` | 1 | 1773.5 |
| python_function | `vllm/usage/usage_lib.py(255): _report_continuous_usage` | 1 | 1773.5 |
| python_function | `<string>(1): <module>` | 1 | 1773.5 |
| python_function | `multiprocessing/spawn.py(122): spawn_main` | 1 | 1773.5 |
| python_function | `multiprocessing/spawn.py(135): _main` | 1 | 1773.5 |
| python_function | `multiprocessing/process.py(320): _bootstrap` | 1 | 1773.5 |
| python_function | `multiprocessing/process.py(108): run` | 1 | 1773.5 |

## Totals

- mean_period_us: 44266.2
- median_period_us: 44551.5
- min_period_us: 42220.3
- max_period_us: 45305.5
- mean_span_us: 12799.3
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 31455.7
- max_gap_us: 31766.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123203525307.9 | 10735.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31484.6 |
| 2 | 7123203567528.2 | 13155.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31443.7 |
| 3 | 7123203612127.1 | 13145.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31419.5 |
| 4 | 7123203656692.5 | 13111.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31433.7 |
| 5 | 7123203701237.8 | 13180.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31450.8 |
| 6 | 7123203745868.8 | 13145.4 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31449.4 |
| 7 | 7123203790463.6 | 13122.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31455.7 |
| 8 | 7123203835041.9 | 13133.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31451.5 |
| 9 | 7123203879627.2 | 13122.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31430.5 |
| 10 | 7123203924180.5 | 13207.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31457.5 |
| 11 | 7123203968845.1 | 13134.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31428.2 |
| 12 | 7123204013407.3 | 13143.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31459.9 |
| 13 | 7123204058011.1 | 13104.5 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31429.2 |
| 14 | 7123204102544.8 | 13123.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31424.3 |
| 15 | 7123204147092.4 | 13133.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31463.1 |
| 16 | 7123204191689.4 | 13144.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31424.7 |
| 17 | 7123204236258.6 | 13130.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31426.7 |
| 18 | 7123204280815.5 | 13133.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31390.2 |
| 19 | 7123204325339.3 | 13168.4 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31449.8 |
| 20 | 7123204369957.5 | 13119.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31431.9 |
| 21 | 7123204414509.0 | 13136.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31486.5 |
| 22 | 7123204459132.2 | 13116.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31468.9 |
| 23 | 7123204503717.2 | 13113.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31480.1 |
| 24 | 7123204548310.7 | 13883.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31422.2 |
| 25 | 7123204593616.2 | 12339.4 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31463.9 |
| 26 | 7123204637419.5 | 12320.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31474.2 |
| 27 | 7123204681213.8 | 12347.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31393.2 |
| 28 | 7123204724954.1 | 12319.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31403.3 |
| 29 | 7123204768676.4 | 12345.4 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31359.1 |
| 30 | 7123204812380.8 | 12308.6 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31477.7 |
| 31 | 7123204856167.1 | 12301.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31419.8 |
| 32 | 7123204899887.9 | 12327.3 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31362.1 |
| 33 | 7123204943577.3 | 12301.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31464.4 |
| 34 | 7123204987343.5 | 13042.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31591.9 |
| 35 | 7123205031978.3 | 12453.1 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31766.9 |
| 36 | 7123205076198.3 | 12433.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31571.0 |
| 37 | 7123205120202.5 | 12385.9 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31456.8 |
| 38 | 7123205164045.2 | 12360.7 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31470.5 |
| 39 | 7123205207876.4 | 12377.2 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | 31436.1 |
| 40 | 7123205251689.6 | 12363.0 | 0 | 0 | 1 | 4 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | `threading.py(1045): _bootstrap` | 5 | 8867.6 |
| python_function | `threading.py(1083): _bootstrap_inner` | 5 | 8867.6 |
| python_function | `threading.py(1025): run` | 3 | 5320.6 |
| python_function | `torch/utils/_contextlib.py(154): inference_mode` | 241 | 4613.3 |
| python_function | `tqdm/_monitor.py(69): run` | 2 | 3547.1 |
| python_function | `threading.py(671): wait` | 2 | 3547.1 |
| python_function | `threading.py(376): wait` | 2 | 3547.0 |
| Trace | `PyTorch Profiler (0)` | 1 | 1773.7 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor` | 1 | 1773.5 |
| python_function | `multiprocessing/connection.py(261): recv` | 1 | 1773.5 |
| python_function | `multiprocessing/connection.py(452): _recv_bytes` | 1 | 1773.5 |
| python_function | `multiprocessing/connection.py(417): _recv` | 1 | 1773.5 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop` | 1 | 1773.5 |
| python_function | `vllm/usage/usage_lib.py(173): _report_usage_worker` | 1 | 1773.5 |
| python_function | `vllm/usage/usage_lib.py(255): _report_continuous_usage` | 1 | 1773.5 |
| python_function | `<string>(1): <module>` | 1 | 1773.5 |
| python_function | `multiprocessing/spawn.py(122): spawn_main` | 1 | 1773.5 |
| python_function | `multiprocessing/spawn.py(135): _main` | 1 | 1773.5 |
| python_function | `multiprocessing/process.py(320): _bootstrap` | 1 | 1773.5 |
| python_function | `multiprocessing/process.py(108): run` | 1 | 1773.5 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
