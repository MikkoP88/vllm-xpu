# Trace dec8_rank1.1797949949054029209.pt.trace.json.gz

Events: 21411 total, 21401 complete; steps: 40; sample annotations: 0.

## Device events

By process metadata: 0; by category alone: 0; categories: none.

## Census by category

| Category | Count | Duration (ms) |
| --- | --- | --- |
| Trace | 1 | 2330.1 |
| cpu_op | 21280 | 2935.9 |
| user_annotation | 120 | 503.7 |

python_function events: 0.

## Top names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 2330.1 |
| cpu_op | aten::copy_ | 1640 | 2056.1 |
| user_annotation | execute_context_0(0)_generation_8(32) | 40 | 483.1 |
| cpu_op | aten::to | 920 | 347.5 |
| cpu_op | aten::_to_copy | 680 | 346.6 |
| cpu_op | vllm::all_gather | 40 | 23.7 |
| cpu_op | record_param_comms | 80 | 21.3 |
| cpu_op | c10d::_allgather_base_ | 40 | 18.6 |
| user_annotation | xccl:_all_gather_base | 40 | 17.4 |
| cpu_op | aten::index | 240 | 10.1 |
| cpu_op | aten::slice | 3120 | 10.0 |
| cpu_op | vllm::all_reduce | 40 | 7.8 |
| cpu_op | Torch-Compiled Region: 0/1 | 40 | 7.7 |
| cpu_op | aten::sum | 440 | 7.6 |
| cpu_op | c10d::allreduce_ | 40 | 4.7 |
| cpu_op | aten::empty | 1320 | 4.5 |
| cpu_op | aten::sub | 200 | 4.4 |
| cpu_op | ## Call CompiledFxGraph f7mw6hvl4p3sjgg34n5n5fugd2yemlvk5ttyn3ddzmfp6vjrscdt ## | 40 | 4.4 |
| cpu_op | aten::linear | 40 | 4.3 |
| cpu_op | aten::as_strided | 4640 | 4.2 |

## Totals

- mean_period_us: 58206.4
- median_period_us: 58242.4
- min_period_us: 56277.1
- max_period_us: 58504.0
- mean_span_us: 12076.4
- mean_device_busy_us: 0.0
- busy_fraction_of_period: 0.0
- mean_gap_us: 46131.8
- max_gap_us: 46354.0
- device_events_per_step: 0.0

## Steps

| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok | device events | device dur (us) | device busy (us) | gap (us) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 7092920661752.3 | 10220.3 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46056.8 |
| 2 | 7092920718029.4 | 12257.6 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46102.5 |
| 3 | 7092920776389.5 | 12128.7 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 45951.2 |
| 4 | 7092920834469.3 | 12104.6 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 45979.5 |
| 5 | 7092920892553.4 | 12097.6 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 45956.2 |
| 6 | 7092920950607.2 | 12118.4 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 45962.9 |
| 7 | 7092921008688.5 | 12085.6 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 45989.6 |
| 8 | 7092921066763.7 | 12162.5 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46061.0 |
| 9 | 7092921124987.2 | 12095.3 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46073.7 |
| 10 | 7092921183156.1 | 12147.6 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46052.2 |
| 11 | 7092921241355.9 | 12108.9 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46111.7 |
| 12 | 7092921299576.4 | 12108.8 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46121.5 |
| 13 | 7092921357806.8 | 12126.9 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46074.1 |
| 14 | 7092921416007.8 | 12118.7 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46103.6 |
| 15 | 7092921474230.1 | 12085.1 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46116.3 |
| 16 | 7092921532431.5 | 12105.3 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 45974.1 |
| 17 | 7092921590510.9 | 12123.2 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 45990.7 |
| 18 | 7092921648624.8 | 12129.4 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46063.2 |
| 19 | 7092921706817.5 | 12108.5 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46169.9 |
| 20 | 7092921765095.9 | 12136.1 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46065.8 |
| 21 | 7092921823297.8 | 12179.3 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46104.6 |
| 22 | 7092921881581.7 | 12132.5 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46152.9 |
| 23 | 7092921939867.1 | 12122.4 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46153.9 |
| 24 | 7092921998143.5 | 12071.5 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46286.9 |
| 25 | 7092922056502.0 | 12132.3 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46204.3 |
| 26 | 7092922114838.6 | 12116.5 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46125.9 |
| 27 | 7092922173081.0 | 12118.2 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46101.9 |
| 28 | 7092922231301.0 | 12057.1 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46200.6 |
| 29 | 7092922289558.8 | 12118.2 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46327.6 |
| 30 | 7092922348004.5 | 12152.1 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46247.8 |
| 31 | 7092922406404.4 | 12125.5 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46218.8 |
| 32 | 7092922464748.7 | 12131.9 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46220.5 |
| 33 | 7092922523101.1 | 12128.3 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46274.8 |
| 34 | 7092922581504.2 | 12131.4 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46244.7 |
| 35 | 7092922639880.3 | 12077.1 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46231.6 |
| 36 | 7092922698189.0 | 12111.3 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46145.9 |
| 37 | 7092922756446.2 | 12150.0 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46354.0 |
| 38 | 7092922814950.3 | 12132.1 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46260.3 |
| 39 | 7092922873342.6 | 12151.6 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | 46307.1 |
| 40 | 7092922931801.3 | 12148.7 | 0 | 0 | 8 | 32 | 0 | 0 | 0.0 | last |

## Top host names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
| Trace | PyTorch Profiler (0) | 1 | 2330.1 |
| cpu_op | aten::copy_ | 1640 | 2056.1 |
| user_annotation | execute_context_0(0)_generation_8(32) | 40 | 483.1 |
| cpu_op | aten::to | 920 | 347.5 |
| cpu_op | aten::_to_copy | 680 | 346.6 |
| cpu_op | vllm::all_gather | 40 | 23.7 |
| cpu_op | record_param_comms | 80 | 21.3 |
| cpu_op | c10d::_allgather_base_ | 40 | 18.6 |
| user_annotation | xccl:_all_gather_base | 40 | 17.4 |
| cpu_op | aten::index | 240 | 10.1 |
| cpu_op | aten::slice | 3120 | 10.0 |
| cpu_op | vllm::all_reduce | 40 | 7.8 |
| cpu_op | Torch-Compiled Region: 0/1 | 40 | 7.7 |
| cpu_op | aten::sum | 440 | 7.6 |
| cpu_op | c10d::allreduce_ | 40 | 4.7 |
| cpu_op | aten::empty | 1320 | 4.5 |
| cpu_op | aten::sub | 200 | 4.4 |
| cpu_op | ## Call CompiledFxGraph f7mw6hvl4p3sjgg34n5n5fugd2yemlvk5ttyn3ddzmfp6vjrscdt ## | 40 | 4.4 |
| cpu_op | aten::linear | 40 | 4.3 |
| cpu_op | aten::as_strided | 4640 | 4.2 |

## Top device names

| Category | Name | Count | Duration (ms) |
| --- | --- | --- | --- |
