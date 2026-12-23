# Trace dec1s_rank1.1797980649160913594.pt.trace.json.gz

Events: 1176919 total, 1176907 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 2033.1 |
| cpu_op | 11640 | 3164.7 |
| python_function | 1165146 | 81195.6 |
| user_annotation | 120 | 1192.0 |

python_function events: 1165146.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | `threading.py(1045): _bootstrap` | 4 | 8131.7 |
| python_function | `threading.py(1083): _bootstrap_inner` | 4 | 8131.7 |
| python_function | `tqdm/_monitor.py(69): run` | 2 | 4065.9 |
| python_function | `threading.py(1025): run` | 2 | 4065.9 |
| python_function | `threading.py(671): wait` | 2 | 4065.9 |
| python_function | `threading.py(376): wait` | 2 | 4065.8 |
| python_function | `torch/utils/_contextlib.py(154): inference_mode` | 201 | 2576.6 |
| Trace | `PyTorch Profiler (0)` | 1 | 2033.1 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor` | 1 | 2032.9 |
| python_function | `multiprocessing/connection.py(261): recv` | 1 | 2032.9 |
| python_function | `multiprocessing/connection.py(452): _recv_bytes` | 1 | 2032.9 |
| python_function | `multiprocessing/connection.py(417): _recv` | 1 | 2032.9 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop` | 1 | 2032.9 |
| python_function | `<string>(1): <module>` | 1 | 2032.9 |
| python_function | `multiprocessing/spawn.py(122): spawn_main` | 1 | 2032.9 |
| python_function | `multiprocessing/spawn.py(135): _main` | 1 | 2032.9 |
| python_function | `multiprocessing/process.py(320): _bootstrap` | 1 | 2032.9 |
| python_function | `multiprocessing/process.py(108): run` | 1 | 2032.9 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1129): worker_main` | 1 | 2032.9 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1251): worker_busy_loop` | 1 | 2032.9 |

## Totals

- mean_period_us: 32073.8
- median_period_us: 32415.7
- min_period_us: 10428.1
- max_period_us: 41267.3
- mean_span_us: 29646.7
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 2435.6
- max_gap_us: 3361.9
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123615536461.7 | 7066.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 3361.9 |
| 2 | 7123615546889.8 | 38401.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2865.6 |
| 3 | 7123615588157.1 | 29873.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2549.5 |
| 4 | 7123615620580.1 | 29958.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2430.6 |
| 5 | 7123615652968.8 | 29984.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2391.1 |
| 6 | 7123615685344.5 | 30049.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2400.3 |
| 7 | 7123615717794.6 | 30021.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2451.6 |
| 8 | 7123615750267.6 | 29862.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2381.3 |
| 9 | 7123615782511.4 | 30077.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2378.5 |
| 10 | 7123615814967.9 | 30046.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2382.2 |
| 11 | 7123615847396.8 | 30010.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2378.4 |
| 12 | 7123615879785.2 | 30032.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2383.3 |
| 13 | 7123615912200.9 | 30014.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2382.3 |
| 14 | 7123615944597.6 | 30050.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2411.3 |
| 15 | 7123615977059.2 | 30040.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2373.9 |
| 16 | 7123616009473.1 | 30043.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2376.4 |
| 17 | 7123616041892.7 | 30017.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2382.6 |
| 18 | 7123616074293.0 | 30012.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2371.7 |
| 19 | 7123616106676.9 | 30006.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2383.6 |
| 20 | 7123616139067.2 | 30049.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2382.5 |
| 21 | 7123616171499.6 | 29947.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2412.5 |
| 22 | 7123616203859.8 | 30007.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2382.2 |
| 23 | 7123616236248.9 | 30072.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2374.0 |
| 24 | 7123616268695.3 | 29999.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2382.5 |
| 25 | 7123616301077.6 | 30068.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2367.5 |
| 26 | 7123616333513.7 | 29970.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2367.4 |
| 27 | 7123616365851.9 | 30044.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2385.6 |
| 28 | 7123616398281.7 | 30055.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2419.3 |
| 29 | 7123616430756.0 | 29954.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2374.3 |
| 30 | 7123616463084.3 | 30176.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2399.3 |
| 31 | 7123616495660.0 | 29962.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2411.1 |
| 32 | 7123616528033.1 | 30052.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2370.9 |
| 33 | 7123616560456.4 | 30048.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2401.2 |
| 34 | 7123616592906.1 | 30029.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2417.8 |
| 35 | 7123616625353.0 | 29938.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2469.9 |
| 36 | 7123616657761.4 | 29944.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2410.2 |
| 37 | 7123616690116.2 | 30029.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2386.8 |
| 38 | 7123616722532.0 | 30011.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2369.0 |
| 39 | 7123616754912.4 | 29958.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2467.7 |
| 40 | 7123616787339.0 | 29976.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | `threading.py(1045): _bootstrap` | 4 | 8131.7 |
| python_function | `threading.py(1083): _bootstrap_inner` | 4 | 8131.7 |
| python_function | `tqdm/_monitor.py(69): run` | 2 | 4065.9 |
| python_function | `threading.py(1025): run` | 2 | 4065.9 |
| python_function | `threading.py(671): wait` | 2 | 4065.9 |
| python_function | `threading.py(376): wait` | 2 | 4065.8 |
| python_function | `torch/utils/_contextlib.py(154): inference_mode` | 201 | 2576.6 |
| Trace | `PyTorch Profiler (0)` | 1 | 2033.1 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor` | 1 | 2032.9 |
| python_function | `multiprocessing/connection.py(261): recv` | 1 | 2032.9 |
| python_function | `multiprocessing/connection.py(452): _recv_bytes` | 1 | 2032.9 |
| python_function | `multiprocessing/connection.py(417): _recv` | 1 | 2032.9 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1233): async_output_busy_loop` | 1 | 2032.9 |
| python_function | `<string>(1): <module>` | 1 | 2032.9 |
| python_function | `multiprocessing/spawn.py(122): spawn_main` | 1 | 2032.9 |
| python_function | `multiprocessing/spawn.py(135): _main` | 1 | 2032.9 |
| python_function | `multiprocessing/process.py(320): _bootstrap` | 1 | 2032.9 |
| python_function | `multiprocessing/process.py(108): run` | 1 | 2032.9 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1129): worker_main` | 1 | 2032.9 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1251): worker_busy_loop` | 1 | 2032.9 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
