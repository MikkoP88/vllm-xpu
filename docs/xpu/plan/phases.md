# Phases

The execution plan, phase by phase. Every phase has a purpose, its inputs,
its steps, its outputs, the tests and validations it runs, and the gate it
must pass before the next phase starts. A runtime change happens only inside
a phase's gated legs ([rules.md](../rules.md) L22). The current position is
in [status.md](../status.md).

Conventions used below:

- A **series patch** is one upstream-path commit with a bracket-tagged
  subject, its test, and its document ([workflow.md](../workflow.md)).
- A **leg** is one run of a battery on the hardware host, banked under
  `results/` ([validation.md](../validation.md)).
- The **stock baseline** is the P0.3 bank of the unpatched tag.
- The **predecessor's bars** are the numbers in
  [registry/reference-numbers.md](../registry/reference-numbers.md).
- **All three models** means `Qwen/Qwen3.8-27B-FP8`, `Qwen/Qwen4-35B-A3B`,
  and `google/gemma-4-31B` (the base checkpoint, D10).

## P0: Foundation (no patch lands)

### P0.0 Tag-freeze gate

- **Purpose.** Fix the base tag before anything is built on it.
- **Steps.** Check the public repository daily for the `v0.36.0` GA tag. When
  it exists: fetch it into the local upstream mirror, `git fetch upstream
  --tags`, and move `main` to it (`git rebase --onto v0.36.0 v0.36.0rc1
  main`; with no product patches yet only the fork commits and the two
  wiring commits replay). Re-read every census line that named rc1 bytes.
- **Output.** `main` on the GA tag; the ledger's base-tag line updated.
- **Gate.** `git describe --tags --abbrev=0 --match 'v[0-9]*'` prints
  `v0.36.0`; the gates are green; pushed to both remotes. Until the tag
  exists, rc1 is the base and nothing is certified on it (on 2026-12-19 the
  newest tags are `v0.36.0rc0` and `v0.36.0rc1`).

### P0.1 Census

- **Purpose.** Replace every `census pending` in the
  [alignment ledger](../registry/alignment-ledger.md) with the upstream read:
  file and line at the frozen tag, the state on `main`, the verdict, and the
  named gap (or "adopt upstream" / "retire").
- **Inputs.** The [predecessor inventory](../registry/inventory.md); the tag
  and `main` in the local mirror, fetched to the current head first; the
  predecessor's tree, read-only.
- **Steps.** For every ledger row: locate the upstream code that does the
  closest thing; diff the predecessor's unit against it; decide adopt,
  re-cut, or retire; name the gap by file and line. Specific items:

  1. The attention launch configuration site for the 2D prefill kernel and
     how the tuned configs of other backends are registered; where a table
     for this hardware would live.
  1. The warmup framework's entry points for a serialized boot warmup of
     tuned kernels (`vllm/model_executor/warmup/`).
  1. `XPU_ATTN` against the FA2 routes: the head-512 full prefill (not
     covered, `xpu_attn.py:104`) and the head-256 sliding prefill (covered;
     measured at P3).
  1. The graph capture path against the graph output safety and
     double-buffer units. It is not in the XPU runner, which at the tag is a
     62-line subclass of `GPUModelRunner`
     (`vllm/v1/worker/xpu_model_runner.py`): the capture is the generic
     runner's `capture_model` (`vllm/v1/worker/gpu/model_runner.py:1219`)
     behind the XPU platform's wrapper (`vllm/platforms/xpu.py:393-394`), and
     upstream runs the Qwen3.5 family on a breakable XPU graph by default
     (`vllm/models/qwen3_5/__init__.py:7`,
     `vllm/compilation/breakable_cudagraph.py`; the GDN core op breaks out of
     the capture, `vllm/_xpu_ops.py:948-952`). The census decides which of
     the predecessor's two units that implementation already covers.
  1. Upstream's XPU MTP fixes against the spec-decode units, including how
     `num_speculative_tokens` greater than one reuses the draft layer.
  1. `XPUFp8W8A16BlockLinearKernel` against the predecessor's block
     checkpoint format; `XPUMxFp8LinearKernel` and `XPUMxFp4LinearKernel`
     against the weight-only postures; where the online methods of
     `vllm/model_executor/layers/quantization/online/` (`fp8_per_tensor`,
     `mxfp8`, `mxfp4`) dispatch on this hardware, and which linear backend
     `auto` resolves to for each.
  1. The KV-cache dtype registry against the MX KV engine's quantize,
     dequantize, and native decode paths: `CacheDType` and the
     `KV_CACHE_DTYPES` list (`vllm/config/cache.py`), the
     `KVCacheDTypeHandler` protocol and `register_kv_cache_dtype`, and the
     two readers upstream already wires (`is_known_kv_cache_dtype` in
     `vllm/v1/attention/selector.py`, `get_kv_cache_dtype_handler` in
     `vllm/v1/kv_cache_interface.py`). No handler is registered outside the
     tests at the tag, so the registry is the upstream seat for the MX KV
     dtypes, and the question is which handler methods the MX paths map to.
  1. `lmcache_integration/vllm_v1_adapter.py`, `OffloadingConnector`,
     `offloading/store_triggers/boundary.py`, and `ssm_conv_transfer_utils.py`
     against the adapter shadow, the mamba tier, and the two-head-size
     transfer.
  1. The per-file diff of the predecessor's Qwen4 package against
     `vllm/models/qwen4_exp/xpu/`, and
     `vllm/models/qwen4_exp/xpu/host_staged_embedding.py` and
     `vllm/models/qwen4_exp/xpu/ngram_embedding.py` against the n-gram
     table host offload.
  1. The kernels package 0.1.18's operation inventory against the five
     kernel kits.
  1. The official LMCache 0.5.8 XPU wheel against the four wheel patches.
  1. Why upstream's recipe requires `--enforce-eager` on this hardware: the
     recipe's own sentence on its Intel XPU block ("`--enforce-eager` is
     required on this backend"), the related issues and PRs, and the capture
     limits of the breakable XPU graph at the tag (item 4). Done
     (2026-12-19): the sentence is the state of an image older than the
     graph default of PR #51600, which is in the tag's history; the stock
     posture and its capture limits are recorded in the ledger
     ([alignment-ledger.md](../registry/alignment-ledger.md#the-stock-posture-at-the-tag)).
  1. The XPU recipe posture upstream publishes for `Qwen/Qwen3.8-27B` on
     `arc_pro_b70` (read 2026-12-19: the base BF16 checkpoint,
     `--tensor-parallel-size 4 --enforce-eager`, `VLLM_USE_RUST_FRONTEND=1`,
     `--enable-auto-tool-choice --tool-call-parser qwen3_coder
     --reasoning-parser qwen3 --mm-encoder-tp-mode data`): what each flag is
     for at the tag, which of them the two-card host keeps, and why the
     recipe names the base checkpoint and not the FP8 one. Done (2026-12-19),
     the same ledger section (the serve-flags table and the variant read).
  1. The XPU supported-models page at the tag
     (`docs/models/hardware_supported_models/xpu.md:76-88`), which the plan
     had not cited: it lists `Qwen/Qwen4-35B-A3B-FP8`, tested upstream on
     four Arc Pro B60 at `--tensor-parallel-size 4` and two Arc Pro B70 at
     `--tensor-parallel-size 2` with a BF16, FP8, or NVFP4 KV cache, and
     `google/gemma-4-31B-it` (BF16, online FP8), the instruction-tuned
     twin of the fork's base target; it names no `Qwen/Qwen3.8-27B`, so the
     recipe site is that model's only upstream source. The NVFP4 read is
     done (2026-12-19, D-19): the tag's NVFP4 paths on XPU are software
     format conversions (the Qwen4 attention's NVFP4 KV cache,
     `vllm/models/qwen4_exp/xpu/qsa.py:235-246` and
     `vllm/models/qwen4_exp/xpu/ops/qsa_nvfp4.py`: packed E2M1 data with
     E4M3 block scales, dequantized in the attention kernel; the n-gram
     tables, `vllm/models/qwen4_exp/xpu/host_staged_embedding.py:101-108`),
     tested on one Arc Pro B70
     (`.buildkite/intel_jobs/models_language_intel.yaml:5-28`); no NVFP4
     linear kernel is registered for XPU
     (`vllm/model_executor/kernels/linear/__init__.py:642-663`), and the
     online shorthands `nvfp4_per_token` and `nvfp4_weight_only` name
     Blackwell and the platform's W4A16 kernel
     (`vllm/config/quantization.py:312-321`). Recorded in the ledger row
     XP-15 ([revalidation.md](revalidation.md#the-nvfp4-verdict)). No NVFP4
     lane opens (L14, D11).

- **Output.** The ledger with no pending row; the
  [environment registry](../registry/env-registry.md) and
  [naming.md](../naming.md) confirmed or corrected.
- **Gate.** Every row names file and line at the tag and the state on
  `main`; `python tools/vllm-xpu/validate_docs.py` is green; committed as a
  fork commit.

### P0.2 Build spike

- **Purpose.** Prove the build path and the stock image before anything is
  patched.
- **Inputs.** A clean checkout at the frozen tag; a Linux host with Docker
  and the Intel driver.
- **Steps.** Author the boot-and-generate runner
  (`tools/vllm-xpu/run_boot_generate.sh`) and prove it with its whole-runner
  twin (`run_boot_generate_twin.sh`) before any run on the hardware host
  (L19). Build the unpatched tree with `tools/vllm-xpu/build.sh`; record
  build time, disk use, and the toolchain listing; boot each of the three
  models in upstream's recipe posture on the hardware host; run one real
  generation on each; probe the oneCCL allreduce cliff in the TP2 ring
  posture; try the Qwen3.8 posture with and without `--enforce-eager` and
  record what each does.
- **Output.** The stock image `vllm-xpu:<tag>-<sha8>`; the bank
  `results/<date>-p0-build-spike/` with the verdict, the times, the
  listings, and the eager comparison.
- **Gate.** The stock image boots, serves, and generates once per model; the
  bank is complete. If the source build fails or is impractical, the cause
  is analyzed from the build bytes and the fallback (the official wheel plus
  in-tree patches installed over it) is recorded with its own proof before
  P2 starts.

### P0.3 Stock baseline battery

- **Purpose.** Measure stock upstream at the tag: the first comparison for
  every later phase, and the correctness reference for the whole fork.
- **Inputs.** The stock image; the battery runner
  (`tools/vllm-xpu/run_battery.sh`) with its whole-runner twin
  (`run_battery_twin.sh`), proven both ways and green twice (L19).
- **Steps.** For each model, with fresh boots per measurement: boot and
  identity, serve, the output battery (the fixed prompt set with per-prompt
  seeds, the sampled face at each card's own sampling recipe, L24) whose
  outputs become the reference bytes, decode single and
  aggregate (token-true), prefill at 8K and 32K, and boot time. Two posture
  sets are measured on the stock image: the posture upstream publishes for
  the model (for Qwen3.8 its recipe's Intel XPU configuration, whose one
  stated requirement is `--enforce-eager`, plus the recipe page's MTP note,
  `--speculative-config` with method `mtp` and three speculative tokens; for
  Qwen4 the FP8 checkpoint at `--tensor-parallel-size 2`, which upstream's
  supported-models page says it tests on two Arc Pro B70; for gemma the
  base checkpoint `google/gemma-4-31B`, whose only upstream reference is
  the recipe of its instruction-tuned twin, so it has no upstream baseline
  of its own: the battery drives it with plain-text completion prompts,
  because the base checkpoint carries no chat template, and records the
  decision whether an explicit `--chat-template` (`chat_template` in
  `vllm/entrypoints/common/cli_args.py:88`) is ever used — decided
  2026-12-20: the gemma postures pass
  `examples/tool_chat_template_gemma4.jinja`, upstream's own file for the
  architecture, for the non-text lane and the guided-output lane), and the
  fork's
  target posture on the stock image (the FP8 checkpoint,
  `--kv-cache-dtype fp8`, MTP with three draft tokens), so that every later
  phase compares against stock in the posture it changes. The NVFP4 KV
  cache is not measured (L14). The non-text lane (one image, one video per
  model with a vision tower) runs once per model. Record the GPU state and
  the kernel log before and after. The guided-output lane (D-22) runs
  once per posture, on a boot of its own with the posture's arguments
  and the serve line's
  `--structured-outputs-config '{"backend":"xgrammar","disable_any_whitespace":true}'`
  (the backend named, because under `auto` the engine logs nothing of
  the one it chose): a JSON schema, a regular expression and a choice
  list through the chat endpoint, each answer judged from its bytes
  against its grammar, and the configuration census against the named
  backend. It slots in after the stock-baseline bank: its first run is
  a leg of its own, the whole battery at the cards' sampling recipes,
  banked beside the stock baseline.
- **Output.** `results/<date>-p0-stock-baseline/`: the verdict, the rates,
  the reference outputs with checksums, the toolchain listing; the
  guided-output lane's leg under `results/<date>-p0-guided-lane/`.
- **Gate.** The bank is complete and every lane has a recorded result (green,
  or red with its cause). The baseline table is added to
  [registry/reference-numbers.md](../registry/reference-numbers.md).
- **Capability check.** Every lane is read against the checkpoint's own
  card and the tag's registrations before it runs (L24, D-21): the
  matrix of the three served checkpoints is in
  [revalidation.md](revalidation.md#the-model-cards), and a lane added
  later is checked against it.

### P0.4 The gemma reference posture

- **Purpose.** Measure once, on the stock image, the recipe's own gemma
  checkpoint `google/gemma-4-31B-it` in the posture upstream publishes for
  it on XPU: the architecture's validated baseline on this card (the XPU
  page's row, BF16/Online FP8; the recipe, verified on `arc_pro_b70`), the
  fork's reference for the base checkpoint (D-20, D-23), and the proof on
  this host that the non-text route answers with the model it was made for.
- **Inputs.** The host's `gemma4-31b-it` checkpoint; the battery runner
  with a seventh posture, reached only through `VLLM_TEST_XPU_POSTURES`,
  and its whole-runner twin green twice (L19).
- **Steps.** The published gemma posture's arguments and the recipe's
  tool-call and reasoning parsers on the `-it` checkpoint: the output
  battery, the non-text lane judged as a
  description (the two answers differ and neither is a loop), a text-only
  chat control per gemma posture (the base postures' control recorded as
  the loop it is), and the rate lanes; the three gemma postures in one leg.
- **Output.** `results/<date>-p0-gemma-reference/`.
- **Gate.** The `-it` posture's non-text answers are descriptions; the
  base postures' controls are recorded with their cause; the bank
  complete, its rows added to
  [registry/reference-numbers.md](../registry/reference-numbers.md).

## P1: Repository, governance, tooling (no runtime change)

- **Purpose.** Make the fork a place any agent or person can continue from:
  the governance set, the tools, the gates, the first commits.
- **Steps.** The documents under `docs/xpu/`; the tools under
  `tools/vllm-xpu/` (build, CI test runner, patch series, doc validation,
  leak sweep, legacy sweep, citation check); the wiring commits to upstream
  files, each one line: the `typos` exclude entry for the verbatim
  directives (`pyproject.toml`, XP-19), then the index wiring (root
  `AGENTS.md`, `docs/.nav.yml`, `mkdocs.yaml`, XP-00) as the series' last
  commit; the untracked local layer reduced to machine-local facts.
- **Output.** Everything in the "Where things live" table of
  [README.md](../README.md).
- **Gate.** `pre-commit run`, `python tools/vllm-xpu/validate_docs.py`,
  `tools/vllm-xpu/leak_sweep.sh`, `tools/vllm-xpu/legacy_sweep.sh`,
  `python tools/vllm-xpu/check_citations.py`, and
  `tools/vllm-xpu/patch_series.sh verify <tag>` are all green, and every
  gate's twin (`patch_series_twin.sh`, `validate_docs_twin.sh`,
  `leak_sweep_twin.sh`, `legacy_sweep_twin.sh`, `check_citations_twin.sh`)
  is green twice with byte-identical output; the first commits are pushed
  to `origin` and, once the owner has created it, to the GitHub fork.

## P2: Platform, graph, and scheduler core

- **Purpose.** The runtime core that made the predecessor faster without
  speculation: the platform's residual behavior, XPU graph capture safety
  and replay, the lookup and scheduler paths.
- **Ledger IDs.** XP-03, XP-04; the elision and memoization units and the
  yield and async units ([registry/env-registry.md](../registry/env-registry.md))
  land here as code, without knobs, where the census proves them.
- **Inputs.** The census rows (item 4, upstream's breakable XPU graph); the
  stock baseline; the eager comparison of P0.2; the graph suite.
- **Steps.** One series patch per proven gap, each with its unit test under
  `tests/v1/worker/` or `tests/platforms/`, collected by an Intel job under
  `.buildkite/intel_jobs/`. Measure the graph capture and replay behavior of
  the tag's own toolchain with the graph patches off, so the two are never
  confounded. The reference is that behavior, not eager execution: upstream
  captures a breakable XPU graph for the Qwen3.5 family by default
  (`vllm/models/qwen3_5/__init__.py:7`), selected through `cudagraph_mode`
  and `use_breakable_cudagraph` (`vllm/config/compilation.py:767`,
  auto-enabled on XPU at `vllm/config/vllm.py:192-193` and `:978-1000`).
- **Tests and validation.** Upstream suites `graph`, `v1`, `server` in the
  image; the dense battery on `Qwen/Qwen3.8-27B-FP8`; one on and off leg
  per patch on the same image with fresh boots; the stock graph behavior
  measured here with the patches off.
- **Gate.** Boot time at or below the stock baseline plus the warmup the
  census attributes to XP-01; decode single at or above the predecessor's
  34.36 tok/s; prefill 8K and 32K at or above 1939.7 and 1867.0 tok/s; no
  lane more than 5% below the better reference; greedy output byte-identical
  to the stock baseline; or every missing percent attributed by an ablation
  leg and banked.

## P3: Attention

- **Purpose.** The launch table and its serialized warmup, and the FA2
  routes where upstream has no equivalent.
- **Ledger IDs.** XP-01, XP-02.
- **Inputs.** The census of the launch configuration site and the warmup
  entry points; the eager comparison of P0.2; the stock gemma baseline of
  P0.3 (the battery runner is one for all models; the gemma-specific work
  is P9's).
- **Steps.** XP-01 as one patch: the tuned table for the 2D prefill kernel
  in the form upstream's other backends register tuned configs, with the
  warmup that makes a tuned kernel's first compile safe, paid once per image
  rather than once per boot if the measurement proves it. XP-02: the
  head-512 route against the tag's attention code; the head-256 sliding case
  measured against `XPU_ATTN` and kept only where faster.
- **Tests and validation.** Kernel tests under `tests/v1/attention/` and
  `tests/kernels/`; the suites `v1` and `server`; the gemma battery (the
  five-to-one head-512 and head-256 mix that motivated the routes); the
  Qwen3.8 output battery; time to first token under concurrent long prefill;
  the engine watchdog class proven absent by a full 32K-token face.
- **Gate.** The gemma battery green at the predecessor's bars (located from
  its banks with their checksums recorded); prefill and decode bars of P2
  held; no watchdog reset in any leg; boot time within the P2 gate.

## P4: Recurrent layers, multi-token prediction, and spec decode

- **Purpose.** MTP at the predecessor's rates with upstream's fixes adopted,
  the recurrent-layer metadata path, and the scheduler pieces.
- **Ledger IDs.** XP-05, XP-06.
- **Inputs.** The census of upstream's XPU MTP fixes and the draft layer's
  reuse for more than one draft token; the draft memory measurements.
- **Steps.** Adopt the upstream fixes; re-cut only the deltas the census
  proved; the speculator capture and the attention splits as one patch each
  or merged by mechanism; the metadata fast path and the scheduler tail
  split where proven.
- **Tests and validation.** Spec-decode tests under `tests/v1/spec_decode/`
  and `tests/models/`; the suite `v1`; the MTP lane on Qwen3.8 with three
  draft tokens: acceptance rate, read from upstream's own counters
  (`vllm:spec_decode_num_accepted_tokens` over
  `vllm:spec_decode_num_draft_tokens`,
  `vllm/v1/spec_decode/metrics.py:200-201`), decode rate, draft memory at
  boot, and greedy output byte-identical with speculation on and off; the
  concurrent long-prefill TTFT case.
- **Gate.** Decode single at or above 84.56 tok/s and aggregate at or above
  280.23 tok/s with three draft tokens; draft memory at or below the
  predecessor's 0.93 GiB; greedy output byte-identical; no regression in the
  no-speculation lanes.

## P5: Quantization lanes

- **Purpose.** The quantization menu on both axes for every model: FP8,
  MXFP8, MXFP4, and the mixed K8/V4 MX scheme on online quantization and on
  the KV cache ([rules.md](../rules.md) L14).
- **Ledger IDs.** XP-07, XP-09, XP-10, XP-11.
- **Inputs.** The census of the tag's linear kernels and online quantization
  dispatch; upstream's online quantization doc
  (`docs/features/quantization/online.md`) and schema
  (`vllm/config/quantization.py`); `register_kv_cache_dtype` and
  `KVCacheDTypeHandler`; the predecessor's oracle and canary banks.
- **Steps.** Adopt the tag's kernels where the census shows coverage. Name
  every online posture the way the tag does (the table below). The MX KV
  dtypes registered as `mxfp8`, `mxfp4`, and `mx_k8v4` handlers with
  quantize, dequantize, and decode in the attention backend, not in a
  source transform, and each is also added to the attention backend's
  `supported_kv_cache_dtypes` (`vllm/v1/attention/backends/xpu_attn.py:71-77`),
  the list upstream's backends declare; the kernel kits the census proves
  needed are deferred to P8 and the lanes run on the kernels package's
  operations until then.
- **Tests and validation.** Unit tests for every handler, extending
  upstream's `tests/config/test_kv_cache_dtype.py` (round trips, per head
  and per tensor strides, the floor canaries); the suites
  `quantization`, `w8a8-fp8-linear`, `compressed-tensors-fp8`; the posture
  matrix per model, each posture with its oracle from the predecessor's
  banks and its decode and prefill rates:

  | Axis | Posture | How it is named at the tag |
  | ---- | ------- | --------------------------- |
  | Weights | FP8 checkpoint | `Qwen/Qwen3.8-27B-FP8`: the checkpoint's own quantization config selects the method; the tag's XPU FP8 linear kernels are `XPUFp8BlockLinearKernel` and `XPUFp8W8A16BlockLinearKernel` |
  | Weights | FP8 online | `--quantization fp8_per_tensor` (per-tensor weights and activations); `fp8_per_block` and `fp8_per_channel` are the tag's other FP8 shorthands |
  | Weights | MXFP8 online | `--quantization mxfp8` (weights and activations; the tag's doc names a weight-only fallback where the hardware has no W8A8 kernel) |
  | Weights | MXFP4 online | `--quantization mxfp4` (weights; the activation dtype follows the linear backend the platform picks, pinned with `--linear-backend`) |
  | KV cache | FP8 | `--kv-cache-dtype fp8` (`fp8_e4m3`) |
  | KV cache | MXFP8 | `--kv-cache-dtype mxfp8` (XP-09) |
  | KV cache | MXFP4 | `--kv-cache-dtype mxfp4` (XP-09) |
  | KV cache | Mixed K8/V4 | `--kv-cache-dtype mx_k8v4` (XP-09) |
  | Both | FP8 and FP8 | The FP8 checkpoint with `--kv-cache-dtype fp8` |
  | Both | MXFP8 and MXFP8 | `--quantization mxfp8` with `--kv-cache-dtype mxfp8` |
  | Both | MXFP4 and MXFP4 | `--quantization mxfp4` with `--kv-cache-dtype mxfp4` |
  | Both | FP8 and mixed | The FP8 checkpoint with `--kv-cache-dtype mx_k8v4` |

  The three MX KV cache dtypes are not members of the tag's `CacheDType`
  (`vllm/config/cache.py` lists `fp8`, the TurboQuant and Octave schemes,
  NVFP4, and the per-head integer dtypes); the fork registers them through
  `register_kv_cache_dtype` (XP-09), under names formed on upstream's own
  pattern for a scheme with K and V widths (`turboquant_k8v4`,
  `octave_k3v4`): scheme, underscore, the widths.

  The predecessor's online FP8 lane was `--quantization fp8` on the base
  checkpoint, which at the tag is deprecated, not raising:
  `Fp8Config.get_config_filenames` returns an empty list
  (`vllm/model_executor/layers/quantization/fp8.py:153-154`), and the
  loader's empty-list branch resolves `fp8` to `fp8_per_tensor` with a
  warning (`vllm/model_executor/model_loader/weight_utils.py:347-357`); the
  raise `Cannot find the config file` at `weight_utils.py:382` and the
  constructor's at `fp8.py:107-112`, which names `fp8_per_tensor`, sit past
  the checkpoint's config-file search the empty list skips and are never
  reached online (the build spike's erratum,
  results/2026-12-19-p0-build-spike/VERDICT.md). The fork names
  `fp8_per_tensor`, the per-tensor method the
  v0.30.0 base served (`Fp8PerTensorOnlineLinearMethod`, selected at
  `fp8.py:192-195` there; `vllm/model_executor/layers/quantization/online/fp8.py:205`
  at the tag). The weight-only variants of the MX
  schemes are expressed through the tag's own surfaces, never a new
  environment variable: an explicit `activation: null` in
  `--quantization-config` (an omitted activation is the scheme's default,
  `vllm/config/quantization.py:116`), `--linear-backend`, or
  `--kernel-config` with `linear_backend_per_quant`
  (`docs/features/quantization/online.md`).

  The LMCache seats in the MX postures (L15), including the mixed-scheme
  hang the predecessor deferred. NVFP4 stays closed by the owner's directive
  (L14, D11); upstream's NVFP4 KV cache inside its Qwen4 XPU port is a
  software format conversion, read at the census (P0.1 item 14) and
  recorded, never re-cut.
- **Gate.** The twelve postures green on every model, each at its oracle; no
  lane more than 5% below its FP8 reference; the LMCache seats in the MX
  postures green or banked open with the measurement and the root cause.

## P6: Prefix caching and LMCache

- **Purpose.** LMCache support for every model in every posture (L15), with
  the hybrid (recurrent plus attention) tier the predecessor built, re-cut
  as the minimal diff against the tag's integration and offloading
  connector.
- **Ledger IDs.** XP-12, XP-13, XP-14, XC-01.
- **Inputs.** The census of the adapter, the offloading connector, the
  boundary store trigger, and the conv-state transfer utilities.
- **Steps.** Adopt the connector design; re-cut the adapter delta; the
  mamba tier against the boundary trigger, with a denser capture where the
  structural miss of short shared prefixes is proven; the two-head-size
  transfer and the format detection where the tag lacks them; the LMCache
  wheel patches re-diffed against the official 0.5.8 XPU wheel.
- **Tests and validation.** Connector tests under
  `tests/v1/kv_connector/`; the suites `v1` and `server`; the LMCache
  battery per model and posture: store, lookup, and hit counters move, the
  external hit rate read from its own field, the shared-prefix legs
  (including the short-prefix case the predecessor measured as a structural
  miss), the churn and load proofs; LMCache off by default in every other
  lane.
- **Gate.** The LMCache seats green on every model in the FP8 posture and
  in the MX postures; the short shared prefix served from the cache or the
  miss banked with its measurement and root cause; no regression in the
  lanes with LMCache off.

## P7: Qwen4

- **Purpose.** The second target model at the predecessor's quality on the
  new base, with upstream's XPU port adopted.
- **Ledger IDs.** XP-15 to XP-18.
- **Inputs.** The per-file census of the predecessor's package against
  `vllm/models/qwen4_exp/xpu/`; the stock baseline of P0.3 in upstream's
  tested posture (the FP8 checkpoint on two Arc Pro B70 at
  `--tensor-parallel-size 2`, `docs/models/hardware_supported_models/xpu.md`).
- **Steps.** Residual deltas only; the expert offload, the n-gram table host
  offload, and the draft quantization as separate patches where the census
  proves upstream lacks them; the telemetry unit stays a tool.
- **Tests and validation.** Tests under `tests/models/qwen4_exp/` next to
  the tag's; the suites `v1`, `server`, `quantization`; the Qwen4 battery:
  boot, serve, the output battery, the quantization matrix of P5, the MTP
  lane, the LMCache seat, the non-text lane, decode and prefill rates.
- **Gate.** Every Qwen4 lane green at the predecessor's certified bars; no
  regression on the other two models (the shared code paths are re-run).

## P8: Kernels package and skinny GEMM

- **Purpose.** The kernel kits that remain needed after the census, as a
  series on the kernels package under the same repository flow.
- **Ledger IDs.** XK-01 to XK-05, XP-08.
- **Inputs.** The operation inventory of the kernels package 0.1.18.
- **Steps.** Only for a proven gap: a local mirror of the kernels repository,
  a fork, a clean series; each kit with its oracle tests; the skinny-M
  dispatch patch in this repository where the wrappers need it.
- **Tests and validation.** Kernel oracle tests (the bands the predecessor
  banked: the GEMM variants, the fragment and layout cases); the lanes that
  use each kit re-run; the suites that cover linear layers.
- **Gate.** Each needed kit lands with green oracle tests on 0.1.18; every
  kit not needed is retired in the ledger with its cause.

## P9: Gemma and non-text lanes

- **Purpose.** The third model on the new base, and non-text serving on all
  three (L16).
- **Inputs.** The gemma checkpoint `google/gemma-4-31B`, the base model
  (D10 in [README.md](README.md), directive D-20); the stock baseline of
  P0.3.
- **Steps.** The base model in the posture P0.3 fixed: plain-text
  completion prompts (the base checkpoint has no chat template), driven
  with upstream's recipe for its instruction-tuned twin
  (`recipes/models/Google/gemma-4-31B-it.yaml`) as the architecture-level
  reference only: the recipe's tool-call and reasoning parsers belong to
  the twin and are not used, its chat template routes the non-text lane and
  the guided-output lane (the decision P0.3 recorded; the base release ships
  none), while
  `--language-model-only` is the recipe's text-only option and the vision
  tower is served through the multimodal path; the repetition baselines
  re-derived on the stock image; the vision and video lanes per model with
  real media.
- **Tests and validation.** The gemma battery: boot, serve, the output
  battery, decode and prefill rates, the quantization matrix of P5, the
  LMCache seat; the non-text lane per model: image
  generations, video generations, the output battery face with media, and
  the text-only face unchanged.
- **Gate.** The gemma lanes and the non-text lanes green on every model.

## P10: Certification

- **Purpose.** The first certificate of the fork.
- **Steps.** The professionalization sweep on the final bytes (docs current,
  every patch documented, every ledger row landed or retired, the tooling
  lint-clean); `patches/` generated with `tools/vllm-xpu/patch_series.sh gen
  <tag>` and verified; the all-models battery on the candidate image; the
  currency check tool written and green; the release branch
  `rel/xpu-v<tag>-b70-cert1`, the image tag `vllm-xpu:<tag>-b70-cert1`, the
  changelog entry under `docs/xpu/changelog.md`.
- **Tests and validation.** The certification gate: one line per lane per
  model (boot, serve, the output battery, every quantization posture on both
  axes, MTP, every LMCache seat, the non-text lane, the guided-output lane
  of D-22), `CERT_CUT_ALLOWED` only
  when all are green.
- **Gate.** `CERT_CUT_ALLOWED` with the enumeration in the bank; the docs
  point at the certified image; pushed to both remotes.

## Continuous: the rebase rung

At every new upstream release tag
([workflow.md](../workflow.md), the rebase rung): fetch the tag, rebase,
check every retirement condition, regenerate `patches/`, build, run the
stock and patched batteries, bank, update the ledger and
[build.md](../build.md), push. Budget one to two days on the hardware per
tag; the first rebase after the first certificate is the proof of the
discipline.
