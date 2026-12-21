# P0.3 guided-output lane: the compact switch holds only without a parser

The lane joins the battery by the owner's directive of 2026-12-20 (D-22, XGrammar
proven on the XPU device): a third boot
per posture on the posture's arguments and the serve line's
`--structured-outputs-config '{"backend":"xgrammar","disable_any_whitespace":true}'`,
three requests through the chat endpoint (a JSON schema, a regular expression, a
choice list), each answer judged from its bytes against its grammar. The phase gate
(the plan's P0.3): every lane has a recorded result, green or red with its cause.

## Verdict

PASS on the gate. XGrammar runs on the XPU device through the worker's own
kernel on all six postures of the stock image `vllm-xpu:v0.36.0rc1-0a987f57`: the
schema, the expression and the choice list each bind the answer on every posture,
and the configuration census names the backend on every boot (`backend=xgrammar`,
`disable_any_whitespace=True`). The leg closed `RUNNER_SUMMARY ok=117 fail=4`. Three of the four reds
are one finding: the **compact** judgement of the JSON answer — no whitespace in the
answer, the switch's own promise — is red on exactly the three postures that
configure a reasoning or a tool parser and green on exactly the three that do not,
with the same serve line and the same request on all six. The cause is read from the
tag's bytes and reproduced offline against the image's own xgrammar 0.2.9 (the
section below): the stock frontend's Rust path composes every response schema into
a structural tag whenever a parser is configured, the engine's structural-tag branch
takes no whitespace option, and the switch is lost on the way. It is a stock upstream
gap at the tag, present on upstream main; no fork fix ships in P0 (the law: a fix at a
gated rung, and none to adopt from upstream). The fourth red is the published gemma
prefill cells, red by design — the recipe's own 5,120-token window against the 8K and
32K prompts, [the stock-baseline bank](../2026-12-20-p0-stock-baseline/VERDICT.md)'s
record of it unchanged.

## The leg

| Preflight (UTC) | Commit | Runner sha256 | Twin before it | Result | The reds |
| --- | --- | --- | --- | --- | --- |
| 2026-12-20T22:49:47Z | `ac604ae125` | `020ac79ffbaf` | runs 23 and 24 (TWIN: 93 ok, 0 failed) | `RUNNER_SUMMARY ok=117 fail=4` | 3 × the compact cell (one cause, below); 1 × the published gemma prefill cells (by design) |

The whole battery ran on the committed runner: the preflight at 2026-12-20T22:49:47Z, the
reference engine stopped at 2026-12-20T22:51:48Z and restored at the close
(KERNEL_EVENTS_OK delta=0, QUIESCE_CLOSE_OK, REFERENCE_RESTORED_OK,
`REFERENCE_GENERATION_OK n_ok=1`), 18 boots — `a` the identity, the output battery
and the non-text lane (6 of 6 at `n_ok=2`), `b` the four rate lanes, `c` the
guided lane — from the first `docker run` at 2026-12-20T22:52:51Z
to the close at 2026-12-21T01:14:14Z, 2 h 24 min 27 s in all.
The fetched tree is 818 files and its log, every digest verified against the host's
manifest (819 lines) at the fetch.

## The guided cells

The request is the same on every posture: `response_format` of type `json_schema`
with two enum-valued properties (the runner's `GUIDED_SCHEMA`), thinking off,
temperature 0. The JSON answer is judged twice — on its schema (`GUIDED_JSON`) and
on its whitespace (`GUIDED_COMPACT`: no space, tab or newline in the content).

| Posture | Parsers configured | Frontend | JSON | Compact | Regex | Choice | The JSON answer (content) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Qwen3.8, published (`qwen3.8-27b-fp8_tp2_published`) | tool qwen3_coder, reasoning qwen3 | rust (forced) | green | **RED** | green | green | `{"verdict": "yes", "tone": "casual"}` (18 tokens) |
| Qwen3.8, target (`qwen3.8-27b-fp8_tp2_target`) | tool qwen3_coder, reasoning qwen3 | rust (forced) | green | **RED** | green | green | `{"verdict": "yes", "tone": "casual"}` (18 tokens) |
| Qwen4, published (`qwen4-35b-a3b-fp8_tp2_published`) | none | rust (forced) | green | green | green | green | `{"verdict":"yes","tone":"formal"}` (14 tokens) |
| Qwen4, target (`qwen4-35b-a3b-fp8_tp2_target`) | tool qwen4, reasoning qwen4 | rust (forced) | green | **RED** | green | green | `{"verdict": "yes", "tone": "casual"}` (17 tokens) |
| Gemma 4, published (`gemma-4-31b_tp2_published`) | none | python (forced) | green | green | green | green | `{"verdict":"yes","tone":"formal"}` (15 tokens) |
| Gemma 4, target (`gemma-4-31b_tp2_target`) | none | python (forced) | green | green | green | green | `{"verdict":"yes","tone":"formal"}` (15 tokens) |

The regex answer is `{"answer": 391}` and the choice answer `Python` on all six
postures (361 plus 30); every answer ended on `stop`. The boot `c` census is
`structured_outputs_backend=xgrammar` and `disable_any_whitespace=True` on all six,
and the engine's own configuration line carries `StructuredOutputsConfig(backend='xgrammar',
disable_any_whitespace=True, ...)` on all six — the switch reached the engine every
time. The three compact answers are the three without a parser: the Qwen4 published
posture on the same Rust frontend as its target, and both gemma postures on the Python
frontend (the gemma serve lines set no `VLLM_USE_RUST_FRONTEND`; their serve logs read
`Frontend selection: frontend=python mode=forced`).

Per posture, boot `c`'s moments (UTC) and its boot time:

| Posture | docker run | booted | guided start → done | stopped | Boot (s) |
| --- | --- | --- | --- | --- | --- |
| Qwen3.8, published | 2026-12-20T22:57:33Z | 2026-12-20T23:00:10Z | 23:00:10Z → 23:00:24Z | 2026-12-20T23:00:34Z | 157 |
| Qwen3.8, target | 2026-12-20T23:16:02Z | 2026-12-20T23:19:45Z | 23:19:45Z → 23:19:48Z | 2026-12-20T23:19:58Z | 223 |
| Qwen4, published | 2026-12-20T23:37:01Z | 2026-12-20T23:42:05Z | 23:42:05Z → 23:42:07Z | 2026-12-20T23:42:17Z | 304 |
| Qwen4, target | 2026-12-21T00:00:46Z | 2026-12-21T00:07:05Z | 00:07:06Z → 00:07:08Z | 2026-12-21T00:07:18Z | 379 |
| Gemma 4, published | 2026-12-21T00:27:02Z | 2026-12-21T00:29:44Z | 00:29:45Z → 00:29:55Z | 2026-12-21T00:30:02Z | 162 |
| Gemma 4, target | 2026-12-21T00:49:06Z | 2026-12-21T00:51:48Z | 00:51:49Z → 00:51:59Z | 2026-12-21T00:52:06Z | 162 |

## The cause, read from the tag's bytes

The three red answers are the same bytes, `{"verdict": "yes", "tone": "casual"}`: valid
against the schema (`GUIDED_JSON` green — the grammar bound the answer) and spaced
after the separators, which `disable_any_whitespace` forbids on the JSON path. The
chain at `v0.36.0rc1`, each line read with `git show` at this verdict's generation:

1. The recipes' Qwen serve lines set `VLLM_USE_RUST_FRONTEND=1` and the Qwen target
   postures and the Qwen3.8 published posture configure parsers (the table). On the
   Rust chat path every request's output processors build one output grammar:
   `rust/src/chat/src/lib.rs:374` `let grammar = output_processors[0].build_output_grammar()?;` and, on the xgrammar backend,
   `:378` applies it to the request: `StructuredOutputBackend::Xgrammar => apply_output_grammar(&mut text_request, grammar)?,`.
2. The combined parser declines only when no parser is configured at all —
   `rust/src/parser/src/unified/combined.rs:88` `if self.reasoning.is_none() && self.tool.is_none() {` — so with a
   reasoning parser alone and no tools in the request, the request's own answer
   constraint becomes the visible format (`:105` `calls.or_else(|| ctx.answer.cloned())`)
   and is built into a structural tag.
3. Applying the grammar replaces the request's structured outputs with that tag —
   `rust/src/chat/src/output/structural_tag.rs:127` `// Overwrite any existing structured output settings with the structural tag constraint.` then `:128-129`
   `Some(StructuredOutputsParams::structural_tag(structural_tag));`. The JSON schema is gone from the request; the switch
   `disable_any_whitespace` is a field of the server's configuration, not of the
   request, and the structural tag carries no whitespace option (`disable_any_whitespace: bool = False`, the
   switch's definition).
4. The engine's xgrammar backend honours the switch only on the JSON branches —
   `vllm/v1/structured_output/backend_xgrammar.py:139` `separators = (",", ":") if self.disable_any_whitespace else None`
   and `any_whitespace=not self.disable_any_whitespace` at `:143` and `:149` — and
   the structural-tag branch takes none: `:184` `ctx = self.full_vocab_compiler.compile_structural_tag(grammar_spec)`.
   The tag compiles with xgrammar's default whitespace, and the answer is spaced.
5. The Python path composes a structural tag only when the request carries tools
   (`vllm/parser/abstract_parser.py:510` `if tool_parser is None or not request.tools:`), so the Python-served
   postures keep the JSON grammar and the switch; and the Rust path with no parser
   configured (the Qwen4 published posture) declines at step 2. That is the
   six-posture discriminator: compact exactly where no parser is configured.

On upstream main (`cde8b75cbcdb`, 2026-12-19) the lines are the same: of the six
files, 1 changed between the tag and main (`rust/src/parser/src/unified/combined.rs`)
and none of the cited lines moved. There is no upstream fix to adopt.

## The reproduction (offline, the image's own xgrammar)

The image's toolchain lists `xgrammar 0.2.9` (the leg's preflight census);
the reproduction installs the same version on this machine and compiles the same
schema the four ways a request can reach the engine, then asks each grammar whether
it accepts and completes on the spaced and the compact forms of the leg's answer,
over a crafted vocabulary:

- `JSON_COMPACT`: `compile_json_schema(schema, any_whitespace=False,
  separators=(",", ":"))` — the engine's JSON path with the switch on
  (`backend_xgrammar.py:139-144`).
- `JSON_DEFAULT`: `compile_json_schema(schema)` with the library's defaults — the
  JSON path with the switch off.
- `TAG`: the schema wrapped in the structural-tag form the Rust frontend sends
  (`StructuralTag::new(format).to_json_string()`), compiled with
  `compile_structural_tag` — the engine's structural-tag path (`:184`), which
  passes no whitespace option.
- `TAG_SEQ`: the same tag behind the reasoning separator sequence the reasoning
  parser wraps the answer with (`rust/src/parser/src/reasoning/delimited.rs`,
  `wrap_visible_format`).

The script and its log are in `reproduction/`.

| Grammar | Form | Accepted | Completed | Expected |
| --- | --- | --- | --- | --- |
| JSON_COMPACT | SPACED | False | False | expect=(False, False) |
| JSON_COMPACT | COMPACT | True | True | expect=(True, True) |
| JSON_DEFAULT | SPACED | True | True | expect=(True, True) |
| JSON_DEFAULT | COMPACT | True | True | expect=(True, True) |
| TAG | SPACED | True | True | expect=(True, True) |
| TAG | COMPACT | True | True | expect=(True, True) |
| TAG_SEQ | SPACED | True | True | expect=(True, True) |
| TAG_SEQ | COMPACT | True | True | expect=(True, True) |

`XGR_REPRO: 0 failed`: only the JSON grammar compiled with the switch rejects the spaced
bytes; the structural tag accepts them. The leg's three red answers are what that
tag lets through.

## The rates on this leg's `b` boots

The battery's four rate lanes ran again on every posture (tokens per second, the
mean of two runs; the cells' definitions are
[the stock-baseline bank](../2026-12-20-p0-stock-baseline/VERDICT.md)'s):

| Posture | solo | aggregate | prefill 8K | prefill 32K |
| --- | --- | --- | --- | --- |
| Qwen3.8, published | 27.979 | 86.2665 | 2210.67 | 2581 |
| Qwen3.8, target | 83.864 | 217.476 | 2162.46 | 2310.15 |
| Qwen4, published | 72.143 | 222.549 | 5442.44 | 6340.88 |
| Qwen4, target | 138.549 | 293.699 | 4918.27 | 5331.57 |
| Gemma 4, published | 10.3055 | 40.723 | na (runs 0) | na (runs 0) |
| Gemma 4, target | 10.256 | 37.7415 | 2207.83 | 1656.07 |

The fourth red is the stock-baseline bank's by-design cell, unchanged: `RATES_gemma-4-31b_tp2_published-b: FAIL n_ok=4 of 8 first=prefill8k_run1 completed=0 failed=2 rate=na err=Bad Request max_model_len=5120 input_len=8192` — the published gemma posture's recipe window is 5,120 tokens, and the 8K and
32K prefill prompts are refused before generation (`Bad Request`). Its solo and
aggregate cells ran green.

## What follows

Nothing is patched in P0: the lane measures stock, and a fix ships only at a gated
rung with its cause proven, and — by the owner's upstream-alignment directive, which
makes global vLLM the first lookup for every fix — only what upstream does not
already carry. The finding is recorded for a later phase's
rung, contribution-ready in its minimal form: the request's whitespace switch has no
carrier on the structural-tag path, and the candidate delta is to carry it — the
engine's structural-tag branch compiled with the switch's separators, or the request's
own JSON constraint kept when the composed grammar covers the answer alone. The
decision belongs to the phase that takes the serving stack; the measurement here is
the reference it compares against.

Next in the plan: P0.4, the gemma reference posture (D-23) — the recipe's
instruction-tuned checkpoint measured on this host beside the base postures.

## The twin

Before the leg, the whole-runner twin ran twice over the same runner bytes
(sha256 `020ac79ffbaf`, the file under `--script`, proven equal to the leg's
`runner_sha256.txt` by the staging script): runs 23 and 24, each `TWIN: 93 ok, 0 failed`, the two
logs byte-identical (sha256 `aec622f302cc`), the positive arms — the whole runner,
the guided checks among them — green with every defect arm seen. The logs are in
`twin/`.

## Evidence layout

- `leg5/`: the leg's directory as the host wrote it — per posture `posture.txt`,
  `a/` (identity, the output battery, the non-text lane), `b/` (the rate lanes),
  `c/` (the guided boot: `serve.log`, `config_census.txt`, `engine_config_line.txt`,
  `guided/` with every request, response and HTTP code) — plus `preflight/`, `close/`,
  and, at the leg's root, timeline.txt, stdout.log (the runner's log),
  host-manifest.md5,
  commit.txt (`ac604ae1252dec6f3a2e9bb8808c26c97fb88c35 2026-12-21T00:47:44+02:00 [Tools][XPU-Fork] Add the guided-output lane and the cards' sampling recipes`), runner_sha256.txt.
- `twin/`: the two twin logs and the runner sha they ran.
- `reproduction/`: `xgr_repro.py` and its log.
- `SHA256SUMS`: every file of the bank, written last, no self-line.
- The masks this bank's bytes passed: the redaction note beside it,
  `results/REDACTION-2026-12-21-p0-guided-lane.md`.
