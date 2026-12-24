# P2 / XP-21: the UVA kernel-copy patch, off and on (2026-12-24)

Three fresh-boot legs of the target posture on one image, the knob off,
on, and off again. The patch is output-preserving on the text battery and
rate-neutral within this battery's measured noise; the stock P2 gate is met
on every leg; the non-text answers differ across boots on identical engine
bytes with the knob off, so the off/on difference on that lane is a fact of
the image, not of the patch. The leg table, the rates, the output compare,
and the landing shape are below.

## Scope

- Patch: XP-21, `VLLM_XPU_UVA_KERNEL_COPY` (default `0`): the five per-step
  host-to-device copies issued as Triton kernel launches over UVA views
  (`vllm/v1/worker/gpu/model_runner.py`, `buffer_utils.py`,
  `spec_decode/speculator.py`). The patch document is
  `docs/xpu/patches/21-uva-kernel-copy.md` (the fork's governance set, local).
- Image: `vllm-xpu:v0.36.0rc1-776a7671`, digest
  `sha256:6c70b4e47b6d8099401e8ee15c2c6581cdc8ba7a9ae3f1f17b68f3855c19993f`,
  built from the branch commit `776a76718b` (the product commit
  `88f153344e` plus the envs import fix `776a76718b`). Version string on
  every leg: `v0.36.0rc2.dev46+g776a76718`.
- Posture: `qwen3.8-27b-fp8_tp2_target`, no reference container (D-27):
  `--tensor-parallel-size 2 --kv-cache-dtype fp8 --speculative-config
  {"method":"mtp","num_speculative_tokens":3} --mm-encoder-tp-mode data`,
  `VLLM_USE_RUST_FRONTEND=1`. Every boot: `cudagraph_mode=FULL_AND_PIECEWISE`,
  `use_breakable_cudagraph=True`.
- Runner: `tools/vllm-xpu/run_battery.sh`, sha256
  `5d9b7802a27089616e138967f0dc8aecde7cdacd3082f83725148d96d3b8e540` on all
  three legs (each leg tree carries the runner's sha256 record, the first
  at `results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/runner_sha256.txt`;
  the same bytes as the branch head `91712638d3`).
- The knob state is proven by the `docker run` line of each boot
  (`<posture>/docker_run.txt`): the on leg carries
  `--env VLLM_XPU_UVA_KERNEL_COPY=1` on all three boots, the two off legs
  carry none. No log line prints the knob.

## Legs

| leg | knob | started (UTC) | closed (UTC) | boots a / c / b (s) | runner summary |
| --- | --- | --- | --- | --- | --- |
| `xp21-off-1` | off | 2026-12-23 21:30:44 | 21:52:02 | 227 / 223 / 223 | ok=26 fail=1 |
| `xp21-on-1` | on | 2026-12-23 22:00:16 | 22:21:27 | 222 / 222 / 223 | ok=26 fail=1 |
| `xp21-off-2` | off | 2026-12-23 22:47:35 | 23:08:48 | 223 / 222 / 223 | ok=26 fail=1 |

The one red of every leg is the same line,
`GUIDED_COMPACT_qwen3.8-27b-fp8_tp2_target-c: FAIL bad_answer {"verdict":
"yes", "tone": "casual"}` on `backend=xgrammar disable_any_whitespace=True`:
the stock bank's known compact-grammar red, reproduced on all three boots
and not touched by this patch. Every other gate is green on every leg, in
the same shape: preflight (bench client, non-text assets, two devices, no
reference, model present), the quiesce before each boot, `OUTPUT_BATTERY
n_ok=17`, `NONTEXT n_ok=2 loop=0,0 same=0`, `POSTURE_FLAGS`,
`ENGINE_CONFIG`, `STRUCTURED_OUTPUTS`, the guided lanes JSON / REGEX /
CHOICE, `RATES n_ok=8`, `KERNEL_EVENTS_OK window=0 before=36 after=36
reboot=0`, `QUIESCE_CLOSE_OK`, `CHAIN_STOPPED_OK device=free`. Each leg's timeline record carries the
stamps (the first leg's is
`results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/timeline.txt`); the stock
bank's boot times on its image were 223 s and 222 s (its runner had no
posture c).

## Rates

Four lanes, two runs each (`b/bench/`), seeds 20261221; the means are the
runner's `RATE_` lines. The stock column is the stock bank
(`results/2026-12-20-p0-stock-baseline/leg4`), the same posture on the
stock image with an earlier runner.

| lane (tok/s, mean of 2) | stock | off-1 | on-1 | off-2 |
| --- | --- | --- | --- | --- |
| solo decode (in 64, out 200, conc 1) | 83.962 | 83.8015 | 85.5245 | 83.799 |
| aggregate (4 prompts, out 256, conc 4) | 227.983 | 226.817 | 231.597 | 221.74 |
| prefill 8K (in 8192, out 4) | 2162.4 | 2165.78 | 2160.28 | 2161.8 |
| prefill 32K (in 32768, out 4) | 2314.51 | 2307.03 | 2312.43 | 2310.74 |

Per-run output throughput of the two decode lanes (tok/s, the bench logs'
own `Output token throughput` line): solo stock 78.49 / 88.01, off-1 78.29 /
87.90, on-1 81.67 / 87.92, off-2 78.26 / 87.92; aggregate stock 225.31 /
230.66, off-1 206.17 / 247.47, on-1 232.91 / 230.28, off-2 202.47 / 241.01.
The prefill lanes' own throughput lines print 1.02 / 1.03 and 0.28: four
output tokens over the request latency, not a rate; only the runner's
means are cited for them.

**Verdict on rates.** On-1 sits 2.1 % above off-1 on both decode lanes, but
the two off legs differ from each other by 2.3 % on the aggregate lane
(226.817 against 221.74) and a single leg's two runs spread 202 to 247 on
the same engine bytes. A two-run battery resolves nothing at the 2 % level:
the patch is rate-neutral within the measured noise, with no lane below the
stock reference by more than that noise. The gate lines of P2 hold on every
leg: boot at or below the stock baseline within its own spread (stock 223 /
222 s; on-1 222 / 222 / 223 s and off-2 223 / 222 / 223 s on this image;
off-1's first boot 227 s is the knob off, 4 s over stock, and its next two
are 223 s), decode single above 34.36, prefill 8K above 1939.7 and 32K
above 1867.0, no lane more than 5 % below the better reference. The patch's
reason to exist is the measured mechanism (the P2.2 trace and the P2.2b
probe: a copy command that touches host memory drains the device queue on
XPU, a kernel launch over the same memory returns), not a throughput gain
this battery can see.

## Output equivalence

**Text battery, four boots, two images.**
`results/2026-12-24-p2-uva-kernel-copy/compare/fourway-compare.txt`
compares the 17 responses (8 greedy, 8 seeded-sampled, 1 thinking) of every
leg on `choices[0].message.content`, `finish_reason`, and
`usage.completion_tokens`. The request bodies of off-1, on-1 and off-2 are
byte-identical on all 17. The 9 greedy and thinking answers are identical
on all four boots (stock included), with the same token counts and finish
reasons; the 17 contents are identical off-1 = on-1 = off-2 (17 / 17,
seeded sampling with MTP on included). The text path is deterministic across
boots and the patch does not change it.

**The whole-file hash is not a compare.** `battery/SHA256RESPONSES`
(`run_battery()`, line 581) hashes whole response files; every response
carries the per-run `id` (`chatcmpl-<random>`), `created`, and
`system_fingerprint`, so the lists differ on all 17 lines between any two
boots (`results/2026-12-24-p2-uva-kernel-copy/compare/content-compare.txt`:
the only differing top-level keys on content-identical files are exactly
`created,id,system_fingerprint`). The compare above is the valid one.

**The stock sampled faces.** Four of the eight sampled answers differ
between the stock bank and the fork (prompts 02, 04, 06, 07) and the request
bodies of all eight differ: the stock bank's runner (`acc64dcf…`, commit
`09a0b4c40d`) sent `temperature 1.0, top_p 0.95, top_k 20`; the cards'
recipe (0.7 / 0.80 / 20, presence penalty 1.5) arrived with the next runner
commit (`ac604ae125`). Same seed, a different distribution: not comparable
by construction. The stock reference for the sampled faces is the recipe the
posture declares today.

**Non-text lane, three boots, one image.** The image and video requests are
byte-identical across the three legs (request md5 `36e8a218…` and
`1560c68a…`; the assets' sha256 in each leg's preflight record, the first
at `results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/preflight/nontext_assets_sha256.txt`),
greedy (`temperature 0`, `enable_thinking false`), and the answers differ:

| face | off-1 | on-1 | off-2 |
| --- | --- | --- | --- |
| image (chars / tokens) | 225 / 52 | 182 / 44 | 181 / 43 |
| video (chars / tokens) | 143 / 28 | 143 / 28 | 138 / 27 |

The image answer takes three different continuations, each a correct
description of the same number line (the first divergence after "0 to 14":
a comma, or the clause ", indicating a range or count of seven items"); the
video answer of off-2 differs from the off-1 = on-1 answer at the last
clause. Off-1 and off-2 are the same engine bytes with the knob off, so the
vision path of this image is not deterministic across boots, and the off/on
difference on this lane is not the patch's. From the serve logs the path is
`visual.blocks.[0-26].attn.attn` on `FLASH_ATTN` with unquantized bf16
linears, the encoder run through the encoder cache (`encoder_cache_size`
16384) under `--mm-encoder-tp-mode data`; which kernel carries the
run-to-run variation is not proven here, and the text path's stability
across the same boots bounds it to the encoder. The non-text lane's gate is
a shape verdict (no loop, two different answers, a description), green on
every boot; a byte compare is not a gate for that lane, and the certificate
(P10) must not claim one.

## Landing shape

The branch lands on `main` by fast-forward with three product commits kept.
The patch is `88f153344e [Perf][XPU] Copy per-step inputs to the device
with kernel launches` and `776a76718b [Bugfix][XPU] Use the upstream envs
module import`; the second is the image's own source commit (the bank's
provenance), and both are pushed on the two remotes. The third is a
series-class entry the bank itself needs, `[CI][XPU] Exclude the fork's
banked model outputs from the spell check`: the `typos` hook read the bench
answers' non-English words (`concreti`, `Fortaleza`, `bauen`) and a battery
response's random hex id as misspellings, the class upstream
excludes its own fixtures for, so four `results/**` entries join the
directives entry in `pyproject.toml`. It is tooling configuration, a table
only the spell-checker reads: the image and every leg above stand on
`776a76718b` unchanged. The series tool's no-mixed-commit rule is checked
by `patch_series.sh verify` over the product commits. This is a reading of
the workflow's squash clause (a branch of several commits is squashed
first) that the owner may overrule.

## Evidence

- `xp21-off-1/`, `xp21-on-1/`, `xp21-off-2/`: each leg's tree as fetched,
  155 of the 157 files its host manifest lists for the leg (the two kernel
  rings are not banked, below), the runner's sha256 record and the timeline
  among them (the first leg's:
  `results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/runner_sha256.txt`,
  `results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/timeline.txt`; the same
  two names in every leg), `preflight/`, `a/` (boot, battery, non-text,
  census), `c/` (guided), `b/` (bench), `close/`; the three leg logs at
  the root.
- `host-manifest-<leg>.md5`: the host's md5 list per leg (158 lines, the
  log included); `md5sum -c` gives 153 OK after the redaction (the three
  serve logs of each leg are the masked files, and two files are not banked,
  `results/2026-12-24-p2-uva-kernel-copy/compare/raw-serve-log-md5.txt`
  holds their raw digests).
- Not banked, with the cause: each leg's whole kernel ring
  (`dmesg_before` and `dmesg_after`, about 8,150 lines each). The ring names
  docker's interfaces by random hex, and the hook set's spell-checker reads
  the letter runs between the digits as misspellings; the hook set allows one
  exclusion entry, so a whole ring is not bankable. The kernel evidence is the
  stamped window
  (`results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/close/kernel_events.txt`,
  empty: no event in the window), and the
  rings' digests stay in the host manifest, the host's leg directory the
  record; the runner derive owes the window-only write.
- `results/2026-12-24-p2-uva-kernel-copy/compare/SHA256RESPONSES.{stock,off,on}`:
  the three whole-file lists the compare started from;
  `results/2026-12-24-p2-uva-kernel-copy/compare/content-compare.txt` and
  `results/2026-12-24-p2-uva-kernel-copy/compare/fourway-compare.txt`: the
  content compares.
- Redaction: `results/REDACTION-2026-12-24-p2-uva-kernel-copy.md`.
- `SHA256SUMS`: every file of this directory except itself.

## Follow-ups (not gates)

- The runner gains a face selector, in-boot repeats of the non-text and
  greedy faces, and a content-hash file, so a determinism or equivalence
  claim is proven inside one leg and a rate question runs posture b only
  (D-35). Landed through the whole-runner twin before its first use.
- The vision path's run-to-run variation is a fact to carry into P10's
  non-text lane and into any future "greedy byte-identical" claim.
- The certificate's stock sampled reference is the stock image re-run with
  the current runner when a sampled compare is ever needed.
