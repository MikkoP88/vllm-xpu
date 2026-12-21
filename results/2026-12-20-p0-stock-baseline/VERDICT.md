# P0.3 stock baseline: the six postures on two Arc Pro B70

The phase gate ([plan/phases.md](../../docs/xpu/plan/phases.md), P0.3): "The
bank is complete and every lane has a recorded result (green, or red with its
cause). The baseline table is added to
[registry/reference-numbers.md](../../docs/xpu/registry/reference-numbers.md)."

## Verdict

PASS. The image `vllm-xpu:v0.36.0rc1-0a987f57`, the build spike's image
unchanged ([its bank](../2026-12-19-p0-build-spike/VERDICT.md)), serves all
six postures of [plan/phases.md](../../docs/xpu/plan/phases.md) on the
two-card host — for each model the posture upstream publishes and the fork's
target posture (the FP8 checkpoint, `--kv-cache-dtype fp8`, MTP with three
draft tokens) — through the whole battery: boot and identity, the output
battery, the non-text lane, the four rate lanes on a boot of their own.
Leg 4, the second measurement leg, closed `RUNNER_SUMMARY ok=72 fail=1`;
its only red is the published gemma prefill cells, red by design (the
recipe's own 5,120-token window against the 8K and 32K prompts; the leg-3
section), and each of the four fixes is proven by this leg's bytes (the section
below). The non-text lane is 2/2 on every posture: the four Qwen postures describe the image and the video; on gemma, the base checkpoint under the chat template, the lane proves the path (both assets accepted and embedded) and the answer is a loop on the template's tail, not a description (the section on the answers). The first measurement leg (leg 3) closed `RUNNER_SUMMARY
ok=50 fail=7` with every red root-caused from its bytes and no fix shipped
before its cause was read; one commit (`09a0b4c40d`) turned
the four knobs, and the second leg is their proof. Two legs before the
measurement refused at their preflights and touched nothing (the legs table).

Every lane was read against the checkpoint's card and the tag's
registrations before it ran (D-21, L24): the three checkpoints take text,
image and video, none audio
([the matrix](../../docs/xpu/plan/revalidation.md#the-model-cards)).

## The legs

| Leg | Preflight (UTC) | Commit | Runner sha256 | Twin before it | Result | The reds and their causes | Fixed at |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-12-20T07:43:42Z | `5713de13cc` | `111b2d1c5094` | runs 7 and 8 (TWIN: 64 ok, 0 failed) | ok=0 fail=1 | `PREFLIGHT: FAIL bench_client_no_dataset_flag`: the probe grepped the image's bare `vllm bench serve --help` for one flag, and at the tag that help is upstream's grouped form, a list of config groups with no flag on a line of its own (`FlexibleArgumentParser.format_help`, `vllm/utils/argparse_utils.py`); the twin's stub had answered a flat help no image prints. No posture booted; the reference engine was never stopped. | `ea386f0c22` |
| 2 | 2026-12-20T10:01:15Z | `ea386f0c22` | `b8cd20e0dc21` | runs 11 and 12 (TWIN: 67 ok, 0 failed) | ok=1 fail=1 | `PREFLIGHT: FAIL nontext_video_absent`, one check after its first passed: the preflight's video generator imported `RandomDatasetForMultimodal`, a class the tag never defines (the generator is `RandomMultiModalDataset`, `vllm/benchmarks/datasets/datasets.py:899`; its `generate_synthetic_video` at line 961), and the file was written empty. No posture booted; the reference engine untouched. | `97043a7bbb` |
| 3 | 2026-12-20T12:02:04Z | `97043a7bbb` | `203984c23078` | runs 13 and 14 (TWIN: 69 ok, 0 failed) | ok=50 fail=7 | 7 lanes: both Qwen3.8 postures exited at boot (the planner's window against the KV budget; the Mamba block check against 256 sequences), the video request of all four postures with a vision tower (a runner defect: the asset on the command line), both gemma non-text lanes (the base release's missing chat template), and the published gemma prefill cells (the recipe's 5,120 window against the 8K and 32K prompts). Each cause in its section. | `09a0b4c40d` |
| 4 | 2026-12-20T18:15:39Z | `09a0b4c40d` | `acc64dcfcc5e` | runs 21 and 22 (TWIN: 79 ok, 0 failed) | ok=72 fail=1 | the published gemma prefill cells: the recipe's own 5,120-token window against the 8K and 32K prompts, red by design (the leg-3 section) | none owed |

The two refusals touched nothing: each leg stopped at its preflight, before
the reference engine was stopped (exit 3, the runner's refusal path), and
left its preflight directory as the record. The two measurement legs each
stopped the reference engine for their duration and restored it at the
close: `REFERENCE_RESTORED_OK`, `REFERENCE_GENERATION_OK n_ok=1` and
`KERNEL_EVENTS_OK delta=0` in both (leg 4's lines are in its log).

## The postures

Each posture boots twice on fresh engines: boot `a` carries the identity, the
output battery and the non-text lane; boot `b` the four rate lanes, upstream's
own `vllm bench serve` at the tag under the image's entrypoint, two runs per
cell on its own sample (the cells' definitions are the runner's header:
solo, two requests one at a time, 64 in and 200 out, the per-request
completion tokens over the request's latency; aggregate, four at once, 64 in
and 256 out, the client's own `output_throughput`; prefill at 8,192 and
32,768 tokens in, four out, one at a time, the prompt tokens over the time
to first token). The rate is tokens per second, the mean of the two runs; a
cell whose prompts exceed the posture's window is red with its cause, never
skipped.

### Leg 4: the second measurement leg

| Posture | Boot a (s) | Battery | Non-text | Boot b (s) | Rates | Solo | Aggregate | Prefill 8K | Prefill 32K |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| qwen3.8-27b-fp8_tp2_published | 162 | 17/17 | 2/2 | 157 | 8/8 | 27.724 | 84.7225 | 2209.04 | 2581.77 |
| qwen3.8-27b-fp8_tp2_target | 223 | 17/17 | 2/2 | 222 | 8/8 | 83.962 | 227.983 | 2162.4 | 2314.51 |
| qwen4-35b-a3b-fp8_tp2_published | 304 | 17/17 | 2/2 | 309 | 8/8 | 72.256 | 223.991 | 5446.64 | 6339.03 |
| qwen4-35b-a3b-fp8_tp2_target | 379 | 17/17 | 2/2 | 379 | 8/8 | 138.628 | 328.905 | 4917.15 | 5328.53 |
| gemma-4-31b_tp2_published | 162 | 16/16 | 2/2 | 162 | red (4/8: prefill 8K/32K refused, max_model_len=5120) | 10.384 | 41.085 | — | — |
| gemma-4-31b_tp2_target | 162 | 16/16 | 2/2 | 162 | 8/8 | 9.987 | 40.28 | 2205.32 | 1655.18 |

### Leg 4's reds, read from their bytes

- `RATES_gemma-4-31b_tp2_published-b: FAIL n_ok=4 of 8 first=prefill8k_run1 completed=0 failed=2 rate=na err=Bad Request max_model_len=5120 input_len=8192` — the published gemma prefill cells, red by design: the recipe's own window of 5,120 tokens refuses the 8,192- and 32,768-token prompts before a token is generated (the leg-3 section); the target posture, on `--max-model-len auto`, measures both cells (2205.32 and 1655.18 tok/s).

### Leg 3: the first measurement leg

| Posture | Boot a (s) | Battery | Non-text | Boot b (s) | Rates | Solo | Aggregate | Prefill 8K | Prefill 32K |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| qwen3.8-27b-fp8_tp2_published | — | red (container_exited) | — | — | — | — | — | — | — |
| qwen3.8-27b-fp8_tp2_target | — | red (container_exited) | — | — | — | — | — | — | — |
| qwen4-35b-a3b-fp8_tp2_published | 303 | 17/17 | red (1/2: video 400) | 303 | 8/8 | 72.214 | 224.387 | 5451.9 | 6345.87 |
| qwen4-35b-a3b-fp8_tp2_target | 379 | 17/17 | red (1/2: video 400) | 379 | 8/8 | 138.618 | 331.588 | 4916.47 | 5327.52 |
| gemma-4-31b_tp2_published | 178 | 16/16 | red (0/2: image 400 video 400) | 162 | red (4/8: prefill 8K/32K refused, max_model_len=5120) | 10.3515 | 40.855 | — | — |
| gemma-4-31b_tp2_target | 162 | 16/16 | red (0/2: image 400 video 400) | 162 | 8/8 | 10.291 | 40.0045 | 2205.25 | 1655.03 |

## Leg 3: the seven reds and their causes

**Both Qwen3.8-27B-FP8 postures exited at boot.** The published posture
(`--enforce-eager` with MTP, the recipe's XPU configuration and its MTP
note) planned its KV cache for the model's full window, and the planner
raised (`core.py:1811`): "To serve at least one request with the model's max
seq len (262144), (9.01 GiB KV cache is needed,
which is larger than the available KV cache memory
(8.76 GiB). Based on the available memory, the
estimated maximum model length is 254592." The engine's own estimate here, 254,592 tokens, is the window
`--max-model-len auto` set on this posture in leg 4. The
target posture (graphs on, `--max-model-len auto`, `--kv-cache-dtype fp8`,
MTP with three draft tokens) passed the planner and raised at the engine's
own check (`multiproc_executor.py:1282`, the message of
`vllm/config/compilation.py:1695`): "max_num_seqs (256) exceeds
available Mamba cache blocks (127). Each decode sequence requires one
Mamba cache block, so CUDA graph capture cannot proceed. Please lower
max_num_seqs to at most 127 or increase
gpu_memory_utilization." The published posture names no window and the
target posture no sequence bound; the stock memory plan on two cards admits
neither the model's full window at the graph budget nor 256 sequences over
the Mamba blocks the budget leaves.

**The video request of all four postures with a vision tower was refused.**
The runner passed the video's base64 on `jq`'s argument list; the asset is
148,317 bytes, 197,756 as base64, over Linux's 128 KiB limit
for one argument, and `jq` wrote one empty byte to each request file:
`/usr/bin/jq: Argument list too long` 4 times in the leg's log,
four video requests of 1 byte each. The server answered each
honestly: the Rust frontend's "Failed to parse the request body as JSON:
EOF while parsing a value at line 1 column 0" and the Python frontend's "1
validation error: body Field required". A runner defect (the asset on a
command line), never the engine's.

**Both gemma non-text lanes were refused.** The image request
(5,780 bytes, well formed) answered 400 with "As of transformers
v4.44, default chat template is no longer allowed, so you must provide a
chat template if the tokenizer does not define one" — the tag's
`ChatTemplateResolutionError` (`vllm/renderers/hf.py:921`), because the
base checkpoint ships no chat template (D-20) and the posture named none.
The video request was the one-byte defect above. The tag ships a chat
template for the architecture, `examples/tool_chat_template_gemma4.jinja`;
the fix passes it for the non-text lane, and the completion battery stays
on plain prompts.

**The published gemma prefill cells were refused.** The recipe's own window,
`--max-model-len 5120`, is below the 8,192- and 32,768-token prompts, and
the engine answered both runs of both cells "Bad Request
max_model_len=5120": `RATES_gemma-4-31b_tp2_published-b: FAIL n_ok=4 of 8`. The lane is red with
its cause by design — the posture upstream publishes cannot prefill 8K on
this host — and stays red in leg 4 (red (4/8: prefill 8K/32K refused, max_model_len=5120));
the target posture, which takes `--max-model-len auto`, measures both cells.

## Leg 4: the four knobs, each proven by its bytes

**`--max-model-len auto` on the published Qwen3.8 posture.**
booted in 162 s; the planner's own line: `--max-model-len auto reduced max_model_len from 262144 to 254592 (8.76 GiB XPU available for the KV cache)`; the cache is 255,377 tokens for 254,592 per request (1.00x); the battery 17/17, the non-text lane 2/2, the rate lanes 8/8.

**`--max-num-seqs 64` on the target Qwen3.8 posture.**
booted in 223 s; the cache is 362,968 tokens for 262,144 per request (1.38x); the battery 17/17, the non-text lane 2/2, the rate lanes 8/8. The hybrid planner set a 1,600-token attention page and padded the Mamba page to equal it (its two lines of the boot log, `vllm/platforms/interface.py`) The engine's check
(`vllm/config/compilation.py:1691`) compares the sequence bound with the
block count and prints nothing when it passes: the check that raised in leg 3
at 256 sequences over 127 blocks,
the engine's own remedy ("lower max_num_seqs to at most
127") taken with a margin.

**The video asset through the standard input.** The request file is now
198,047 bytes, built by `jq` from the asset on its standard input; the
non-text lane is 2/2 on Qwen3.8 published, 2/2 on
Qwen3.8 target, 2/2 on Qwen4 published, 2/2 on
Qwen4 target, 2/2 on gemma published and 2/2 on
gemma target.

**The chat template for gemma's non-text lane.** Both gemma postures pass
`examples/tool_chat_template_gemma4.jinja` for the non-text lane; the lane is
2/2 and 2/2; the completion battery, on plain
prompts, stays 16/16 and
16/16.

### What the models answered

The lane's two requests carry one asset each before the text "Describe what
you see in one sentence." (`max_tokens` 128, temperature 0): the image is the
tag's own design asset
`docs/assets/design/hybrid_kv_cache_manager/full_attn.png`, read out of the
image; the video is the tag's own synthetic generator
(`RandomMultiModalDataset.generate_synthetic_video`, seeded, 128 by 128, 16
frames). The answers as the response files carry them — the text's head,
content and reasoning together, as the runner reads them:

| Posture | Image answer (the text's head) | Tokens | Video answer (the text's head) | Tokens |
| --- | --- | --- | --- | --- |
| qwen3.8-27b-fp8_tp2_published | Based on the image provided, here is a description in one sentence:  The image displays a horizontal number li… | 44 | The image displays a dense, uniform pattern of multicolored static noise, resembling the visual artifact of a … | 28 |
| qwen3.8-27b-fp8_tp2_target | Based on the image provided, here is a description in one sentence:  The image displays a horizontal number li… | 43 | The image displays a dense, uniform pattern of multicolored static noise, resembling the visual artifact of an… | 27 |
| qwen4-35b-a3b-fp8_tp2_published | The image shows a horizontal sequence of 15 numbered boxes, ranging from 0 to 14, with the first seven boxes (… | 55 | The video shows a static, colorful, pixelated pattern with no discernible objects or movement. | 20 |
| qwen4-35b-a3b-fp8_tp2_target | A horizontal row of 15 numbered boxes from 0 to 14, with the first seven boxes (0 through 6) shaded in light b… | 48 | The video shows a screen filled with colorful static noise, resembling the visual distortion seen on an old te… | 26 |
| gemma-4-31b_tp2_published | thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀th… | 128 | thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀th… | 128 |
| gemma-4-31b_tp2_target | thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀th… | 128 | thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀thought 𒀀th… | 128 |

The four Qwen postures describe the assets: each answer ends on its own (`finish_reason` `stop`), the image answers agree across the two model families on the asset's content (a row from 0 to 14 with the cells 0 through 6 marked in blue), and the four video answers describe a static colored pattern, what a seeded random generator produces.

The gemma rows are not descriptions. On both postures the image answer and the video answer are
byte-identical (288 and 1,188 prompt tokens for the two requests, two different
assets), and the two postures' answers are the same text; each is 128 completion tokens to the bound (`finish_reason` `length`): one unit
of 9 characters (`thought`, a line break, the code point U+12000) repeated from the first token under
greedy decoding. The request sets `enable_thinking` false (the template's own default,
`examples/tool_chat_template_gemma4.jinja:180`), and the template ends the generation
prompt with `<|turn>model\n<|channel>thought\n<channel|>` (lines 378 to 382): the answer
repeats the channel's name from the prompt's empty thought block. That is the format of
the instruction-tuned
checkpoint the recipe at the tag serves with it (`recipes/models/Google/gemma-4-31B-it.yaml`,
marked verified on this card, `arc_pro_b70`; upstream's test suite runs the family's multimodal
lanes on the `-it` checkpoints). That checkpoint is on the hardware host too
(`/models/gemma4-31b-it`, the fork's reference for the base one; the host-model census in
this bank), but this leg's postures serve the base checkpoint (D-20), which ships no chat
template; its weights differ from the `-it` release's at every sampled window, and under
this format it echoes the channel's name and loops. That two
different assets draw the same text says the asset is not what drives the loop (a text-only
request under the same template, the direct control, is not in the battery). The lane proves
the path on gemma (both assets accepted, embedded and generated); a description is the
instruction-tuned checkpoint's to give. The owner's decision of 2026-12-20 (D-23) keeps the
base checkpoint as the fork's target and records this lane as the path proof.

## The memory plan at boot (leg 4)

| Posture | Boot (s) | Weights per card | Graph capture | Available KV cache | Window | KV cache | Engine init | Device used after boot (MiB) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| qwen3.8-27b-fp8_tp2_published | 162 | 15.01 GiB | none | 8.79 GiB | 254,592 (`auto` from 262,144; 8.76 GiB) | 255,377 tokens, 254,592 per request (1.00x) | 55.67 s | 28562.484375, 27926.49609375 |
| qwen3.8-27b-fp8_tp2_target | 223 | 15.01 GiB | 25 s, 2.50 GiB; 25 s, 2.52 GiB; 23 s, 1.69 GiB; 23 s, 1.70 GiB | 6.54 GiB | 262144 | 362,968 tokens, 262,144 per request (1.38x) | 118.46 s | 30094.08984375, 29601.64453125 |
| qwen4-35b-a3b-fp8_tp2_published | 304 | 18.59 GiB | 76 s, 1.17 GiB; 76 s, 1.18 GiB; 47 s, 0.42 GiB | 4.0 GiB | 378,624 (`auto` from 1,048,576; 3.98 GiB) | 379,672 tokens, 378,624 per request (1.00x) | 189.36 s | 29074.2421875, 28528.8984375 |
| qwen4-35b-a3b-fp8_tp2_target | 379 | 19.06 GiB | 107 s, 1.83 GiB; 107 s, 1.84 GiB; 53 s, 1.08 GiB | 4.78 GiB | 750,720 (`auto` from 1,048,576; 4.76 GiB) | 752,748 tokens, 750,720 per request (1.00x) | 247.96 s | 30729.89453125, 30179.7578125 |
| gemma-4-31b_tp2_published | 162 | 16.47 GiB | none | 6.66 GiB | 5120 | 15,693 tokens, 5,120 per request (3.07x) | 55.41 s | 28774.34765625, 28584.96484375 |
| gemma-4-31b_tp2_target | 162 | 16.47 GiB | none | 6.66 GiB | 174,208 (`auto` from 262,144; 6.66 GiB) | 174,271 tokens, 174,208 per request (1.00x) | 55.12 s | 28772.34375, 28583.03125 |

Boot is docker run to the first successful identity read. The columns are
the engine's own log lines: the weights at
`vllm/v1/worker/gpu/model_runner.py:472`, the graph captures at `:1295`, the
available KV cache at `vllm/v1/worker/gpu_worker.py:905`, the auto fit at
`vllm/v1/core/kv_cache_planning.py:1256`, the cache size at
`vllm/v1/core/kv_cache_utils.py:1200`, the engine init at
`vllm/v1/engine/core.py:440`; the device read is the runner's
`xpu-smi --query-gpu` after boot.

## The baseline

| Posture | Boot a (s) | Boot b (s) | Solo (tok/s) | Aggregate (tok/s) | Prefill 8K (tok/s) | Prefill 32K (tok/s) |
| --- | --- | --- | --- | --- | --- | --- |
| qwen3.8-27b-fp8_tp2_published | 162 | 157 | 27.724 | 84.7225 | 2209.04 | 2581.77 |
| qwen3.8-27b-fp8_tp2_target | 223 | 222 | 83.962 | 227.983 | 2162.4 | 2314.51 |
| qwen4-35b-a3b-fp8_tp2_published | 304 | 309 | 72.256 | 223.991 | 5446.64 | 6339.03 |
| qwen4-35b-a3b-fp8_tp2_target | 379 | 379 | 138.628 | 328.905 | 4917.15 | 5328.53 |
| gemma-4-31b_tp2_published | 162 | 162 | 10.384 | 41.085 | — | — |
| gemma-4-31b_tp2_target | 162 | 162 | 9.987 | 40.28 | 2205.32 | 1655.18 |

Leg 3's measured cells beside leg 4's (the same image, the same host, a
fresh boot each):

| Posture | Cell | Leg 3 | Leg 4 | Delta |
| --- | --- | --- | --- | --- |
| qwen4-35b-a3b-fp8_tp2_published | solo | 72.214 | 72.256 | +0% |
| qwen4-35b-a3b-fp8_tp2_published | agg | 224.387 | 223.991 | -0% |
| qwen4-35b-a3b-fp8_tp2_published | prefill8k | 5451.9 | 5446.64 | -0% |
| qwen4-35b-a3b-fp8_tp2_published | prefill32k | 6345.87 | 6339.03 | -0% |
| qwen4-35b-a3b-fp8_tp2_target | solo | 138.618 | 138.628 | +0% |
| qwen4-35b-a3b-fp8_tp2_target | agg | 331.588 | 328.905 | -1% |
| qwen4-35b-a3b-fp8_tp2_target | prefill8k | 4916.47 | 4917.15 | +0% |
| qwen4-35b-a3b-fp8_tp2_target | prefill32k | 5327.52 | 5328.53 | +0% |
| gemma-4-31b_tp2_published | solo | 10.3515 | 10.384 | +0% |
| gemma-4-31b_tp2_published | agg | 40.855 | 41.085 | +1% |
| gemma-4-31b_tp2_target | solo | 10.291 | 9.987 | -3% |
| gemma-4-31b_tp2_target | agg | 40.0045 | 40.28 | +1% |
| gemma-4-31b_tp2_target | prefill8k | 2205.25 | 2205.32 | +0% |
| gemma-4-31b_tp2_target | prefill32k | 1655.03 | 1655.18 | +0% |

The target posture against the published one, per model (leg 4; every cell
both postures measured):

| Model | Solo: target against published | Aggregate | Prefill 8K | Prefill 32K |
| --- | --- | --- | --- | --- |
| Qwen3.8-27B-FP8 | 83.962 against 27.724 (+203%) | 227.983 against 84.7225 (+169%) | 2162.4 against 2209.04 (-2%) | 2314.51 against 2581.77 (-10%) |
| Qwen4-35B-A3B-FP8 | 138.628 against 72.256 (+92%) | 328.905 against 223.991 (+47%) | 4917.15 against 5446.64 (-10%) | 5328.53 against 6339.03 (-16%) |
| gemma-4-31B | 9.987 against 10.384 (-4%) | 40.28 against 41.085 (-2%) | — | — |

## The twin

The battery runner's whole-runner twin, run 23 and 24 excepted (the next
runner change's, in its own bank). The numbering is the battery's own
series; the build spike's runs are its own.

| Run | Bytes | Arms | Tally |
| --- | --- | --- | --- |
| 1 | 33122 | 51 | `TWIN: 10 ok, 52 failed` |
| 2 | 31215 | 52 | `TWIN: 17 ok, 47 failed` |
| 3 | 114607 | 36 | `== NEG_TOOLCHAIN: the toolchain listing fails` |
| 4 | 2224 | 28 | `== NEG_NONTEXT_VIDEO: the video request is refused` |
| 5 | 4459 | 52 | `TWIN: 64 ok, 0 failed` |
| 6 | 4459 | 52 | `TWIN: 64 ok, 0 failed` |
| 7 | 4459 | 52 | `TWIN: 64 ok, 0 failed` |
| 8 | 4459 | 52 | `TWIN: 64 ok, 0 failed` |
| 9 | 29349 | 53 | `TWIN: 12 ok, 55 failed` |
| 10 | 29349 | 53 | `TWIN: 12 ok, 55 failed` |
| 11 | 4589 | 53 | `TWIN: 67 ok, 0 failed` |
| 12 | 4589 | 53 | `TWIN: 67 ok, 0 failed` |
| 13 | 4641 | 53 | `TWIN: 69 ok, 0 failed` |
| 14 | 4641 | 53 | `TWIN: 69 ok, 0 failed` |
| 15 | 57 | 1 | `== POS_GREEN: the whole runner, clean` |
| 16 | 57 | 1 | `== POS_GREEN: the whole runner, clean` |
| 17 | 2113 | 27 | `== NEG_THINKING_EMPTY: the thinking face answers empty` |
| 18 | 2214 | 28 | `== NEG_NONTEXT_IMAGE: the image request is refused; the server's reason kept` |
| 19 | 18380 | 58 | `TWIN: 76 ok, 3 failed` |
| 20 | 18380 | 58 | `TWIN: 76 ok, 3 failed` |
| 21 | 5313 | 58 | `TWIN: 79 ok, 0 failed` |
| 22 | 5313 | 58 | `TWIN: 79 ok, 0 failed` |

The byte counts are the banked files'. Runs 1, 2, 3, 9 and 10 carry the local scratch path mask (the redaction note's table); the originals were longer by the occurrences' count of 29 bytes.

## Evidence layout

| Directory | Content |
| --- | --- |
| `leg1-refused/`, `leg2-refused/` | each refused leg's directory as the runner wrote it (the preflight files, `runner_sha256.txt`) and the leg's log |
| `leg3/`, `leg4/` | each measurement leg's directory as the runner wrote it (timeline.txt; the per-posture directories with posture.txt, boot `a` (serve.log, the identity, the device reads, the battery's requests, responses and `SHA256RESPONSES`, the non-text requests and responses) and boot `b` (serve.log, the benchmark's per-run commands, logs and results, rates.txt, means.txt); preflight/ with the toolchain listing, the device list, the checkpoints' census and the non-text assets; quiesce.log, reference_stop.log, close/ with the restore log), and the leg's log |
| `twin/` | the battery twin's outputs of runs 1 to 22 (the red and stopped runs included: the authoring record) |

`SHA256SUMS` covers every file of the bank except itself.
`results/REDACTION-2026-12-20-p0-stock-baseline.md` records the masks.
