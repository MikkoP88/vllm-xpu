# Status

The fork's status ledger: where the project is, what was completed last, and
what is next. Read it at the start of every session and regenerate it at
every phase or validation-leg boundary. It is tracked and carries no
addresses; the machine-local facts are in the untracked `CLAUDE.local.md`.

## Current position (2026-12-20)

- **Phase.** P0, the foundation. P1 and P0.1 are closed, and P0.2, the build
  spike, closed on its gate (`99850c2eb7`): the stock image boots, serves,
  and generates once per model, and the bank is complete. P0.3, the stock
  baseline battery, closed on its gate: both measurement legs are
  banked, every lane has its recorded result, and the baseline table is
  in the registry. The fifth leg, the guided-output lane (D-22), is live
  on the host on the committed runner; its bank closes the lane's first
  measurement, and P0.4, the gemma reference posture (D-23), follows.
- **Base tag.** `v0.36.0rc1` (`89a179d9`). The GA tag `v0.36.0` was not
  published at this date (`git ls-remote` on the upstream repository lists
  `v0.36.0rc0` and `v0.36.0rc1`; the mirror's `main` is `cde8b75cbc`, 423
  commits past the tag, none touching a censused file); the tag-freeze gate
  (P0.0) is open and checks at every loop pass.
- **Last completed step.** P0.3. The stock battery ran four legs on the
  image `vllm-xpu:v0.36.0rc1-0a987f57`: two refused at their preflights
  and touched nothing, two measured — the first with seven reds, every
  cause read from its bytes (`97043a7bbb`, `RUNNER_SUMMARY ok=50 fail=7`),
  the second, on the four-knob fix, their proof (`09a0b4c40d`, launched
  18:15Z, closed 20:09Z, `RUNNER_SUMMARY ok=72 fail=1`, the
  reference engine restored and generated at the close). The second leg
  measures all six postures with fresh boots per measurement:
  Qwen3.8-27B-FP8 published 27.72 / 84.72 tok/s decode (solo / aggregate) and 2,209 / 2,582 tok/s prefill (8K / 32K), the automatic window (262,144 reduced to 254,592); its target posture 83.96 / 228.0 tok/s decode (solo / aggregate) and 2,162 / 2,315 tok/s prefill (8K / 32K), at `--max-num-seqs 64`; Qwen4-35B-A3B-FP8 published 72.26 / 224.0 tok/s decode (solo / aggregate) and 5,447 / 6,339 tok/s prefill (8K / 32K), the automatic window (1,048,576 reduced to 378,624); its target posture 138.6 / 328.9 tok/s decode (solo / aggregate) and 4,917 / 5,329 tok/s prefill (8K / 32K), the automatic window (1,048,576 reduced to 750,720), at `--max-num-seqs 32`; gemma-4-31B published 10.38 / 41.09 tok/s decode (solo / aggregate), its 8K and 32K cells refused by the recipe's 5,120 window (red with its cause, by design); its target posture 9.99 / 40.28 tok/s decode (solo / aggregate) and 2,205 / 1,655 tok/s prefill (8K / 32K), the automatic window (262,144 reduced to 174,208). The non-text lane is 2/2 on every posture: the four Qwen postures describe the image and the video; on gemma, the base checkpoint under the chat template, the lane proves the path (both assets accepted and embedded) and the answer is a loop on the template's tail, not a description (the bank's section on the answers).
  The bank,
  [results/2026-12-20-p0-stock-baseline](../../results/2026-12-20-p0-stock-baseline/VERDICT.md),
  carries the verdict, every leg's evidence and host manifest, the twin
  runs and its manifest, and its redaction note; the baseline table is
  in [registry/reference-numbers.md](registry/reference-numbers.md).
  Before it, P0.2: the image built on the hardware host from upstream's
  own `docker/Dockerfile.xpu` through `tools/vllm-xpu/build.sh`, five
  launches of the boot-and-generate runner with the fifth green
  (`ok=47 fail=0`), the oneCCL allreduce ladder without a cliff on this
  pair of cards, and the bank
  [results/2026-12-19-p0-build-spike](../../results/2026-12-19-p0-build-spike/VERDICT.md)
  with the four red launches' causes; and P0.1: every row of the
  [alignment ledger](registry/alignment-ledger.md) names file and line at
  the tag and the state on `main`; no row is pending.
- **Next step.** The fifth leg, the guided-output lane (D-22), is live on
  the host (launched 22:49Z on `ac604ae125`, its whole-runner twin green twice byte-identical over 93 checks on 68 arms; the whole battery
  with a third boot per posture: the serve line's structured-outputs
  configuration, backend `xgrammar`, and a JSON schema, a regular
  expression and a choice list, each judged from its bytes against its
  grammar). Its first four postures are in: the schema, the regular
  expression and the choice list hold on all four, and the
  whitespace-free JSON answer holds only on the posture without a parser
  (Qwen4 published); on the three that configure a tool or a reasoning
  parser the answer comes with spaces. That is stock behavior at the tag,
  not a fork defect to patch in P0: with the Rust frontend the recipes'
  serve lines select, every response_format schema is composed into a
  structural tag when a parser is configured
  (`rust/src/parser/src/unified/combined.rs:88`,
  `rust/src/chat/src/output/structural_tag.rs:128`), and the engine's
  structural-tag path passes no whitespace option, where its JSON paths
  honor `disable_any_whitespace`
  (`vllm/v1/structured_output/backend_xgrammar.py:139` and `:180`).
  Let the leg close, fetch its bytes and bank it under
  `results/<date>-p0-guided-lane/`, the compact cells red with this
  cause, proven from the closed leg's bytes and a reproduction. Then
  P0.4, the gemma reference posture (D-23): the recipe's
  instruction-tuned checkpoint as a seventh posture through
  `VLLM_TEST_XPU_POSTURES`, its runner change twin-proven first (runs
  25 and 26 in flight). The owner's directive of 2026-12-21 (D-24)
  comes first: the governance set under docs/xpu leaves the published
  tree, kept in the directory and ignored by git. P0.0: check for the
  GA tag at every loop pass.
- **Hardware host.** The fifth battery leg, the guided-output lane, is
  running (launched 22:49Z on `ac604ae125`; its preflight stopped the
  reference engine for the leg's duration, and the leg restores it at its
  close). Four battery legs ran before it: two refused at their preflights
  and touched nothing, two measured
  and closed with their restores; their directories stay on the host as
  the records, and the next leg runs under a fresh one. The fork
  image is built (5,202,665,004 bytes by inspect). 106.9 GiB free on the
  Docker filesystem (the settled read after the build; the battery legs read
  no free-space figure). Nothing was removed: the owner's two conditional
  rulings on freeing space were not needed.
- **The predecessor project.** Halted by directive D-01
  ([directives.md](directives.md)) and a read-only donor. Its last validation
  leg closed and its reference engine was restored before the halt.

## Phase table

| Phase | State | Note |
| ----- | ----- | ---- |
| P0.0 Tag freeze | open | `v0.36.0` GA not yet published |
| P0.1 Census | done (2026-12-19) | no pending row; nine retired, sixteen planned, two landed |
| P0.2 Build spike | done (2026-12-20) | six postures boot, serve, and generate; launch 5 green (ok=47 fail=0); the bank complete |
| P0.3 Stock baseline | done (2026-12-20) | six postures measured on the stock image; the second measurement leg `ok=72 fail=1` (the one red the published gemma prefill cells, by design); the baseline table in registry/reference-numbers.md; the guided-output lane (D-22) measures in the fifth leg, live on the host |
| P0.4 Gemma reference | planned | the recipe's instruction-tuned gemma checkpoint in the posture upstream publishes for it, with the base postures' text-only control (D-23); a seventh posture through `VLLM_TEST_XPU_POSTURES`, its runner change twin-proven first |
| P1 Repository and governance | done (2026-12-19) | the gates and their twins pass; the commits are on `main` and read back from both remotes |
| P2 Core runtime | not started | |
| P3 Attention | not started | |
| P4 Recurrent layers and MTP | not started | |
| P5 Quantization | not started | |
| P6 Prefix caching and LMCache | not started | |
| P7 Qwen4 | not started | |
| P8 Kernels package | not started | |
| P9 Gemma and non-text | not started | |
| P10 Certification | not started | |

## Open items

- Both remotes are push targets: `origin` (the local bare repository) and
  `github` (the owner's fork of the repository); every push goes to both and
  is read back from both before a push is called one.
- The gemma target is the base checkpoint `google/gemma-4-31B` (D-20, which
  reversed D10 in [plan/README.md](plan/README.md)); the base checkpoint has
  no upstream baseline of its own, which P0.3 records. In the spike it was
  served with plain-text completions. Its chat path is now tested: the
  release ships no chat template (its Hub file list; the checkpoint's own
  census), and the stock server refuses a chat request to it by design
  (`vllm/renderers/hf.py` at the tag raises `ChatTemplateResolutionError`,
  a 400, read in the third battery leg's response bytes), so the battery's
  gemma postures pass `examples/tool_chat_template_gemma4.jinja` — upstream's
  own file for the architecture, the one its recipe serves the instruction
  model with — for the non-text lane and the guided-output lane; the
  decision P0.3 records. The second leg shows what the base
  model answers under that template: the image and the video both a loop
  on the template's own tail to the token bound, the same text for the two
  assets — the path is proven (accepted, embedded, generated), which is
  what the non-text lane records on gemma. A description is the
  instruction-tuned checkpoint's to give: upstream validates the
  architecture's non-text input on `google/gemma-4-31B-it` (the XPU
  page's row, the recipe verified on this card, the test suite's image
  lanes), a checkpoint the hardware host holds as the fork's reference;
  the owner's D-23 keeps the base checkpoint as the target, and the
  instruction-tuned twin's own answers on this host are P0.4's
  reference measurement (the revalidation document's gemma section).
- The engine's own spelling of the graph setting,
  `-cc.cudagraph_mode=PIECEWISE`, would bypass the Mamba block check that
  the spike met at full graphs; it was not tried (the bank's verdict, "What
  is open").
- NVFP4 stays closed (D-09, rule L14) on the facts recorded in
  [plan/revalidation.md](plan/revalidation.md#the-nvfp4-verdict).
- The plan's revalidation passes are recorded in
  [plan/revalidation.md](plan/revalidation.md); a material rewrite of a phase
  re-runs them.

## History

| Date | Event |
| ---- | ----- |
| 2026-12-19 | The fork is created from the local upstream mirror at `v0.36.0rc1` with the `upstream` and `origin` remotes; the predecessor project is halted and becomes a read-only donor (D-01, D-02, D-04, D-05, D-06). |
| 2026-12-19 | P1: the governance set, the tools, the index wiring, and the first commits. |
| 2026-12-19 | The plan's three revalidation sweeps and three naming passes; the upstream mirror refreshed to the then current `main` (`0de17f47d8`) so the collision checks read current bytes. |
| 2026-12-19 | The second pass under D-16: twelve findings fixed at their bytes, the four gate twins; the mirror at `db6f004d7f`. |
| 2026-12-19 | The third pass under D-17: directives D-17 to D-20, rules L1 and L23, the citation gate and its twin, the NVFP4 verdict, the gemma decision; the mirror at `1d65a268ae`. |
| 2026-12-19 | The push record corrected: this page had said the commits were pushed to `origin` while that remote held none (the line was written from the intended flow, and `main` tracked the mirror, so no view measured the fork's remote). `main` pushed to `origin` and read back; the bare `HEAD` names `main`; `main` tracks `origin/main`; the read-back is a step of the workflow. |
| 2026-12-19 | P0.1, the census: every predecessor unit read against the tag and `main`, with the verdict in the ledger and the inventory; the stock-posture section answers why upstream's Qwen3.8-27B recipe requires `--enforce-eager` and what each of its flags is. P1 closed on its gate. The mirror at `cde8b75cbc`. |
| 2026-12-19 | The P0.2 runner proof: `run_boot_generate.sh` with the allreduce probe and its whole-runner twin, green twice byte-identical over 31 arms before any host contact; five runner defects and eight twin defects caught locally, each from the bytes. |
| 2026-12-19 | The first fork image, `vllm-xpu:v0.36.0rc1-0a987f57`, built on the hardware host from upstream's own `docker/Dockerfile.xpu` (32.4 minutes, `BUILD_RC=0`). Launches 1 to 4 red, every cause read from its bytes before a fix and each fix in its own commit: the device monitor's fraction (`c2e6698087`), the model root mount (`2225f970c3`), the postures that fit two cards (`a2fd5a2a50`), and the window and the request each checkpoint supports (`762f7e6f47`). |
| 2026-12-20 | Launch 5 green (`ok=47 fail=0`); the bank `results/2026-12-19-p0-build-spike/` committed (`99850c2eb7`) with its redaction note; P0.2 closed on its gate. Two gate findings at the bank, each fixed at cause with its twin proven both ways: the citation gate now reads every bank (`16e57b71b2`), and the leak sweep scans its scope in batches after the staged bank outran a Windows command line (`9c3a1393b4`). The online FP8 erratum corrected in three documents. `main` pushed to `origin` and `github` and read back from both. |
| 2026-12-20 | The P0.3 runner proof: `run_battery.sh`, the stock-baseline battery (two posture sets per model, two fresh boots per posture, the non-text lane, upstream's own benchmark client at exact lengths), with its whole-runner twin, green twice byte-identical over 64 checks on 52 arms before any host contact. Four runner defects and three twin defects caught locally, each from its bytes: a variable under two spellings that `set -u` could not see (the readers' empty global hid it; the first twin run's `: No such file or directory`), an error field that kept its line ending, a dead assignment carried from the spike, and a file-name stem in the sweep's leg-code shape that the runner's format string hid from the sweep while every banked file would have carried it; a stub that printed its body twice, a stub that appended a second `.json` to the client's result name (the tag's `vllm/benchmarks/serve.py` keeps the name as given), and a count in one arm that contradicted another's. A variable census joined the twin and is proven both ways; the two files pass upstream's shellcheck and typos hooks with no finding. |
| 2026-12-20 | The first host leg of the battery refused at its preflight (`PREFLIGHT: FAIL bench_client_no_dataset_flag`, exit 3, the device untouched; the leg directory is kept as the record): the probe grepped the benchmark client's bare `--help` for one flag, and at the tag that help is upstream's grouped form, a list of config groups with no flag a line of its own (`vllm/utils/argparse_utils.py`, `FlexibleArgumentParser.format_help`: `--help=all` is the full help, `--help=<flag>` one flag), while the twin's stub had answered a flat help no image prints. Fixed at the sources: the preflight reads the full help and checks every flag the rate lanes pass (a list beside the client's command; the first missing one names the refusal, before the reference engine is stopped), the stub answers in the image's form with a knob per dropped flag, a census proves the list and the command agree, and the twin exercises both ends of the list. Green twice byte-identical over 67 checks on 53 arms; the runner's exact loop run against the image's own full help, 22 of 22 flags, each once. Three more authoring defects caught before the commit, each from its bytes: a sed range that restarted at the detached run and read to the end of the file, a glob inside `test` that never matched (the stub's help route dead: two runs refused every arm), and a flag after a parenthesis the census could not see; a stub smoke test from the stub's own fragment now precedes the long runs, and the two files pass the shellcheck and typos hooks with no finding. |
| 2026-12-20 | The second host leg of the battery refused one check later (`PREFLIGHT: FAIL nontext_video_absent`, exit 3, the device untouched; `BENCH_CLIENT_OK` on the same leg proved the first fix live; the leg directory is kept as the record): the embedded program that generates the non-text lane's video imported `RandomDatasetForMultimodal`, a class the tag never defines — the generator is `RandomMultiModalDataset` (`vllm/benchmarks/datasets/datasets.py:899` at the tag, its `generate_synthetic_video` at line 961) — a name written from memory, and no stub runs an embedded program, so the twin could not see it. Fixed at the source (three sites of one literal; the corrected program proven on the image, 148,317 bytes, the same on two runs). The class closure: a census in the twin reads every `from vllm... import <name>` line of the runner's embedded programs against the checkout, whose `vllm/` is the tag's; a defect arm restores the phantom name and requires the census to name that one module and name alone; both proven on the refused leg's exact bytes. Two shellcheck findings in the new census caught before the long runs. The real client proven on the image against a dead port, closing the next classes before the third leg: every rate-lane flag and value form parses, the client resolves the tokenizer from `--model` before it connects (the checkpoints' mount is in its command, and all three load), and when every request fails it still exits 0 and writes a result file with `completed: 0` — the runner's completion gate reads those two fields, and every key its rate reader takes is in the real file. Green twice byte-identical over 69 checks on 53 arms. |
| 2026-12-20 | The third host leg of the battery, the first measurement leg (the committed runner `97043a7bbb`; launched 12:02Z, closed 13:39Z, `RUNNER_SUMMARY ok=50 fail=7`, `KERNEL_EVENTS_OK delta=0`, the reference engine restored and generated): four postures measured with the output battery 17/17, 17/17, 16/17, 16/17 (the non-text lane is one member) and two runs per rate cell — Qwen4-35B-A3B-FP8 published 72.2 / 224.4 tok/s decode (solo / aggregate) and 5,452 / 6,346 tok/s prefill (8K / 32K); its target posture 138.6 / 331.6 and 4,916 / 5,328; gemma-4-31B published 10.35 / 40.86 (its 8K and 32K cells refused by the recipe's 5,120 window: `Bad Request max_model_len=5120 input_len=8192`, the KV cache 15,693 tokens); its target posture 10.29 / 40.00 and 2,205 / 1,655 under `--max-model-len auto` (262,144 reduced to 174,336 with FP8 KV). Seven reds, every cause read from its bytes: the two Qwen3.8-27B-FP8 postures did not boot — the recipe names no window and one 262,144-token sequence needs 9.01 GiB against 8.79 available with the MTP head loaded, and with the MTP graphs the capture takes 5.43 GiB a card and 127 Mamba blocks remain under the check's 256 — so neither measured; every posture's video lane sent a 1-byte request (the video's base64 rode jq's argument list, and Linux caps one argument at 128 KiB: `jq: Argument list too long`); and both gemma image lanes met the stock server's designed 400 to a template-less tokenizer. |
| 2026-12-20 | The four-knob fix, each from its cause: the published Qwen3.8 posture at `--max-model-len auto` (the engine's own arithmetic), the target posture at `--max-num-seqs 64` (the engine's remedy for the Mamba block bound, `vllm/config/compilation.py:1694`, with a margin; the Qwen4 target carries 32 for the same check), the non-text body's base64 through jq's standard input (upstream's client builds its data URL in process), and the gemma postures with `--chat-template examples/tool_chat_template_gemma4.jinja` — upstream's own file for the architecture, which the recipe serves the instruction model with — with the asset before the text (the Gemma 4 model card's documented order; the Hub file list of the base release carries no chat template). The twin's stubs emit the real asset sizes and answer the byte-exact 400s, and a template-less gemma stub refuses a chat request as the stock server does; four defect arms prove each knob is what turns its lane green and a census pins each flag to its postures; green twice byte-identical over 79 checks on 58 arms. Three authoring defects caught before the long runs, each from bytes: a video stub at 9 bytes that hid the argument class, a twin pattern authored at the wrong indent (its defect copy would have equaled the runner), and a tally anchor retyped from a rendering. The first two whole-runner runs (19 and 20) ended `TWIN: 76 ok, 3 failed` with every runner-behaviour check green and the three reds in the twin's own last two arms, which no earlier run had reached: both `expect` calls pinned the clean leg's exit 0 for defect copies that red lanes (the runner exits 1 whenever a lane fails, as every passing arm pins), and the argument-list class check demanded an empty video request against the leg's own one-byte file (three postures, measured); fixed at the twin with the runner untouched and re-proven in runs 21 and 22. The two files pass the shellcheck and typos hooks with no finding. |
| 2026-12-20 | The model cards of the three served checkpoints read on the Hub under D-21: all three take text, image and video by their cards and by the tag's registrations, and none takes audio, so the non-text lane is what the cards support and the third host leg's six video errors were the runner's own one-byte request; the published gemma posture's 5,120-token window is the recipe's own XPU override, a limit of the posture recorded with its cause, not of the model (256K); the sampled face's recipe differs from the cards' non-thinking recipes and is aligned in the next runner change. Rule L24; the record in [plan/revalidation.md](plan/revalidation.md#the-model-cards). |
| 2026-12-20 | D-22, the guided-output lane, and the cards' sampling recipes. Every posture takes a third boot, between the output battery and the rate lanes, on the posture's arguments and the serve line's `--structured-outputs-config` with backend `xgrammar` and `disable_any_whitespace` — the two fields of `StructuredOutputsConfig` at the tag, upstream's own surface, `xgrammar == 0.2.9` in the stock image — and sends a JSON schema, a regular expression and a choice list through the chat endpoint's `structured_outputs` field, the request forms of upstream's own entrypoint tests; each answer is judged from its bytes against its grammar, and the whitespace-free answer is the `disable_any_whitespace` proof. The same change carries each card's own sampling recipe as the posture's sampling parameters (L24): the four Qwen postures at temperature 0.7, top_p 0.80, top_k 20 and presence penalty 1.5, the two gemma postures at 1.0, 0.95 and 64. The twin's stubs answer the three grammars, refuse a guided request with the server's reason and break the schema; a copy of the runner whose gemma postures sample at the Qwen recipe is seen red by the recipe census alone; the postures' flag census reads the structured-outputs backend and the whitespace switch from the engine's own line of every boot. Green twice byte-identical over 93 checks on 68 arms. One authoring defect caught by the sliced smoke before the long runs: the recipe defect arm's expectation pinned the twin's own census lines in the runner's output, where they never appear. The environment registry's row for the predecessor's guided-JSON knob, filed under the model runner's graph capture by its name, is corrected from the predecessor's own bytes (the naming map with it). |
| 2026-12-20 | The fourth host leg of the battery, the second measurement leg (the committed runner `09a0b4c40d`; launched 18:15Z, closed 20:09Z, `RUNNER_SUMMARY ok=72 fail=1`, `KERNEL_EVENTS_OK delta=0`, the reference engine restored and generated): all six postures boot and measure — Qwen3.8-27B-FP8 published 27.72 / 84.72 tok/s decode (solo / aggregate) and 2,209 / 2,582 tok/s prefill (8K / 32K), the automatic window (262,144 reduced to 254,592); its target posture 83.96 / 228.0 tok/s decode (solo / aggregate) and 2,162 / 2,315 tok/s prefill (8K / 32K), at `--max-num-seqs 64`; Qwen4-35B-A3B-FP8 published 72.26 / 224.0 tok/s decode (solo / aggregate) and 5,447 / 6,339 tok/s prefill (8K / 32K), the automatic window (1,048,576 reduced to 378,624); its target posture 138.6 / 328.9 tok/s decode (solo / aggregate) and 4,917 / 5,329 tok/s prefill (8K / 32K), the automatic window (1,048,576 reduced to 750,720), at `--max-num-seqs 32`; gemma-4-31B published 10.38 / 41.09 tok/s decode (solo / aggregate), its 8K and 32K cells refused by the recipe's 5,120 window (red with its cause, by design); its target posture 9.99 / 40.28 tok/s decode (solo / aggregate) and 2,205 / 1,655 tok/s prefill (8K / 32K), the automatic window (262,144 reduced to 174,208). The non-text lane is 2/2 on every posture: the four Qwen postures describe the image and the video; on gemma, the base checkpoint under the chat template, the lane proves the path (both assets accepted and embedded) and the answer is a loop on the template's tail, not a description (the bank's section on the answers). The one red is the published gemma prefill cells, the recipe's own 5,120-token window against the 8K and 32K prompts, red with its cause by design. The bank `results/2026-12-20-p0-stock-baseline/` carries the four legs (two refused, two measured), the twin's runs 1 to 22 and its redaction note; the baseline table in [registry/reference-numbers.md](registry/reference-numbers.md); P0.3 closed on its gate, and the fifth leg, the guided-output lane, launched at 22:49Z on `ac604ae125`. |
