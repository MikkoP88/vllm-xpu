# Trace dec1s_rank0.1797980648140718108.pt.trace.json.gz

Events: 1044981 total, 1044969 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 2033.3 |
| cpu_op | 11640 | 3111.6 |
| python_function | 1033208 | 97064.3 |
| user_annotation | 120 | 1184.8 |

python_function events: 1033208.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | `threading.py(1045): _bootstrap` | 5 | 10165.7 |
| python_function | `threading.py(1083): _bootstrap_inner` | 5 | 10165.7 |
| python_function | `threading.py(1025): run` | 3 | 6099.4 |
| python_function | `tqdm/_monitor.py(69): run` | 2 | 4066.3 |
| python_function | `threading.py(671): wait` | 2 | 4066.3 |
| python_function | `threading.py(376): wait` | 2 | 4066.3 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1177): enqueue_output` | 81 | 3228.3 |
| python_function | `vllm/v1/worker/gpu/async_utils.py(201): get_output` | 40 | 3217.3 |
| python_function | `<built-in method synchronize of torch.Event object at 0x7b37c113cbf0>` | 40 | 3217.0 |
| python_function | `torch/utils/_contextlib.py(154): inference_mode` | 201 | 2573.1 |
| Trace | `PyTorch Profiler (0)` | 1 | 2033.3 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor` | 1 | 2033.1 |
| python_function | `multiprocessing/connection.py(261): recv` | 1 | 2033.1 |
| python_function | `multiprocessing/connection.py(452): _recv_bytes` | 1 | 2033.1 |
| python_function | `multiprocessing/connection.py(417): _recv` | 1 | 2033.1 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1234): async_output_busy_loop` | 1 | 2033.1 |
| python_function | `vllm/usage/usage_lib.py(173): _report_usage_worker` | 1 | 2033.1 |
| python_function | `vllm/usage/usage_lib.py(255): _report_continuous_usage` | 1 | 2033.1 |
| python_function | `<string>(1): <module>` | 1 | 2033.1 |
| python_function | `multiprocessing/spawn.py(122): spawn_main` | 1 | 2033.1 |

## Totals

- mean_period_us: 32063.7
- median_period_us: 32416.1
- min_period_us: 18297.7
- max_period_us: 32803.8
- mean_span_us: 29467.9
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 2604.6
- max_gap_us: 5245.7
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7123615537114.9 | 13051.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 5245.7 |
| 2 | 7123615555412.6 | 29900.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2903.3 |
| 3 | 7123615588216.4 | 29945.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2680.6 |
| 4 | 7123615620842.4 | 29769.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2554.7 |
| 5 | 7123615653166.4 | 29896.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2532.7 |
| 6 | 7123615685595.9 | 29863.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2532.4 |
| 7 | 7123615717992.0 | 29863.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2554.4 |
| 8 | 7123615750409.6 | 29888.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2538.9 |
| 9 | 7123615782837.3 | 29882.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2510.5 |
| 10 | 7123615815230.0 | 29906.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2497.6 |
| 11 | 7123615847634.4 | 29907.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2514.0 |
| 12 | 7123615880056.2 | 29846.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2509.8 |
| 13 | 7123615912412.7 | 29971.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2500.6 |
| 14 | 7123615944885.2 | 29903.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2564.9 |
| 15 | 7123615977353.4 | 29900.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2509.2 |
| 16 | 7123616009762.8 | 29873.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2513.9 |
| 17 | 7123616042150.2 | 29860.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2516.5 |
| 18 | 7123616074527.1 | 29902.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2523.0 |
| 19 | 7123616106952.6 | 29847.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2464.4 |
| 20 | 7123616139264.3 | 29955.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2502.7 |
| 21 | 7123616171722.6 | 29896.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2552.9 |
| 22 | 7123616204171.9 | 29831.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2511.2 |
| 23 | 7123616236514.8 | 29908.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2492.6 |
| 24 | 7123616268915.4 | 29884.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2517.0 |
| 25 | 7123616301317.1 | 29897.4 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2518.7 |
| 26 | 7123616333733.2 | 29896.2 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2520.9 |
| 27 | 7123616366150.2 | 29886.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2518.7 |
| 28 | 7123616398555.4 | 29904.5 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2541.8 |
| 29 | 7123616431001.7 | 29841.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2511.9 |
| 30 | 7123616463355.3 | 29938.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2508.0 |
| 31 | 7123616495801.5 | 29919.9 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2523.7 |
| 32 | 7123616528245.2 | 29929.8 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2509.1 |
| 33 | 7123616560684.0 | 29918.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2507.2 |
| 34 | 7123616593109.4 | 29880.6 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2497.5 |
| 35 | 7123616625487.5 | 29867.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2539.1 |
| 36 | 7123616657893.9 | 29915.7 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2507.2 |
| 37 | 7123616690316.8 | 29877.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2526.3 |
| 38 | 7123616722720.1 | 29854.3 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2535.4 |
| 39 | 7123616755109.8 | 29919.1 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | 2569.1 |
| 40 | 7123616787597.9 | 29811.0 | 0 | 0 | 1 | 1 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| python_function | `threading.py(1045): _bootstrap` | 5 | 10165.7 |
| python_function | `threading.py(1083): _bootstrap_inner` | 5 | 10165.7 |
| python_function | `threading.py(1025): run` | 3 | 6099.4 |
| python_function | `tqdm/_monitor.py(69): run` | 2 | 4066.3 |
| python_function | `threading.py(671): wait` | 2 | 4066.3 |
| python_function | `threading.py(376): wait` | 2 | 4066.3 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1177): enqueue_output` | 81 | 3228.3 |
| python_function | `vllm/v1/worker/gpu/async_utils.py(201): get_output` | 40 | 3217.3 |
| python_function | `<built-in method synchronize of torch.Event object at 0x7b37c113cbf0>` | 40 | 3217.0 |
| python_function | `torch/utils/_contextlib.py(154): inference_mode` | 201 | 2573.1 |
| Trace | `PyTorch Profiler (0)` | 1 | 2033.3 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1021): death_pipe_monitor` | 1 | 2033.1 |
| python_function | `multiprocessing/connection.py(261): recv` | 1 | 2033.1 |
| python_function | `multiprocessing/connection.py(452): _recv_bytes` | 1 | 2033.1 |
| python_function | `multiprocessing/connection.py(417): _recv` | 1 | 2033.1 |
| python_function | `vllm/v1/executor/multiproc_executor.py(1234): async_output_busy_loop` | 1 | 2033.1 |
| python_function | `vllm/usage/usage_lib.py(173): _report_usage_worker` | 1 | 2033.1 |
| python_function | `vllm/usage/usage_lib.py(255): _report_continuous_usage` | 1 | 2033.1 |
| python_function | `<string>(1): <module>` | 1 | 2033.1 |
| python_function | `multiprocessing/spawn.py(122): spawn_main` | 1 | 2033.1 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
