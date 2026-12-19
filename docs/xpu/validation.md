# Validation

What "validated" means in the fork, how a validation leg runs and is banked,
and the numbers a lane has to meet. The laws behind it are L7, L8, L9, L10,
L17, L18, L19, L22, and L23 in [rules.md](rules.md); the generic operating
procedure for the hardware host is [rig-manual.md](rig-manual.md).

## The ladder

Every change climbs as many rungs as its risk demands; a runtime change
climbs all of them before it lands (L22).

| Rung | What runs | Where | Required for |
| ---- | --------- | ----- | ------------ |
| Static | `pre-commit run` with upstream's hook set on the touched files | any checkout | every commit |
| Unit | The patch's own tests, without hardware | any checkout with the dependencies | every series patch |
| Twin | The whole-runner twin of a validation runner, proven both ways and green twice | a local shell with stubbed tools | every new or changed runner, before the hardware |
| Suites | Upstream's XPU hardware suites: `example`, `v1`, `server`, `w8a8-fp8-linear`, `quantization`, `compressed-tensors-fp8`, `graph` | the hardware host, inside the image | every image that carries a runtime change |
| Battery | The fork's battery for the model in the posture under test | the hardware host | every runtime change |
| Pair | The same battery with the patch on and off, same image, fresh boots | the hardware host | every performance claim |

## Measurement rules

Each rule is a measured failure class; the mechanism is in
[trap-laws.md](trap-laws.md).

1. A measurement leg never reuses a live engine. Its baseline needs a fresh
   boot. A battery-only leg may reuse a verified live engine on the same
   image and posture (L18).
1. Throughput counts real tokens. With speculative decoding on, a rate
   printed per step is not a rate per token; the numerator is the tokens
   actually produced.
1. An instrumented baseline is never the reference. Probes cost time; the
   reference is an uninstrumented run, and the change is proven by its own
   on and off pair on the same image.
1. A gate must be able to fail. A gate that passes when a file exists or a
   line is present also passes over a dead engine; every gate asserts a
   count of real successes greater than zero and is proven both ways.
1. A census reads its evidence after the event it measures. A log line that
   is emitted at first use cannot be read at boot time.
1. Same-context comparisons use per-prompt seeds, and greedy outputs are
   compared byte for byte.
1. Every count comes from two readers, and every set is sorted before it is
   printed into a record line.
1. A runner is run twice locally with byte-identical verdict lines before it
   is shipped, and the ship and the launch are separate calls with a
   checksum check between them.

## The battery

The battery is the set of lanes every certified model runs. The
certification gate prints one line per lane and `CERT_CUT_ALLOWED` only when
every lane of every model is green (L17).

| Lane | What it proves |
| ---- | -------------- |
| Boot and identity | The engine boots on the image under test; `/v1/models` names the model; the posture flags are the ones requested |
| Serve | Health, one real generation, the OpenAI-compatible endpoints |
| Output battery | The fixed prompt set with per-prompt seeds, compared against the banked reference outputs of the same model |
| Prefill and decode | Prefill at 8K and 32K tokens; single-request and aggregate decode, token-true |
| Speculative decoding | MTP with the model's draft tokens: acceptance, rate, and byte-identical greedy output against the non-speculative run |
| Quantization postures | The twelve postures of the P5 matrix: FP8, MXFP8, MXFP4, and the mixed K8/V4 MX scheme on online quantization and on the KV cache, and the four combined postures (L14), each with its oracle and floor canary |
| LMCache seats | LMCache on in the FP8 weights and FP8-KV posture, and in the MX postures once P5 has run (L15); store, lookup, and hit counters move |
| Non-text | Real image and video generations through the vision tower (L16) |
| Resource proof | Kernel-event and GPU-memory checks before and after the battery; no GPU fault during the leg |

## Bars

A phase compares its lanes against two references: the stock upstream
baseline at the same tag (banked at P0.3) and the predecessor project's
measured numbers. A lane may not regress by more than 5% against the better of
the two. The first certificate needs the predecessor's decode bars met, or
every missing percent attributed by an ablation leg.

The predecessor's numbers, for orientation only; they were measured against
upstream v0.35.0, not against this fork's base tag, and P0.3 re-measures stock
at the frozen tag before any patch lands.

| Measurement (Qwen3.8-27B-FP8, TP2, FP8 KV cache) | Upstream v0.35.0 stock | Predecessor fork |
| ------------------------------------------------ | ---------------------- | ---------------- |
| Decode, single request (tok/s) | 20.44 | 34.36 |
| Decode, 4 requests of 256 tokens, aggregate (tok/s) | 78.15 | 125.30 |
| Decode, single request, MTP with 3 draft tokens (tok/s) | not available at these flags | 84.56 |
| Aggregate, MTP with 3 draft tokens (tok/s) | not available at these flags | 280.23 |
| Prefill, 8K prompt (tok/s) | 1410.3 | 1939.7 |
| Prefill, 32K prompt (tok/s) | 1325.3 | 1867.0 |
| Boot time (s) | about 195 | about 630 |

The conditions and the full cell list are in
[registry/reference-numbers.md](registry/reference-numbers.md). The raw greedy
output was byte-identical across all four cells, which is the correctness bar
every performance patch is held to.

## Banks

A leg is banked at the moment it is validated (L9), under
`results/YYYY-MM-DD-<phase>-<slug>/`, born complete:

- `VERDICT.md`: the verdict, the posture as engine arguments, the image tag,
  the gate counts, and what is left open.
- The raw logs, force-added by path (`*.log` is ignored upstream).
- `SHA256SUMS`, generated last, covering every file in the bank except
  itself. The hash of an empty file in line one is the tell that the manifest
  hashed itself.

A bank is frozen once committed. A correction goes into a new bank that
quotes the refuting bytes; the old bank is never edited.

## Redaction

Before staging, the logs are censused for address classes and masked
byte-exactly with `perl -pi` (MSYS `sed` injects CRLF), and the bank carries
`results/REDACTION-<bank>.md` with the masked literals only, never the
values. The byte delta of the mask is proven (the line count is unchanged,
the character count grows by the expected amount) and the native CR count is
recorded. The leak sweep runs over the bank before the commit.

## The runner twin

A validation runner is a shell or Python program under `tools/vllm-xpu/`
that drives a leg, named in snake_case like upstream's own `tools/*.sh`
(`run_boot_generate.sh`, `run_battery.sh`, `run_ci_tests.sh`); its twin is
`<subject>_twin.sh` beside it. A runner takes its inputs as named arguments
or as environment variables of the `VLLM_TEST_XPU_` family
([naming.md](naming.md) rule 11), never as positional abbreviations, and
prints one verdict line per check, `<CHECK>_OK` or `<CHECK>: FAIL` with the
check named in uppercase, plus a final count line, so the twin can compare
the verdict lines byte for byte. A runner may also print an informational
line that carries a measurement (for example the graph mode the engine
reports); it is named after its check without `_OK` or `: FAIL`, is
deterministic under the stubs, and is never counted. Timings, container ids,
and logs go to the leg directory, never to stdout.

Before a runner touches the hardware it ships with its twin, which runs the
whole runner end to end against stubbed tools (a stub container runtime, a
stub HTTP client, a stub device monitor), with one arm per gate:

- The positive arm: the healthy path, every gate green.
- One negative arm per gate: the condition the gate checks is broken, and
  exactly that gate goes red.

The twin is itself proven both ways (an arm that is expected to fail does
fail) and is green twice with byte-identical verdict lines. The twin and its
output are banked with the leg.

The repository gates carry twins of the same shape, so a proof is repeated
and never remembered: `tools/vllm-xpu/patch_series_twin.sh`,
`validate_docs_twin.sh`, `leak_sweep_twin.sh`, `legacy_sweep_twin.sh`, and
`check_citations_twin.sh`
each run the real gate (a byte-identical copy of it, or the validator through
`--root`) over scratch repositories or documentation roots, with one positive
and one negative arm per proof the gate makes, and check its exit status every
time. After any change to a gate, its twin is run twice and byte-compared
before the gate is trusted again; with `--script <path>` the twin runs over
other bytes, which is how a twin is itself proven to see a known defect (a
copy of the gate with one proof removed fails exactly the arm that proof
owns). The probes a twin plants are built at run time from fragments, so no
twin's own tracked bytes ever match the gate it tests.
