# P0.2 build spike: the stock image on two Arc Pro B70

The phase gate ([plan/phases.md](../../docs/xpu/plan/phases.md), P0.2): "The
stock image boots, serves, and generates once per model; the bank is
complete."

## Verdict

PASS. The image `vllm-xpu:v0.36.0rc1-0a987f57`, built with upstream's own
`docker/Dockerfile.xpu` from the fork's `0a987f57cc426d2f512cc07775ed5cf45dd0d49e`
on the base tag `v0.36.0rc1`, boots, serves, and generates on the two-card
host in every posture of the final table: Qwen3.8-27B-FP8 twice (eager, and
with graphs at the window the memory admits), Qwen4-35B-A3B-FP8 three times
(the base arguments, eager with MTP, and the recipe's default features with
MTP graphs at a lowered `--max-num-seqs`), and gemma-4-31B once (the base
checkpoint under online FP8). Launch 5, the fix leg, is green on every gate:
`RUNNER_SUMMARY` ok=47 fail=0. The oneCCL allreduce ladder shows no cliff
on this pair of cards at the tag's `torch 2.15.0+xpu` and `oneCCL 2022.1.2`
(eight sizes from 1 MiB to 128 MiB, five at or above 20 MiB, every result
correct, in four launches).

The bank is also the honest record of how the green was reached: four
earlier launches went red, every red from a cause the bytes name, and no fix
shipped before its cause was read (the root-cause rule). Two of the causes
were the runner's own (a device-monitor fraction read untruncated; the model
root never mounted), five were the stock engine's memory plan on two cards
(launch 3: the BF16 variants the recipes validate at TP4, and the Qwen4 MTP
graphs' share of the budget), and three were postures the first fitting
table served wrong (a window 60 MiB too large for graphs; MTP graphs that
leave 51 Mamba blocks for 256 sequences; a base checkpoint driven through
the instruct recipe's chat template). Two more runner defects never reached
the host: the twin caught them first (finding 7). Each cause is recorded
below with its refuting bytes and the commit that fixed it.

## The image

| Fact | Value |
| --- | --- |
| Tag | `vllm-xpu:v0.36.0rc1-0a987f57` |
| Image id | `sha256:7cf584bf26ef90493f8abde680e7c446159c6564087779978f5df9f9bd2892dd` |
| Created | 2026-12-19T18:41:02Z |
| Size (inspect) | 5,202,665,004 bytes |
| Base tag | `v0.36.0rc1` (`89a179d9749db0b58f34f7e2fc4e230d5a7051de`) |
| Fork commit | `0a987f57cc426d2f512cc07775ed5cf45dd0d49e` (tree clean; `build.sh` refuses a dirty tree) |
| Recipe | `docker/Dockerfile.xpu` (11.64 kB) through `tools/vllm-xpu/build.sh`: upstream's build line verbatim, the fallback `.buildkite/image_build/image_build_xpu.sh` uses when no published base image exists |
| Build | started 2026-12-19T18:27:27Z, `BUILD_RC=0 BUILD_SECONDS=1943` (32.4 minutes), `BUILD_DONE` 19:00:17Z; the last step, exporting the layers (920 s) and unpacking the image (223 s), took 1143 s of them, so the image's Created time (18:41:02Z) is its config's, written before the export |
| Entrypoint | `vllm serve`, workdir `/vllm-workspace` |
| Python | 3.14.11 (`/opt/venv`) |
| vLLM | `0.36.0rc2.dev10+g0a987f57c.xpu` (the tag plus the fork's commit count) |
| torch / triton | `2.15.0+xpu` / `3.9.0+xpu` |
| vllm-xpu-kernels | 0.1.18 |
| lmcache / nixl | 0.5.8 / 1.5.2 (the Dockerfile pins both) |
| transformers | 5.24.1 |
| oneCCL | 2022.1.2 (the probe's own print) |
| Docker on the host | 29.1.3 |

The import test ran a CPU-only container (no `--device`): the three versions
print and `torch.xpu.is_available()` is False there, as it is for any
container started without a device. The device proof is the launches.

### Disk

| Moment | Available bytes on the Docker filesystem |
| --- | --- |
| Before the build | 141,436,895,232 (131.7 GiB of 3,146,565,476,352) |
| Lowest watchdog sample (18:59:44Z, during the build) | 82,010,652,672 (76.4 GiB) |
| Right after the build | 80,861,331,456 (75.3 GiB) |
| Settled (19:00:44Z) | 114,789,556,224 (106.9 GiB) |

The host filesystem was at 97 percent used at every launch (107 GiB free of
2.9 T at launch 4's preflight). Nothing was removed: the owner's two
conditional rulings on freeing space were not needed. `docker system df`
before the build counted 252 images (1.524 TB); the settled read after it
253 (1.559 TB). The read right after the build failed with a transient daemon
error (`failed to calculate image disk usage: NotFound: snapshot ... does not
exist`), so the settled read one minute later is the record.

## The launches

| Launch | Started (UTC) | Commit | Runner md5 | Result | The reds and their causes | Fixed at |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-12-19T19:03:21Z | `0a987f57cc` | `3e956e9f9173198fceebd711571fcd5f` | ok=12 fail=2 | The first quiesce timed out with both cards free: the monitor prints used memory as a fraction (`used0=43.08203125` on every poll) and the reader's whole-number test rejected each poll. No posture booted; the exit trap restored the reference engine. | `c2e6698087` |
| 2 | 2026-12-19T19:55:44Z | `c2e6698087` | `2f42fac8b5424a4843996c5a1dd77d45` | ok=21 fail=5 | Every posture exited within seconds: `Invalid repository ID or local directory specified: '/models/qwen3.8-27b'`. The runner never mounted the host's model root into the container. The probe ran (8 sizes, no cliff). | `2225f970c3` |
| 3 | 2026-12-19T20:34:19Z | `2225f970c3` | `f8a5065d3e4dff5ead180f087ed4dc8c` | ok=21 fail=5 | The five recipe postures at TP2 on two cards refused to plan a KV cache: the stock memory arithmetic below. The probe ran again. | `a2fd5a2a50` |
| 4 | 2026-12-19T21:52:01Z | `a2fd5a2a50` | `0c0bbdd529ec69d0fed531b5d1b455f4` | ok=38 fail=3 | Three of the six fitting postures: the window 60 MiB too large for graphs, the Mamba block check over MTP graphs, and the base checkpoint under the instruct template. The probe ran a third time. | `762f7e6f47` |
| 5 | 2026-12-19T23:18:43Z | `762f7e6f47` | `ee3bb9839807f5102403094804fbaefa` | ok=47 fail=0 | None. Six postures booted and generated, the probe ran a fourth time, and the reference engine was restored and generated; the three launch-4 fixes are each proven by this leg's bytes (the section below). | none owed |

Every launch stopped the host's reference engine for its duration and
restored it at close (`REFERENCE_RESTORED_OK`, `REFERENCE_GENERATION_OK
n_ok=1` in all five), and every launch's `KERNEL_EVENTS_OK delta=0`: no
kernel event joined the host's log during a leg.

## The stock memory arithmetic (launch 3)

The engine at the tag sees 30.3 GiB on each card (`vllm/v1/worker/xpu_worker.py`)
and finds 29.33 and 29.52 GiB free at startup. XPU disables the extensible KV
cache (`vllm/platforms/xpu.py:440-441`), so the default utilization stays at
0.92 (`vllm/config/cache.py:246-247`): a 27.88 GiB budget per card, inside
which the weights, the activation profile, the encoder cache, and the graph
capture all take their share before the KV cache gets the rest
(`vllm/v1/worker/gpu_worker.py:905`). The planner then needs one request of
`max_model_len` to fit (`vllm/v1/core/kv_cache_planning.py:101-140`).

| Posture (launch 3) | Weights per card | Graph capture | Available KV cache | The raise |
| --- | --- | --- | --- | --- |
| Qwen3.8-27B BF16, eager, TP2 | 26.01 GiB (51.75 GiB checkpoint) | none | -1.82 GiB | `No available memory for the cache blocks` |
| Qwen3.8-27B BF16, graphs, TP2 | 26.01 GiB | 34 s, 0.00 GiB | -1.86 GiB | the same |
| Qwen4-35B-A3B FP8, MTP graphs, TP2 | 19.06 GiB (56.03 GiB checkpoint) | 113 s, 5.32 and 4.97 GiB | -0.23 GiB | the same |
| gemma-4-31B BF16, utilization 0.9 | 30.16 GiB (58.25 GiB checkpoint) | none | -2.97 GiB | the same |
| gemma-4-31B BF16, utilization 0.98 | not loaded | none | none | `Free memory on device xpu:1 (29.52/30.3 GiB) on startup is less than desired GPU memory utilization (0.98, 29.69 GiB)` |

The recipes validate these BF16 variants at TP4 on four cards (the Qwen3.8
recipe's XPU section and the gemma recipe's XPU override
`--tensor-parallel-size 4`), which a two-card host cannot run. The BF16
postures left the table for that reason; their record is this launch.

## Launch 4: the postures that fit, and three reds with their causes

The table commit `a2fd5a2a50` served six postures; three went red.

### Qwen3.8-27B-FP8 with graphs at the full window

The graphs captured (22 s, 1.03 and 1.02 GiB per card; 51 PIECEWISE and 2
FULL) and the planner then refused the 262,144-token window: "To serve at
least one request with the model's max seq len (262144), (8.25 GiB KV cache
is needed, which is larger than the available KV cache memory (8.19 GiB).
Based on the available memory, the estimated maximum model length is
260416." The graph profiling is inside the utilization budget
(`gpu_worker.py:919`: the 0.92 utilization is equivalent to 0.884 without
it), so the same weights that leave 9.32 GiB eager leave 8.22 GiB with
graphs. The posture now carries `--max-model-len auto`, the lever the Qwen4
recipe's hardware override uses: the planner fits the length to the memory
by a binary search (`vllm/v1/core/kv_cache_planning.py:1143-1276`).

### Qwen4-35B-A3B-FP8 with MTP graphs at utilization 0.96

The largest utilization the startup check admits on these cards spent 5.32
and 4.97 GiB per card on the MTP graphs (108 s, after "Capturing
autoregressive speculator...") and left 0.98 and 0.61 GiB of KV cache: the
auto fit chose 27,200 tokens, 27,744 tokens of cache, 51 Mamba blocks. For a
hybrid model under full decode graphs the engine at the tag raises when
`max_num_reqs` exceeds the block count (`vllm/config/compilation.py`, the
check `resolve_cudagraph_mode_and_sizes` applies at its line 1694): "max_num_seqs
(256) exceeds available Mamba cache blocks (51). Each decode sequence
requires one Mamba cache block, so CUDA graph capture cannot proceed. Please
lower max_num_seqs to at most 51 or increase gpu_memory_utilization." The
posture carries `--max-num-seqs 32`, the engine's own remedy with a margin.

### gemma-4-31B under the instruct recipe's chat template

The base checkpoint (D-20) carries no chat template; the preflight records
`chat_template=none`, `quant_method=none`, 62,578,667,869 bytes in two
safetensors files, architecture `Gemma4ForConditionalGeneration`. Driven
through the -it recipe's `--chat-template examples/tool_chat_template_gemma4.jinja`
and `gemma4` reasoning parser, the engine answered 64 tokens of "geqqthought"
in the `reasoning` field with an empty `content`: `GENERATE ...: FAIL
empty_text tokens=64`. The posture now generates a plain completion with the
recipe's XPU override arguments verbatim, and `--quantization fp8_per_tensor`.

## Launch 5: the fix leg

Commit `762f7e6f47`, runner md5 `ee3bb9839807f5102403094804fbaefa`,
started 2026-12-19T23:18:43Z, closed 2026-12-20T00:03:12Z (44 minutes 29
seconds): the preflight at 23:18:45Z, the reference engine stopped at
23:20:47Z, six postures each booted, served one request, and stopped, the
probe at 23:53:26Z, the restore from 23:54:40Z to 00:03:11Z. Every gate
green: `BOOT_..._OK` and `GENERATE_..._OK n_ok=1` for the six postures,
`ALLREDUCE_PROBE_OK sizes=8`, `ALLREDUCE_CLIFF_OK n_ge20mib=5`,
`KERNEL_EVENTS_OK delta=0`, `REFERENCE_RESTORED_OK`,
`REFERENCE_GENERATION_OK n_ok=1`, `RUNNER_SUMMARY ok=47 fail=0`.

Every posture is `vllm serve` through the image's entrypoint with the model
root mounted read-only at `/models`, the two cards visible, and port 8000.
The Qwen postures set `VLLM_USE_RUST_FRONTEND=1` (the recipe's environment);
the gemma posture runs the Python frontend. The arguments below are those
beyond `--tensor-parallel-size 2`; each posture's own record is the
posture.txt in its directory. Boot is docker run to the first successful
identity read; the memory columns are the engine's own log lines (weights
at `vllm/v1/worker/gpu/model_runner.py:472`, the available KV cache at
`vllm/v1/worker/gpu_worker.py:905`, the auto fit at
`vllm/v1/core/kv_cache_planning.py:1256`, the cache size at
`vllm/v1/core/kv_cache_utils.py:1200`, the engine init at
`vllm/v1/engine/core.py:440`).

| Posture | Arguments | Boot | Weights per card | Graph capture | Available KV cache | Window | KV cache | Engine init | Answer |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Qwen3.8-27B-FP8, eager | `--enforce-eager --enable-auto-tool-choice --tool-call-parser qwen3_coder --reasoning-parser qwen3 --mm-encoder-tp-mode data` | 142 s | 14.76 GiB | none | 9.32 GiB | 262,144 tokens | 296,021 tokens, 1.13x | 49.80 s | HTTP 200, 64 tokens: "2, 3, 5" in `content`, the reasoning in `reasoning` |
| Qwen3.8-27B-FP8, graphs at the auto window | the same without `--enforce-eager`, with `--max-model-len auto` | 188 s | 14.76 GiB | 22 s, 1.03 and 1.02 GiB (the profiling capture: 2 FULL and 51 PIECEWISE); 20 s, 0.31 GiB at the fitted window | 8.22 GiB | 260,416 (`auto` from 262,144; 8.19 GiB) | 261,224 tokens, 1.00x | 101.87 s | the same answer, field for field |
| Qwen4-35B-A3B-FP8, the base arguments | `--trust-remote-code --enable-prefix-caching --max-model-len auto` | 303 s | 18.59 GiB | 76 s, 1.17 and 1.18 GiB; 47 s, 0.42 GiB | 3.99 GiB | 378,624 (`auto` from 1,048,576; 3.98 GiB) | 379,672 tokens, 1.00x | 189.51 s | HTTP 200, 64 tokens, the thinking text in `content`, `reasoning` null |
| Qwen4-35B-A3B-FP8, eager with MTP | `--trust-remote-code --enable-prefix-caching --max-model-len auto --enforce-eager --enable-auto-tool-choice --tool-call-parser qwen4 --reasoning-parser qwen4 --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}' | 188 s | 19.06 GiB | none | 5.34 GiB | 449,344 (`auto` from 1,048,576; 5.32 GiB) | 450,369 tokens, 1.00x | 53.47 s | HTTP 200, 64 tokens: "Three prime numbers: 2" in `content`, the reasoning in `reasoning` |
| Qwen4-35B-A3B-FP8, MTP graphs at utilization 0.96 | the same without `--enforce-eager`, with `--gpu-memory-utilization 0.96 --max-num-seqs 32` | 399 s | 19.06 GiB | 111 s, 1.83 and 1.84 GiB (after "Capturing autoregressive speculator...", `vllm/v1/worker/gpu/spec_decode/autoregressive/speculator.py:119`); 66 s, 0.85 and 0.86 GiB | 4.78 GiB | 399,296 (`auto` from 1,048,576; 4.76 GiB) | 400,314 tokens, 1.00x | 270.77 s | the same answer as eager with MTP, field for field |
| gemma-4-31B, online FP8, eager | `--quantization fp8_per_tensor --enforce-eager --attention-backend flash_attn --trust-remote-code --gpu-memory-utilization 0.9 --no-enable-prefix-caching --max-num-batched-tokens 8192 --max-model-len 5120` | 167 s | 16.47 GiB, after `Quantizing 240 layers of types: ... (from linear: fp8_per_tensor_static)` (`vllm/model_executor/model_loader/base_loader.py:249`) | none | 6.66 GiB | 5,120 tokens (the recipe's) | 15,693 tokens, 3.07x | 55.23 s | HTTP 200, 16 tokens, a completion: " a city of contrasts. It is a place where the old meets the new," |

The three launch-4 reds, each closed by this leg's bytes. The Qwen3.8 graph
posture: the planner's own line, `--max-model-len auto reduced max_model_len
from 262144 to 260416 (8.19 GiB XPU available for the KV cache)`, lands on
the length launch 4's estimate named, and the second capture then fits (the
graph pool 0.31 GiB). The Qwen4 MTP posture: `--max-num-seqs 32` boots past
the check that raised at launch 4 (the check prints nothing when it passes)
and plans 400,314 tokens of cache where launch 4's 256 sequences over 51
Mamba blocks raised; the hybrid layout sets the attention block size to 1088
tokens so the attention page equals the Mamba page
(`vllm/platforms/interface.py:1231`, padded by 1.49 percent at `:1258`). Its
own account at the close of capture
(`vllm/v1/worker/gpu_worker.py:1277`): 20.86 GiB consumed by the weights and
non-torch memory, 3.44 GiB of peak activation, 0.86 GiB of graph pool against
1.99 GiB estimated (`:1214`), under a 0.96 utilization equivalent to 0.894
without the graph profiling (`:919`); the runner's device read after boot was
30,499 and 29,948 MiB used of 32,656 per card, after the generation 31,115
and 30,563. The gemma posture: `Quantizing 240 layers ... fp8_per_tensor_static`
and no deprecation warning, the completion answered (the base checkpoint
continues the prompt; the correctness bar is P0.3's).

During the Qwen4 eager posture the Rust frontend's access log recorded seven
concurrent `GET /v1/models` from one external client at 23:39:41Z, all
status 200: the host's port 8000 is probed by a pool that expects the
reference engine, and any fork engine on the port answers them. They are
served by the frontend and reach no engine step. The client address is
masked in the bank (the redaction note).

## The allreduce ladder

The probe (`tools/vllm-xpu/allreduce_probe.py`) runs a two-rank
`torch.distributed` allreduce inside the stock image, one tensor per size,
and checks every element of every result against the expected sum. oneCCL
2022.1.2 under `torch 2.15.0+xpu`, world size 2, the two cards joined as oneCCL's
topology recognition reports it, over PCIe. Seconds per iteration, 20
iterations each:

| MiB | Launch 2 | Launch 3 | Launch 4 | Launch 5 |
| --- | --- | --- | --- | --- |
| 1 | 0.000126 | 0.000127 | 0.000128 | 0.000129 |
| 4 | 0.000480 | 0.000483 | 0.000481 | 0.000478 |
| 16 | 0.001748 | 0.001755 | 0.001749 | 0.001747 |
| 20 | 0.002152 | 0.002147 | 0.002149 | 0.002149 |
| 24 | 0.002578 | 0.002575 | 0.002577 | 0.002577 |
| 32 | 0.003431 | 0.003426 | 0.003430 | 0.003429 |
| 64 | 0.006828 | 0.006819 | 0.006826 | 0.006828 |
| 128 | 0.013629 | 0.013606 | 0.013620 | 0.013622 |

Every result correct (`correct=1` on every line), `ALLREDUCE_CLIFF_OK
n_ge20mib=5` in every launch: the time grows linearly with the size, about
106 microseconds per MiB, and no size hangs. The cliff the predecessor
recorded for oneCCL's default algorithm at 20 MiB and above on a pair of
these cards does not reproduce at the tag's torch and oneCCL on this host.

## The eager comparison (Qwen3.8-27B-FP8)

Both columns are launch 5: the same image, the same host state, the same
request at temperature 0.

| | `--enforce-eager` | Graphs at `--max-model-len auto` |
| --- | --- | --- |
| Boot to the first request | 142 s | 188 s |
| Weights per card | 14.76 GiB | 14.76 GiB |
| Graph capture | none (torch.compile, graphs and JIT warmup off) | 22 s, 1.03 and 1.02 GiB per card (the profiling capture: 2 FULL and 51 PIECEWISE), then 20 s and 0.31 GiB at the fitted window |
| Available KV cache | 9.32 GiB | 8.22 GiB |
| Window | 262,144 tokens (the model's full length) | 260,416 tokens (`--max-model-len auto`: 8.19 GiB available) |
| KV cache | 296,021 tokens, 1.13x | 261,224 tokens, 1.00x |
| Engine init (profile, KV cache, warmup) | 49.80 s | 101.87 s |
| Generation | HTTP 200, 64 tokens, content "2, 3, 5", reasoning present, `finish_reason` length | the same answer, field for field |

Launch 4's eager posture, the same arguments, booted in 147 s with an engine
init of 49.70 s: the eager numbers repeat within a second across the two
launches. Eager serves the model's whole 262,144-token window on two cards;
the graphs cost 1.03 and 1.02 GiB per card and, at the full window, miss the
KV budget by 0.06 GiB (launch 4); at the auto-fit window they serve 260,416
tokens with 1.00x concurrency. The phase measures nothing about throughput;
which posture is faster is P0.3's question, and the comparison here is only
what each costs at boot.

For Qwen4-35B-A3B-FP8 the same contrast (launch 5, launch 4 in parentheses):
the base arguments with graphs booted in 303 s (308 s), two captures, 76 s
at 1.17 and 1.18 GiB and 47 s at 0.42 GiB; eager with MTP in 188 s (187 s);
and the MTP graphs at utilization 0.96 with `--max-num-seqs 32` in 399 s,
two captures, 111 s at 1.83 and 1.84 GiB and 66 s at 0.85 and 0.86 GiB.

## Findings

1. **The utilization bound.** No utilization above 0.96 passes the startup
   check on these cards at the tag: 30.3 GiB seen, 29.33 GiB free, and the
   check (`vllm/v1/worker/utils.py:800-844`) raises when free is below the
   request. The 0.98 posture of launch 3 never loaded its weights.
2. **The graph memory is inside the budget.** Since v0.21.0 the graph
   profiling is charged to `--gpu-memory-utilization` (`gpu_worker.py:919`);
   at 0.96 with the MTP graphs the equivalent without it was 0.776 in
   launch 4's posture (256 sequences) and 0.894 in launch 5's (32 sequences).
3. **The Mamba block check binds MTP graphs on two cards.** With 51 Mamba
   blocks the engine asks for at most 51 sequences; `--max-num-seqs 32`
   clears it. `-cc.cudagraph_mode=PIECEWISE` (the engine's own spelling of
   the setting, `vllm/config/vllm.py:2090`) would also bypass the check; it
   was not tried, and its memory is unproven here.
4. **The chat protocol's reasoning field is `reasoning`.** The tag renames
   the deprecated `reasoning_content` on the way out
   (`vllm/entrypoints/openai/chat_completion/protocol.py:617-633`); both the
   Python frontend (gemma) and the Rust frontend (`VLLM_USE_RUST_FRONTEND=1`,
   the Qwen postures) emit `reasoning`. A reader of the old name sees an
   empty answer.
5. **The checkpoints as the preflight read them** (config sha256, bytes,
   safetensors files, architecture, quantization, chat template):

   | Model | config sha256 | Bytes | Files | Architecture | Quantization | Chat template |
   | --- | --- | --- | --- | --- | --- | --- |
   | Qwen3.8-27B-FP8 | `74227dd6...c70bc` | 30,890,087,693 | 66 | `Qwen3_5ForConditionalGeneration` | fp8 | file |
   | Qwen4-35B-A3B-FP8 | `fd8c8182...51e70f` | 60,201,793,333 | 33 | `Qwen4MoeForConditionalGeneration` | fp8 | none |
   | gemma-4-31B | `6a81841c...21267e` | 62,578,667,869 | 2 | `Gemma4ForConditionalGeneration` | none | none |

   The full digests are in each launch's preflight directory.
6. **Erratum: `--quantization fp8` is deprecated at the tag, not raising.**
   The fork recorded that `fp8` raises `Cannot find the config file for fp8`
   ([plan/revalidation.md](../../docs/xpu/plan/revalidation.md) row 2, and
   [naming.md](../../docs/xpu/naming.md) in its runner-knob row). The tag's
   bytes say otherwise: `Fp8Config.get_config_filenames` returns an empty
   list (`vllm/model_executor/layers/quantization/fp8.py:153-154`), and the
   loader's empty-list branch resolves `fp8` with a deprecation warning to
   `fp8_per_tensor` and returns the online configuration
   (`vllm/model_executor/model_loader/weight_utils.py:347-357`); the raise at
   `:382` is reached only past the checkpoint's config-file search, which the
   empty list skips, and the constructor's raise at
   `vllm/model_executor/layers/quantization/fp8.py:107-111` is never reached
   for online quantization. The live bytes agree: launch 4's gemma posture
   logged `--quantization fp8 is deprecated for online quantization; use
   --quantization fp8_per_tensor instead.` (`weight_utils.py:349`), then
   `Quantizing 240 layers ... fp8_per_tensor_static`, and served the request
   (HTTP 200, 64 tokens). The refuting bytes are
   launch4/leg/gemma-4-31b_tp2_onlinefp8/serve.log in this bank. The
   posture uses `fp8_per_tensor`, the name
   `docs/features/quantization/online.md:39` documents, and the two documents
   are corrected with this bank.
7. **Two runner defects the twin caught before the host.** The completion
   kind requested `/v1/completion` (the endpoint kept the kind's name; no
   posture had used the kind, the existence-only green gate class), and the
   text filter read the deprecated `reasoning_content` only. Twin run 18
   over the first derivation was red on 23 arms, every one through the gemma
   posture's generation; both fixed at the derivation source, and two arms
   joined the battery (an answer whole in the reasoning field is a real
   generation; a copy of the runner with the earlier filter is seen to
   judge it empty).
8. **A transient Docker daemon error after the build.** `docker system df`
   failed once with a missing snapshot a few seconds after the build
   finished; the settled read a minute later is the record. A host quirk,
   not a fork defect.
9. **One build lint warning, in upstream's file.** Docker's build check
   reports `MultipleInstructionsDisallowed: Multiple CMD instructions
   should not be used in the same stage because only the last one will be
   used (line 125)` for `docker/Dockerfile.xpu`. The Dockerfile is
   upstream's, untouched by the fork; the warning is upstream's to answer.
10. **Answers at a 64-token cap.** The spike asks one short question with a
   64-token cap, which cuts every answer before its last word: Qwen3.8 eager
   gives "2, 3, 5" in `content` and its reasoning in `reasoning`; Qwen4 with
   the base arguments thinks in `content` (no reasoning parser in the base
   arguments); Qwen4 eager with MTP and its graph posture give "Three prime
   numbers: 2" and their reasoning in `reasoning`. Each is a real, on-topic
   generation; the correctness bar belongs to P0.3's battery. The Qwen3.8
   answer is byte-identical in `content` and `reasoning` between eager and
   graphs (temperature 0, the same request). gemma-4-31B, a completion of
   "The capital of Finland is", answers " a city of contrasts. It is a place
   where the old meets the new," in 16 tokens: a fluent continuation, not the
   fact, which is the base checkpoint's behaviour (D-20).
11. **The host's port 8000 is probed.** Seven concurrent `GET /v1/models`
   from one external client reached the fork's Qwen4 eager posture at
   23:39:41Z, all answered 200 by the frontend. A fork engine on the port
   stands in for the reference engine for the pool's probes; they reach no
   engine step, and the client address is masked in the bank.

## The twin

| Run | Over | Verdict |
| --- | --- | --- |
| 8 | the launch-1 runner bytes | `TWIN: 33 ok, 0 failed` |
| 11, 12 | the launch-2 bytes | `TWIN: 35 ok, 0 failed`, byte-identical |
| 13, 14 | the launch-3 bytes | `TWIN: 38 ok, 0 failed`, byte-identical |
| 15 | the first launch-4 derivation | `TWIN: 37 ok, 2 failed`: red on two counts the derivation had wrong (the authoring record) |
| 16, 17 | the launch-4 bytes | `TWIN: 39 ok, 0 failed`, byte-identical |
| 18 | the first launch-5 derivation | `TWIN: 18 ok, 23 failed`, every failure through the gemma generation (the authoring record) |
| 19, 20 | the launch-5 bytes | `TWIN: 41 ok, 0 failed`, byte-identical |

Run 15's two reds: a red-only log line counted as a green line, and one
fault line per fork container; both fixed at the derivation source before
the host saw the bytes.

## What is open

- P0.0: upstream has published `v0.36.0rc0` and `v0.36.0rc1` only; the GA
  tag is not out, and the tag-freeze gate stays open.
- Throughput, latency, and the correctness bar are P0.3's (the stock baseline
  battery).
- The gemma base checkpoint's chat behaviour is untested by design (D-20:
  the fork drives it with plain-text completions).
- `-cc.cudagraph_mode=PIECEWISE` as the MTP posture's alternative to a lowered
  `--max-num-seqs` is untried.

## Evidence layout

| Directory | Content |
| --- | --- |
| build/ | the build log, the watchdog log, the image inspect, the import test, the disk reads |
| launch1/ to launch5/ | each leg's directory as the runner wrote it (timeline.txt, the per-posture directories with serve.log, posture.txt, the request and response, the device reads before and after generation; preflight/; the quiesce log; close/ with the restore log), the outer identity files (commit.txt, runner-md5.txt, image.txt, launch.txt, tree-status.txt), the runner's stdout.log, and host-manifest.sha256, the digests the fetch verified on the host before the masks |
| `twin/` | the twin outputs of runs 8 and 11 to 20 (the red runs 15 and 18 included: the authoring record) |

`SHA256SUMS` covers every file of the bank except itself.
`results/REDACTION-2026-12-19-p0-build-spike.md` records the masks.
