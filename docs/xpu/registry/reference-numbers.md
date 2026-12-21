# Reference numbers

Measured numbers from the predecessor project that the fork uses as bars
until it has banks of its own. Every number names its source leg and its
conditions, and none of them was measured against this fork's base tag: the
stock baseline at the frozen tag (P0.3), in its own section below,
supersedes them as the first comparison, and the predecessor's numbers
stay the second.

The predecessor is a read-only donor; its banks are cited by leg, never
copied into this repository.

## The stock baseline at the tag (P0.3)

Conditions: the stock image `vllm-xpu:v0.36.0rc1-0a987f57` (upstream `v0.36.0rc1`, built by
`docker/Dockerfile.xpu`) on two Intel Arc Pro B70, TP2, token-true rates,
mean of two runs on fresh boots; the image's own `vllm bench serve` client
at the tag. Cells: solo, two requests one at a time, 64 in and 200 out;
aggregate, four at once, 64 in and 256 out; prefill at 8,192 and 32,768
tokens in, four out. The second measurement leg
(`RUNNER_SUMMARY ok=72 fail=1`), 2026-12-20; the bank is
[results/2026-12-20-p0-stock-baseline](../../../results/2026-12-20-p0-stock-baseline/VERDICT.md),
the postures' full arguments its `posture.txt` files.

| Posture | Boot a (s) | Boot b (s) | Solo (tok/s) | Aggregate (tok/s) | Prefill 8K (tok/s) | Prefill 32K (tok/s) |
| ------- | ---------- | ---------- | ----------- | ----------------- | ------------------ | ------------------- |
| qwen3.8-27b-fp8_tp2_published | 162 | 157 | 27.724 | 84.7225 | 2209.04 | 2581.77 |
| qwen3.8-27b-fp8_tp2_target | 223 | 222 | 83.962 | 227.983 | 2162.4 | 2314.51 |
| qwen4-35b-a3b-fp8_tp2_published | 304 | 309 | 72.256 | 223.991 | 5446.64 | 6339.03 |
| qwen4-35b-a3b-fp8_tp2_target | 379 | 379 | 138.628 | 328.905 | 4917.15 | 5328.53 |
| gemma-4-31b_tp2_published | 162 | 162 | 10.384 | 41.085 | — | — |
| gemma-4-31b_tp2_target | 162 | 162 | 9.987 | 40.28 | 2205.32 | 1655.18 |

- gemma-4-31b_tp2_published: the prefill 8K and 32K cells are refused by the posture's window (5,120 tokens, the recipe's own); the lane is red with that cause in the bank.

The fork's target posture per model is the FP8 checkpoint with
`--kv-cache-dtype fp8`: MTP with three draft tokens on the two Qwen models;
gemma-4-31B runs without speculation, because the base checkpoint carries no
draft head and the recipe drafts with the external -it-assistant checkpoint
at four tokens, not the plan's three (the runner's posture header). These
numbers are the first comparison for every later phase; the predecessor's
bars below stay the second.

## The same-host comparison of 2026-12-11 (leg r417)

Conditions: two Intel Arc Pro B70, TP2, `Qwen/Qwen3.8-27B-FP8`,
`--max-model-len 262144 --gpu-memory-utilization 0.8 --max-num-batched-tokens 8192
--max-num-seqs 64`, `--kv-cache-dtype fp8_e4m3`, token-true rates, mean of
two runs. Stacks: upstream v0.35.0 stock and the predecessor's certified
image on the v0.30.0 core.

| Cell | Stack | Weights | Speculation | Single request (tok/s) | 4 x 256 aggregate (tok/s) |
| ---- | ----- | ------- | ----------- | --------------------- | ------------------------ |
| U0 | upstream v0.35.0 | bf16 | none | 20.44 | 78.15 |
| UF | upstream v0.35.0 | float16 | none | 20.62 | 78.75 |
| F0 | predecessor | float16 | off | 34.36 | 125.30 |
| F3 | predecessor | float16 | MTP, 3 draft tokens | 84.56 | 280.23 |

- Decode step 29.5 ms (predecessor) against 48.9 ms (upstream).
- Prefill 8K prompt 1939.7 against 1410.3 tok/s; 32K prompt 1867.0 against
  1325.3 tok/s.
- Upstream wins only boot time (about 195 s against about 630 s; 336 s of the
  predecessor's boot was an attention-tune warmup re-paid at every boot) and
  time to first token under concurrent long prefill with MTP on (8K prompt x 4:
  1595 against 2744 ms; the predecessor without speculation 1570 ms).
- KV pool: upstream without a draft 6.02 GiB (372,759 tokens); predecessor
  without speculation 7.73 GiB (495,794); with MTP 6.8 GiB (398,363);
  upstream with the draft weights loaded 3.17 to 3.2 GiB, under the 4.72 GiB
  the draft needs, so MTP at these flags failed to boot on upstream; the
  draft cost 2.85 GiB on upstream against 0.93 GiB on the predecessor.
- The raw greedy probe was byte-identical in all four cells.

Not measured: upstream v0.36.0, per-lever attribution (no ablation legs),
the other two models on either stack, and the cause of upstream's draft
memory cost. Each of these is a phase item in
[plan/phases.md](../plan/phases.md).

## The predecessor's certified state

The predecessor's last certificate (`rel/v0.30.0-b70-cert32`) validated three
models on the v0.30.0 core with these lanes: boot, serve, the output battery,
the MX quantization lanes, the FP8 KV cache, MTP, the LMCache seats in the
FP8 posture, and non-text serving. Its oracle bars for the MX lanes and the
output batteries live in its banks; the phase that needs a bar locates the
bank by its verdict file, records the bank's checksum, and re-derives the bar
from the banked bytes rather than from this page.

## The predecessor's measured structural findings

Findings the fork inherits as facts to re-verify at its base tag, with the
phase that re-verifies each:

| Finding | Phase |
| ------- | ----- |
| The LMCache pool in the dense posture fills to a quarter of its budget and never evicts: a missed shared prefix shorter than the first captured mamba boundary is a structural miss, not CPU-pool pressure | P6 |
| The external prefix-cache hit rate reported as zero in earlier legs was a filter artifact: the meter line carries the native and the external rate together | P6 |
| The first module creation of a tuned attention kernel inside a booted engine wedges both TP ranks unless the warmup is serialized at boot | P3 |
| The stock 2D prefill launch configuration ran at about 0.3% of the achievable matmul peak; a five-to-one mix of head-512 and head-256 prefill burned about 20 minutes per 32K-token face | P3 |
| The oneCCL allreduce of 20 MiB or more hangs on multiple Battlemage cards; TP2 ring is immune | P0.2 |
