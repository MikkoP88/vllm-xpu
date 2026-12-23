# P0.4 gemma reference posture: the instruction-tuned checkpoint describes; the base checkpoint's loop is the request form's

The owner's directive of 2026-12-20 (D-23) keeps the base checkpoint
`google/gemma-4-31B` as the target and names the recipe's own
instruction-tuned checkpoint, `google/gemma-4-31B-it`, as the reference
measurement: the posture upstream publishes for it — the XPU recipe's
serve line, its two gemma4 parsers and the tag's tool chat template —
measured once on the stock image beside the two base postures, and the
non-text lane given a text-only control on all three: the lane's own
prompt with no asset, through the same template and the same thinking
switch. The phase gate (the plan's P0.4): the `-it` posture's non-text
answers are descriptions, and the base postures' controls are recorded
with their cause.

## Verdict

PASS on the gate. On the `-it` posture the image and the video answers
are descriptions — two different texts, neither a loop, each ended by the
model's stop token (38 and 16 tokens) — and the
text-only control is a sentence (23 tokens). On both base postures the
lane's answers loop to the 128-token cap, [the stock-baseline
bank](../2026-12-20-p0-stock-baseline/VERDICT.md)'s record unchanged, and
the control loops with them in the same shape: the loop is the request
form's — the template's tail on the base checkpoint — never the asset's.
The vision path is proven on every posture: both assets are accepted and
embedded, at the same prompt lengths on all three (288 tokens for the image, 1188 for the video, 21 for the control).
The leg closed `RUNNER_SUMMARY ok=62 fail=3`: the two reds of the published gemma prefill
cells — both published postures carry the recipe's 5,120-token window, by
design — and a third, the close's: the reference engine's restore stalled
twice and the leg recorded `REFERENCE_RESTORED: FAIL rc=1 id=none`. That
red is neither the gate's nor the lane's — every posture's cells were
complete before the close began — but it is the leg's: the incumbent was
down at the close. Its cause, the fork-owned census defect it exposed and
the remedy are recorded in the close section.

## The leg

| Preflight (UTC) | Commit | Runner sha256 | Twin before it | Result | The red |
| --- | --- | --- | --- | --- | --- |
| 2026-12-21T09:55:18Z | `58fc10ca7b` | `967c2fa672ca` | runs 29 and 30 (TWIN: 101 ok, 0 failed) | `RUNNER_SUMMARY ok=62 fail=3` | 2 × the published gemma prefill cells (both published postures, by design); the close's restore |

The three postures named in `VLLM_TEST_XPU_POSTURES`, the whole battery on the
committed runner: the preflight at 2026-12-21T09:55:18Z, the reference engine stopped at
2026-12-21T09:57:20Z for the leg, and its restore begun at the close
(QUIESCE_CLOSE_OK, then `REFERENCE_RESTORED: FAIL rc=1 id=none`),
9 boots — per posture `a` the identity, the output battery and the non-text
lane with its control, `b` the four rate lanes, `c` the guided lane — from the
first `docker run` at 2026-12-21T09:58:22Z to the close at 2026-12-21T11:31:28Z,
1 h 36 min 10 s in all. The fetched tree is 436 files
and its log, every digest verified against the host's manifest (437 lines)
at the fetch.

| Posture | Checkpoint | `a`: docker run → booted → non-text done → stopped | `a` boot (s) | `b` boot (s) | `c` boot (s) |
| --- | --- | --- | --- | --- | --- |
| Gemma 4, published (`gemma-4-31b_tp2_published`) | `google/gemma-4-31B` (`/models/gemma4-31b`) | 09:58 → 10:01 → 10:05 → 10:05 | 162 | 162 | 162 |
| Gemma 4, target (`gemma-4-31b_tp2_target`) | `google/gemma-4-31B` (`/models/gemma4-31b`) | 10:20 → 10:23 → 10:27 → 10:27 | 162 | 162 | 162 |
| Gemma 4 -it, published (`gemma-4-31b-it_tp2_published`) | `google/gemma-4-31B-it` (`/models/gemma4-31b-it`) | 10:44 → 10:48 → 10:49 → 10:49 | 187 | 162 | 162 |

## The non-text lane, posture by posture

One request per asset through the chat endpoint with the template's
thinking switch off, temperature 0, at most 128 tokens; the answer's
shape is the runner's `answer_shape` (the shortest period of the text and
whether it repeats; [the stock-baseline bank](../2026-12-20-p0-stock-baseline/VERDICT.md)).
The control is the same request with the asset's part removed.

| Posture | The lane's verdict line | Image answer | Video answer | The control (text only) |
| --- | --- | --- | --- | --- |
| Gemma 4, published | `NONTEXT_gemma-4-31b_tp2_published-a_OK n_ok=2 loop=1,1 same=1` — a loop on both; the path proven | `chars=385 period=9 loop=1 tokens=128 finish=length` | `chars=385 period=9 loop=1 tokens=128 finish=length` | `chars=553 period=13 loop=1 tokens=128 finish=length` |
| Gemma 4, target | `NONTEXT_gemma-4-31b_tp2_target-a_OK n_ok=2 loop=1,1 same=1` — a loop on both; the path proven | `chars=385 period=9 loop=1 tokens=128 finish=length` | `chars=385 period=9 loop=1 tokens=128 finish=length` | `chars=553 period=13 loop=1 tokens=128 finish=length` |
| Gemma 4 -it, published | `NONTEXT_gemma-4-31b-it_tp2_published-a_OK n_ok=2 loop=0,0 same=0` — two descriptions | `chars=135 period=135 loop=0 tokens=38 finish=stop` | `chars=86 period=86 loop=0 tokens=16 finish=stop` | `chars=100 period=100 loop=0 tokens=23 finish=stop` |

The `-it` posture's three answers, complete:

- The image: "A horizontal row of fifteen numbered boxes from 0 to 14, with boxes 0 through 6 shaded in light blue and boxes 7 through 14 left white."
- The video: "The image consists of a series of frames showing multicolored static or digital noise."
- The control: "Please provide an image or a description of a scene, and I will describe it for you in one sentence."

The base postures' answers all begin the same way — the channel's name
the prompt opens, then one token repeated to the cap:

- Gemma 4, published: image `thought\n𒀀thought\n𒀀thought\n𒀀tho…`, video `thought\n𒀀thought\n𒀀thought\n𒀀tho…`, control `thought\nhmannthought\nhmannthou…`.
- Gemma 4, target: image `thought\n𒀀thought\n𒀀thought\n𒀀tho…`, video `thought\n𒀀thought\n𒀀thought\n𒀀tho…`, control `thought\nhmannthought\nhmannthou…`.

## The control and its cause

The template's generation prompt, at the tag (`examples/tool_chat_template_gemma4.jinja`), ends
`{{- '<|turn>model\n' -}}` and, with thinking off, `{{- '<|channel>thought\n<channel|>' -}}`
(lines 380 and 382): the thought channel is opened and closed empty, and
the model continues. The base checkpoint continues it with `thought` and
a repeated token — on an image, on a video, and on no asset at all; the
control's loop is the proof that the asset neither causes nor cures it.
The `-it` checkpoint, the same template and the same request, answers the
two assets with two descriptions and the control with a request for an
image. The checkpoint is the difference, which is D-23's own reading: the
base checkpoint is the target, this posture is the reference.

The request form is the runner's own bytes at this leg's commit
(`tools/vllm-xpu/run_battery.sh` at `58fc10ca7b`): the asset request at line 617 and the
control at line 601, both `max_tokens: 128, temperature: 0,
`chat_template_kwargs: {enable_thinking: false}`; the shape arithmetic at
line 591, recomputed by this verdict's generator from every
recorded response and found equal to every recorded shape.

## The rates on this leg's `b` boots

The battery's four rate lanes ran on every posture (tokens per second, the
mean of two runs; the cells' definitions are
[the stock-baseline bank](../2026-12-20-p0-stock-baseline/VERDICT.md)'s):

| Posture | solo | aggregate | prefill 8K | prefill 32K |
| --- | --- | --- | --- | --- |
| Gemma 4, published | 10.371 | 41.14 | na (runs 0) | na (runs 0) |
| Gemma 4, target | 10.3675 | 40.9015 | 2205.69 | 1655.16 |
| Gemma 4 -it, published | 10.3845 | 40.828 | na (runs 0) | na (runs 0) |

The two reds are the recipe's window, by design on both published
postures — the stock-baseline bank's cell unchanged on the base one, and
the same serve line's on the `-it` one:

- `RATES_gemma-4-31b_tp2_published-b: FAIL n_ok=4 of 8 first=prefill8k_run1 completed=0 failed=2 rate=na err=Bad Request max_model_len=5120 input_len=8192`
- `RATES_gemma-4-31b-it_tp2_published-b: FAIL n_ok=4 of 8 first=prefill8k_run1 completed=0 failed=2 rate=na err=Bad Request max_model_len=5120 input_len=8192`

`--max-model-len 5120` is in both postures' arguments, and the 8K and 32K
prefill prompts are refused before generation (`Bad Request`). Their solo
and aggregate cells ran green; the target posture's four cells all ran.

## The guided cells on the gemma postures

| Posture | Parsers configured | Frontend | JSON | Compact | Regex | Choice |
| --- | --- | --- | --- | --- | --- | --- |
| Gemma 4, published | none | python (forced) | green | green | green | green |
| Gemma 4, target | none | python (forced) | green | green | green | green |
| Gemma 4 -it, published | tool gemma4, reasoning gemma4 | python (forced) | green | green | green | green |

All four cells are green on all three, including the `-it` posture, which
configures both parsers. [The guided-lane bank](../2026-12-21-p0-guided-lane/VERDICT.md)
found the compact cell red exactly on the parser postures served by the
Rust frontend, and named the cause there: the Rust path composes a
structural tag whenever a parser is configured. This posture's serve log
reads `Frontend selection: frontend=python mode=forced`, like the base
postures' — the gemma serve lines set no `VLLM_USE_RUST_FRONTEND` — and
on the Python path a structural tag is composed only for a request with
tools (`vllm/parser/abstract_parser.py:510` `if tool_parser is None or not request.tools:`),
so the JSON grammar keeps the switch and the answer is compact. The
finding's condition is confirmed by contrast: a parser is not enough; the
Rust frontend is the other half.

| Posture | `c`: docker run → booted | guided start → done | stopped |
| --- | --- | --- | --- |
| Gemma 4, published | 10:06 → 10:09 | 10:09:07 → 10:09:17 | 10:09 |
| Gemma 4, target | 10:28 → 10:31 | 10:31:06 → 10:31:16 | 10:31 |
| Gemma 4 -it, published | 10:50 → 10:52 | 10:52:58 → 10:53:08 | 10:53 |

## The close: the reference engine's restore

The last of the leg's own containers stopped at 2026-12-21T11:03:18Z (a graceful
stop, every posture's cells complete); the close then restores the
incumbent through the host's clean recipe, begun at 2026-12-21T11:04:21Z
(its record is `results/2026-12-21-p0-gemma-reference/leg6/close/restore.log`, the recipe's markers; the
evidence directory it wrote is `restore-evidence/`). The recipe's two attempts:

| Attempt | Restart | Settle: serve launched | Stall |
| --- | --- | --- | --- |
| 1 | 11:04 | 11:08 (241 s after the restart) | 11:17 (430 s of silence) |
| 2 | 11:17 | 11:21 (241 s after the restart) | 11:31 (430 s of silence) |

The settle guard fired on both attempts — no boot inside the recipe's
240 s window after the restart, the class its own header names for the
engine reset — and both boots then hung: the posture log silent for the
recipe's 430 s stall budget, the second after the main model had loaded
(`Model loading took 24.74 GiB memory and 99.483688 seconds` at 11:24:17Z).
The recipe's one retry is for the stall class; it was spent, and the recipe
exits without a third restart, the hung workers left in the container.

### The cause, from the bytes

The kernel log over the leg's window (`results/2026-12-21-p0-gemma-reference/restore-evidence/dmesg_leg6_window.txt`,
every line newer than the leg's first boot), mapped to UTC through the
window's own anchor (`window.txt`):

- 2026-12-21T11:09:29Z — 67 s after the first attempt's serve launch — both cards
  reset their blitter engines: `xe 0000:b1:00.0: … Engine reset: engine_class=bcs,
  logical_mask: 0x1, guc_id=26` and `xe 0000:da:00.0` (bcs, guc_id=16)
  0.3 s later, each followed by a device coredump. The coredumps name the
  reason and the process: `LR job cleanup, guc_id=26` / `Process: python3 [622281]` and
  `LR job cleanup, guc_id=16` / `Process: python3 [622282]` — the first attempt's own two workers — and
  the firmware's version, `70.72.1 (wanted 70.49.4)` from `xe/bmg_guc_70.bin`: an observation of the
  host, not a conclusion.
- 2026-12-21T11:23:16Z — 96 s after the second attempt's launch, 5 min 48 s after the first
  attempt's workers were killed (the second restart) — the first card's blitter
  engine reset again (guc_id=26): the killed queues' cleanup, deferred
  into the next boot.

The py-spy captures at both stalls (`results/2026-12-21-p0-gemma-reference/restore-evidence/pyspy_after_fail.txt`,
`pyspy_after_fail_2.txt`) hold the shape the class is known by: the
engine idle in `wait_for_ready (vllm/v1/executor/multiproc_executor.py:792)`; on the first
attempt both workers active in the draft model's weight load — the
stack, frames between omitted, `weight_loader (vllm/model_executor/layers/vocab_parallel_embedding.py:507)` ←
the reference image's own `load_weights (<reference-pkg>/models/qwen4_exp/xpu/mtp.py:385)` ←
`load_weights (vllm/model_executor/model_loader/default_loader.py:427)` ← `load_eagle_model (vllm/v1/worker/gpu/spec_decode/eagle/utils.py:111)` ←
`load_draft_model (vllm/v1/worker/gpu/spec_decode/mtp/speculator.py:20)` ← `load_model (vllm/v1/worker/gpu/model_runner.py:421)`; on the second, after the main model's load
had completed, one worker in the same load and the other at the
distributed channel's ready wait — `wait_until_ready (vllm/distributed/device_communicators/shm_broadcast.py:633)` under
`worker_main (vllm/v1/executor/multiproc_executor.py:930)`. The frames are the image's own code, not the tag's; the
captures are the evidence.

What the bytes do not show is the trigger inside the boot. The resets
follow the removal of a boot's workers by minutes, not seconds — the leg's
own containers stopped at 11:03:18Z, and the kernel log before the first
reset holds only the Docker bridge's link events — and the fork's lane did
not touch the reference engine between its stop at 2026-12-21T09:57:20Z and the
restore. The fork records the class; the host's driver and firmware are
not the fork's to fix.

### Two census defects, one cause

Both the recipe's kernel window and the fork runner's own census reported
a clean restore against these lines. The cause is one: the kernel ring is
byte-sized, not append-only — `results/2026-12-21-p0-gemma-reference/restore-evidence/counts.txt` reads 8,095 lines in an
11:17Z snapshot and
8,094 at 11:34Z with a line added between — so a whole-buffer
count is not monotone, and a window defined as the lines beyond the count
at its start closes empty once the ring has wrapped. The recipe's extract
(`dmesg_new.txt`) is empty and its marker reads `n=0`; the runner's
`KERNEL_EVENTS_OK delta=0` is the same blind read — at this leg's commit
`tools/vllm-xpu/run_battery.sh` counts the whole buffer before (`KERNEL_EVENT_RE='Engine reset|GT reset|device coredump|[Ww]edged'` at line 238,
`after=$(dmesg 2>/dev/null | grep -c -E "$KERNEL_EVENT_RE")` at line 1195) and after the battery, and passes on the
difference (line 1197). The runner's census is fork-owned; its
fix is owed at the next derive — a window by the log's own
`[seconds.microseconds]` stamps, the last stamp at the start and the lines
beyond it at the end, with the uptime read as a reboot check — proven in
the twin before any leg runs it. The recipe is the host's own and is not
edited.

### The remedy

The recipe leaves the hung workers alive; the container was restarted at
11:34Z and left quiet for 22 min — the precedent the recipe's
header records, a boot on devices quiet for 22 min — before the clean
recipe ran again. Its own first read of the cards found both idle
(`dev0=43MiB dev1=43MiB`). Begun at 11:57:00Z, its settle
guard firing at 241 s as before, the serve launched at 12:01:12Z,
health at 12:05:45Z (273 s after the launch), a real
generation (`Helsinki, which is also the country's`, finish length),
`RESTORE_FINAL rc=0` at 12:05:51Z. The
identity read after it (the host's reference model of the time; its
record was removed under D-27, see
`results/2026-12-23-d27-predecessor-reference-removal/VERDICT.md`). The
kernel log, read at 12:06Z, holds no reset line after the third
(`results/2026-12-21-p0-gemma-reference/restore-evidence/remedy_kernel_after.txt`: the eight lines and the read's
own anchor, which maps the third to the same second as the leg window's)
— the boot was clean in the kernel's own record, though the recipe's
census, `n=0` again over the same blind window, could not have told.
The record is `results/2026-12-21-p0-gemma-reference/restore-evidence/remedy_recipe.log`
and `remedy_kernel_after.txt` (the identity read's file was removed
under D-27; its digest is in the removal record named above). The incumbent was back before this bank
was written; the leg's own record above is as the leg left it.

## What follows

P0.4 closes with this bank; P0 closes with P0.0, the tag freeze, still
open (the GA tag is checked at every pass). Nothing is patched in the
lane: it measures stock, and a fix ships only at a gated rung with its
cause proven. Two records leave this leg for the next rungs: the base
checkpoint's non-text loop is a property of the base weights under the
instruction template — a record for the phase that takes the gemma
lanes, the `-it` posture standing as the architecture's validated
reference on this card — and the runner's kernel census, whose cause is
proven above and whose fix goes through the next derive and its twin
before any leg runs it. Next in the plan: P2.

## The twin

Before the leg, the whole-runner twin ran twice over the same runner bytes
(sha256 `967c2fa672ca`, the file under `--script`, proven equal to the leg's
`runner_sha256.txt` by the staging script and to the commit's blob by this
generator): runs 29 and 30, each `TWIN: 101 ok, 0 failed`, the two logs
byte-identical (sha256 `a796d05dcd0f`), the positive arms — the whole runner,
the non-text lane's description verdict and the control among them — green
with every defect arm seen. The logs are in `twin/`.

## Evidence layout

- `leg6/`: the leg's directory as the host wrote it — per posture
  `posture.txt`, `a/` (identity, the output battery, the non-text lane with
  `answers.txt`, every request, response and HTTP code, the control's),
  `b/` (the rate lanes), `c/` (the guided boot) — plus `preflight/`, `close/`,
  and, at the leg's root, timeline.txt, stdout.log (the runner's log),
  host-manifest.md5,
  commit.txt (`58fc10ca7baf682426b89846e66f091dce6cb4c5 2026-12-21T11:52:54+02:00 [Tools][XPU-Fork] Add the gemma reference posture and the text-only control`), runner_sha256.txt.
- `twin/`: the two twin logs and the runner sha they ran.
- `restore-evidence/`: the host recipe's evidence for the failed close —
  `window.txt` (the kernel window's anchor), `dmesg_leg6_window.txt`,
  `coredump_reasons.txt`, `pyspy_after_fail.txt`, `after_fail.txt`, the
  recipe's own census files (`kernel.txt`, `counts.txt`, `dmesg_new.txt`,
  `cleanup*.txt`, `host_view_dirs_before.txt`), the second capture
  (`pyspy_after_fail_2.txt`) — and the remedy's record (`remedy_recipe.log`,
  `remedy_kernel_after.txt`; the identity read's file was removed under D-27).
- `SHA256SUMS`: every file of the bank, written last, no self-line.
- The masks this bank's bytes passed: the redaction note beside it,
  `results/REDACTION-2026-12-21-p0-gemma-reference.md`.
