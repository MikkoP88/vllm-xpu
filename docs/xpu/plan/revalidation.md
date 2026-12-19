# Plan revalidation

The record of the three revalidation sweeps (L11) and the three naming
passes (L13) that the [plan](README.md) passed before execution started.
Every finding names the bytes it was proven from and the edit it caused. A
material rewrite of a phase re-runs the sweeps and adds a dated section here.

Bytes the sweeps read: the base tag `v0.36.0rc1` (`89a179d9`) and upstream
`main` at `0de17f47d8` (2026-12-19), both through the local mirror. The
mirror was fetched to its current head before any claim about `main` was
made; an earlier pass had read a `main` that was 614 commits behind (see
sweep 1, finding 14).

## Sweep 1: facts at the tag

Method: every file, flag, class, function, and number that the plan and the
governance set cite was looked up with `git grep` and `git show` at the tag;
a claim about `main` was looked up at the head above. A claim the bytes did
not support was rewritten to what the bytes say or removed.

| # | Claim as first written | What the bytes say | Edit |
| - | ---------------------- | ------------------ | ---- |
| 1 | The fork image is named after the repository | Upstream publishes `vllm/vllm-openai-xpu:<tag>` and `vllm/vllm:<tag>-xpu` (`docs/deployment/docker.md`, pre-built images) | [README.md](../README.md), [build.md](../build.md), `build.sh`, `leak_sweep.sh` headers |
| 2 | Online FP8 is `--quantization fp8` on the base checkpoint | At the tag that raises `Cannot find the config file for fp8` (`vllm/model_executor/model_loader/weight_utils.py:382`); `fp8.py:107` names the replacement `fp8_per_tensor`, the per-tensor method the `v0.30.0` base served (`Fp8PerTensorOnlineLinearMethod`, `fp8.py:190`) | [phases.md](phases.md) P5, [naming.md](../naming.md), both registries |
| 3 | An MX scheme is weight-only when the activation is unset | An omitted activation is the scheme's default; `activation: null` requests unquantized activations (`vllm/config/quantization.py:116`); MXFP4's activation follows the linear backend (`docs/features/quantization/online.md`) | naming.md, [env-registry.md](../registry/env-registry.md), [inventory.md](../registry/inventory.md) |
| 4 | A torch XPU graph replay improvement to measure at P2 | No source in the predecessor's plan or banks | removed from phases.md P2 (L7) |
| 5 | Tests under `tests/platform/` | The directory is `tests/platforms/` | naming.md rule 5, phases.md P2 |
| 6 | Tests are wired into the XPU CI configuration | The `check-test-tethering` hook fails any test file no Buildkite job collects; an XPU test joins a job under `.buildkite/intel_jobs/` or a suite of `run-intel-ci-test.sh` | [AGENTS.md](../AGENTS.md), [workflow.md](../workflow.md), phases.md P2 |
| 7 | A tooling variable of the fork's own form | Upstream's test-time family is `VLLM_TEST_<THING>`; the fork's is `VLLM_TEST_XPU_<THING>` | naming.md rule 11, env-registry.md |
| 8 | An environment variable is a constant in `envs.py` | A typed constant under `if TYPE_CHECKING:` plus a lambda in `environment_variables`, between the documentation generator's markers | naming.md rule 2 |
| 9 | The KV cache dtype registry is new at this tag | `register_kv_cache_dtype` is also at `v0.35.0`; it has no production caller at the tag or on `main`; its tests are `tests/config/test_kv_cache_dtype.py` | [alignment-ledger.md](../registry/alignment-ledger.md) XP-09, phases.md P5, naming.md rule 5 |
| 10 | `v0.35.0` has none of the base tag's XPU pieces and pins a dead-end LMCache | Absent at `v0.35.0`: `XPU_ATTN`, `vllm/models/qwen4_exp/xpu/`, `XPUW8A16Fp8LinearKernel`, `XPUFp8W8A16BlockLinearKernel`; `requirements/kv_connectors.txt` pins `lmcache == 0.5.7.post1` against `0.5.8` at the tag | [plan/README.md](README.md) D2 |
| 11 | The quick start serves the FP8 checkpoint at TP2 | Upstream's published recipe for `Qwen/Qwen3.8-27B` on `arc_pro_b70` serves the base checkpoint with `--tensor-parallel-size 4 --enforce-eager` and `VLLM_USE_RUST_FRONTEND=1` | README.md step 3; the fork's posture is the plan's work |
| 12 | The XPU image is built in one stage | `docker/Dockerfile.xpu` has six stages; CI builds with `docker buildx bake` over `docker/docker-bake-xpu.hcl` and falls back to `docker build --file docker/Dockerfile.xpu` | [build.md](../build.md) |
| 13 | The base tag is the nearest tag | `git describe --tags --abbrev=0` would return a `rel/xpu-*` release tag; the base is the nearest tag matching `v[0-9]*` | `build.sh`, `leak_sweep.sh`, `legacy_sweep.sh`, phases.md P0.0 |
| 14 | No name collision on `main` | The mirror's `main` was `6f7845a9` (2026-12-11), 614 commits behind; the checks were re-run at `0de17f47d8` with the same result | mirror refreshed; L2 now says fetch first |

## Sweep 2: completeness

Method: every phase was checked for its purpose, ledger identifiers, inputs,
steps, output, tests and validation, gate, and the owner directive it
serves; every directive in [directives.md](../directives.md) was checked for
the phase and rule that serve it.

| # | Gap | Edit |
| - | --- | ---- |
| 1 | P5 named the quantization menu but not its postures | the twelve-posture table in phases.md P5, each with the name the tag uses |
| 2 | The boot-and-generate and battery runners had no authoring step | P0.2 and P0.3 author them under `tools/vllm-xpu/` with their whole-runner twins before any run on the hardware (L19); P1 no longer promises a skeleton |
| 3 | The legacy sweep was a rule without a gate | `tools/vllm-xpu/legacy_sweep.sh` added to the P1 tools and the gates of P1, AGENTS.md, and rules.md L4 |
| 4 | A series patch's test had no tethering requirement | phases.md P2 and the patch protocol name the Intel job or suite the test joins |
| 5 | P9 promised "the quantization postures the model supports" | P9 runs the P5 matrix |
| 6 | P10's changelog had no home | `docs/xpu/changelog.md`, a fork path |
| 7 | The census had no item for the published recipe or the online dispatch | P0.1 items 12 and 11 |
| 8 | Runners had no naming convention | [validation.md](../validation.md): `tools/vllm-xpu/<subject>.sh`, twin `<subject>_twin.sh`, verdict lines `<CHECK>_OK` and `<CHECK>: FAIL` |

## Sweep 3: adversarial

Method: ordering of the phases, gaps between documents, contradictions
between two statements of the same fact, leftover predecessor material as a
fresh reader would meet it, and whether the quick start works for someone who
clones the repository.

| # | Finding | Edit |
| - | ------- | ---- |
| 1 | status.md claimed commits that did not exist yet | it now states what the commit that carries it contains |
| 2 | The series scope of the legacy sweep excludes `patches/` | checked: the fork scope reads every tracked `patches/` file, so nothing is uncovered |
| 3 | The quick start presented the fork's target posture as documented upstream | it serves upstream's published recipe at TP2 and says the fork's posture is the plan's work |
| 4 | Two documents stated the online MX semantics differently | both now quote the same bytes (sweep 1, finding 3) |
| 5 | `--kv-cache-dtype fp8` and `fp8_e4m3` were used as if one were wrong | both are values of `CacheDType` (`vllm/config/cache.py:44`); both kept |
| 6 | The GA tag was assumed for the first image | rc1 is the base until the GA tag exists; nothing is certified on rc1 (P0.0) |
| 7 | A predecessor name survived in four lines of three governance documents (a rule's wording, a guide's prohibition, a trap-law entry) | fixed in the documents, not allowlisted (below) |

## Naming pass 1: inventory

Every identifier the fork introduces or renames, by kind:

- Files and directories: `docs/xpu/**` (kebab-case), `tools/vllm-xpu/*.sh`
  and `*.py` (snake_case, as upstream's `tools/*.sh`), `results/`,
  `patches/`.
- Runners: `build.sh`, `run_ci_tests.sh`, `run_boot_generate.sh`,
  `run_battery.sh`, `patch_series.sh`, `validate_docs.py`, `leak_sweep.sh`,
  `legacy_sweep.sh`; twins `<subject>_twin.sh`.
- Variables: none in product code; tooling under `VLLM_TEST_XPU_<THING>`.
- Flags: none new; the fork reuses `--quantization`, `--quantization-config`,
  `--linear-backend`, `--kernel-config`, `--kv-cache-dtype`,
  `--speculative-config`, `--compilation-config`, `--kv-transfer-config`.
- Code: the proposed `mx_k8v4` KV cache dtype and its handler classes.
- Tests: `test_xpu_<subject>.py` or `test_<subject>_xpu.py`.
- Images and containers: `vllm-xpu:<tag>-<sha8>`, `vllm-xpu-<leg>`.
- Branches and tags: `feat/xpu-<NN>-<slug>`, `rel/xpu-v<tag>-b70-cert<N>`.
- Commits: upstream's bracket tags; `[<Type>][XPU-Fork]` on fork commits.

## Naming pass 2: conformance and collision

| Name | At the tag | On `main` (`0de17f47d8`) | Result |
| ---- | ---------- | ----------------------- | ------ |
| `VLLM_TEST_XPU_` | no hit | no hit | new, inside upstream's family |
| `mx_k8v4` | no hit | no hit | new; the grammar is `CacheDType`'s (`turboquant_k8v4`) |
| `XPU-Fork` | no hit | no hit | new commit tag |
| `vllm-xpu` (repository, fork image prefix) | upstream's short image name `vllm/vllm-xpu` for `vllm/vllm-openai-xpu` (`docs/deployment/docker.md`, `.buildkite/scripts/publish-release-images.sh:175`); no path of this name in the tree | same | the name upstream already uses for its XPU image; the fork image is `vllm-xpu:<tag>-<sha8>` |
| `tools/vllm-xpu/` | no hit; siblings `tools/vllm-rocm`, `tools/vllm-tpu` | same | follows the vendor-tool convention |
| `tests/platforms/` | exists | exists | reused |
| `tests/config/test_kv_cache_dtype.py` | exists | exists | extended, never duplicated |
| `--linear-backend`, `--kernel-config` | `vllm/engine/arg_utils.py` kernel group | same | reused |
| `fp8_per_tensor`, `mxfp8`, `mxfp4` | `_ONLINE_SHORTHANDS`, `vllm/config/quantization.py` | same | reused |
| `test_xpu_<subject>.py`, `test_<subject>_xpu.py` | both forms in the tree | same | both allowed |
| `[Perf][XPU]`, `[Bugfix][XPU]`, `[Feature][XPU][Quantization]` | `docs/contributing/README.md` tag grammar; `[XPU]` in history | same | conformant |
| `VLLM_XPU_*` | four variables at the tag | same | reused; none added |

## Naming pass 3: consistency

Every site that states one of these names was read against the same bytes:
the [README](../README.md) quick start, [build.md](../build.md),
[workflow.md](../workflow.md), [validation.md](../validation.md),
[rig-manual.md](../rig-manual.md), [naming.md](../naming.md), the three
registries, [rules.md](../rules.md), and [phases.md](phases.md). The
differences found are findings 1 to 3 of sweep 1 and finding 4 of sweep 3;
after the edits, two readers of each name (the table in naming.md and the
document that uses it) agree.

## The legacy sweep gate

`tools/vllm-xpu/legacy_sweep.sh` enforces L12. It tests the predecessor's
names as whole words and its leg-code shapes in three scopes: the lines the
series adds to upstream files, the fork-owned files in the working tree, and
the staged fork-owned files. The provenance sites are excluded: the
`registry/` tables, the rename map in naming.md, the verbatim directives, and
the script itself. A line that carries an allowed phrase, such as
"Intel Arc" in the hardware's name, is listed in
`tools/vllm-xpu/legacy_sweep.allow` with its reason. (A phrase that a line
break splits is no longer a phrase: that is how this page failed the gate
once, and the sentence was rewrapped, not allowlisted.) After the leak-sweep
finding below, the sweep was given the same status capture: a failed diff or
an unreadable index entry exits 2 instead of reading as clean, and arms A
and F were re-run on the final bytes.

## The leak sweep gate

`tools/vllm-xpu/leak_sweep.sh` scans the bytes that can be pushed (the
fork-changed tracked files, the untracked files, and the index) for private
addresses, credentials, and identities. Its tracked and staged passes were
proven vacuous the first time bytes were staged, and rebuilt (L8):

| Arm | Condition | Result |
| --- | --------- | ------ |
| old bytes, probe staged | a private address in a staged file | `fatal: option ... must come before non-option arguments` on stderr, then `clean`, exit 0: `git grep` has no `--pathspec-from-file`, and the reader never saw the refusal |
| new bytes, probe untracked | the same probe, untracked | one hit per matching pattern in the untracked pass; exit 1 |
| new bytes, probe staged | the probe staged | the same hits in the tracked and the staged passes; exit 1 |
| new bytes, broken scan | an invalid local pattern | `SCAN ERROR` for each failed pass and exit 2, never `clean` |
| new bytes, clean | the probe removed | `clean`, exit 0, over the full staged set |

The rebuilt sweep reads the pathspec list itself and hands it to `git grep`
on the command line, captures the scanner's status, and exits 2 when a pass
did not run. Its two self-referential files (the pattern list and the allow
file both name the password-feeding ssh tool's pattern) are allowed per
pattern and per file with their reasons; a hit under any other pattern, or
in any other file, still fires (the probe carried the word too, and was
reported).

The gate was proven both ways before it was trusted:

| Arm | Condition | Result |
| --- | --------- | ------ |
| A | a predecessor name in a tracked fork document | one hit with file and line; exit 1 |
| B | allowed phrases and names that only contain an allowed token | clean |
| D | a provenance site | clean |
| E | a name in a line added to an upstream file | one hit; exit 1 |
| F | the name only in the staged copy of a file | one hit in the staged scope, none in the working tree; exit 1 |
| G | the same name in an untracked fork file | one hit; exit 1 |
| H | a line exception in the allow file | one `ALLOWED` line; clean |

The four real hits it found on the first full run (a rule's wording, a guide's
prohibition, a trap-law entry) were fixed in the documents; nothing was
added to the allow file for them.

## The hook set

Upstream's pre-commit hooks were run over every file the fork touched. Two
findings were on fork files and were fixed at cause:

| Hook | Finding | Cause, from the bytes | Fix |
| ---- | ------- | --------------------- | --- |
| `typos` | four misspellings in [directives.md](../directives.md) (lines 20, 21, 27, 41) | the file quotes the owner's directives verbatim, and the hook has no inline off switch (it checks quotations, inline code, fences, and HTML comments alike) | one entry, `docs/xpu/directives.md`, in the `extend-exclude` list upstream already keeps for files whose words are not corrected (`pyproject.toml`, `[tool.typos.files]`); proven both ways: the file passes, a planted typo in another file still fails |
| `shellcheck` | SC2016 and SC2094 in `legacy_sweep.sh` | a literal awk program and a file read a second time only to label the output | a justified `# shellcheck disable=` directive at each of the two lines |

The first fix for the `typos` finding was wrong and was replaced before it
was committed. A root `_typos.toml` excluding the file had been written on
the claim that upstream ships no typos configuration, a claim read from the
absence of a file of that name rather than from the hook's configuration
source. Upstream configures the hook in `pyproject.toml` (`[tool.typos.files]`,
`[tool.typos.default.extend-identifiers]`, `[tool.typos.default.extend-words]`,
lines 231 to 321), and the crate uses the first configuration it finds
without merging: with the root file present, a probe containing upstream's
own allowlisted words (`indx`, `wether`, `shs`, `tpos`, `subtile`) failed
the hook, and passed without it. The root file was deleted; the entry in
upstream's own list is the whole delta (L1).

Three further findings were platform artifacts of a Windows checkout over
upstream's own bytes, not fork content: `ty` reports 246 diagnostics, every
one a POSIX-only stdlib attribute (`signal.SIGKILL`, `mmap.MAP_SHARED`,
`os.killpg`, `fcntl.flock`) in upstream's own `vllm/` and `tests/` files;
`update-dockerfile-graph` runs under `/bin/bash`; and `check-agent-files`
reports 12 missing links, all in upstream's own agent files. The last was
proven to be the platform and not the bytes: the hook builds its directory
set from `Path.parents`, which yields backslash paths on Windows, so every
directory link (a bare `#anchor` link included) is reported missing; run
over the same index with the directory strings in POSIX form, the same
hook code reports 0 problems, the fork's own agent files included. They are
recorded in [workflow.md](../workflow.md) so that nobody "fixes" them inside
the fork's files.

## What the revalidation left open

- The GA tag `v0.36.0` (P0.0).
- The GitHub fork, the owner's one external action.
- The gemma target checkpoint (decision D10), which the owner may overrule.
- Every `census pending` row of the alignment ledger (P0.1).
