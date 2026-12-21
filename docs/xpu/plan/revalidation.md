# Plan revalidation

The record of the three revalidation sweeps (L11) and the three naming
passes (L13) that the [plan](README.md) passed before execution started.
Every finding names the bytes it was proven from and the edit it caused. A
material rewrite of a phase re-runs the sweeps and adds a dated section here.

Bytes the sweeps read: the base tag `v0.36.0rc1` (`89a179d9`) and upstream
`main` at `0de17f47d8` (2026-12-19), both through the local mirror. The
mirror was fetched to its current head before any claim about `main` was
made; an earlier pass had read a `main` that was 614 commits behind (see
sweep 1, finding 14). The
[second pass](#second-pass-2026-12-19-the-three-sweeps-under-d-16) read the
same tag and `main` at `db6f004d7f` (2026-12-19T09:27:40Z, 416 commits past
the tag); the third pass read the mirror at `1d65a268ae` (2026-12-19T11:04:02Z,
418 commits past the tag). No `v0.36.0` tag was published at either head.

## Sweep 1: facts at the tag

Method: every file, flag, class, function, and number that the plan and the
governance set cite was looked up with `git grep` and `git show` at the tag;
a claim about `main` was looked up at the head above. A claim the bytes did
not support was rewritten to what the bytes say or removed.

| # | Claim as first written | What the bytes say | Edit |
| - | ---------------------- | ------------------ | ---- |
| 1 | The fork image is named after the repository | Upstream publishes `vllm/vllm-openai-xpu:<tag>` and `vllm/vllm:<tag>-xpu` (`docs/deployment/docker.md`, pre-built images) | [README.md](../README.md), [build.md](../build.md), `build.sh`, `leak_sweep.sh` headers |
| 2 | Online FP8 is `--quantization fp8` on the base checkpoint | At the tag `fp8` is deprecated for online quantization and resolves to `fp8_per_tensor` with a warning: `Fp8Config.get_config_filenames` returns an empty list (`vllm/model_executor/layers/quantization/fp8.py:153-154`) and the loader's empty-list branch dispatches the replacement (`vllm/model_executor/model_loader/weight_utils.py:347-357`); the raise `Cannot find the config file` at `weight_utils.py:382` and the constructor's at `fp8.py:107-112`, which names `fp8_per_tensor`, are never reached online (the build spike's erratum, results/2026-12-19-p0-build-spike/VERDICT.md; an earlier version of this row said the tag raises). The fork names `fp8_per_tensor`, the per-tensor method the `v0.30.0` base served (`Fp8PerTensorOnlineLinearMethod`, selected at `fp8.py:192-195` there, defined at `online/fp8.py:159`; `online/fp8.py:205` at the tag) | [phases.md](phases.md) P5, [naming.md](../naming.md), both registries |
| 3 | An MX scheme is weight-only when the activation is unset | An omitted activation is the scheme's default; `activation: null` requests unquantized activations (`vllm/config/quantization.py:116`); MXFP4's activation follows the linear backend (`docs/features/quantization/online.md`) | naming.md, [env-registry.md](../registry/env-registry.md), [inventory.md](../registry/inventory.md) |
| 4 | A torch XPU graph replay improvement to measure at P2 | No source in the predecessor's plan or banks | removed from phases.md P2 (L7) |
| 5 | Tests under `tests/platform/` | The directory is `tests/platforms/` | naming.md rule 5, phases.md P2 |
| 6 | Tests are wired into the XPU CI configuration | The `check-test-tethering` hook fails any test file no Buildkite job collects; an XPU test joins a job under `.buildkite/intel_jobs/` or a suite of `run-intel-ci-test.sh` | [AGENTS.md](../AGENTS.md), [workflow.md](../workflow.md), phases.md P2 |
| 7 | A tooling variable of the fork's own form | Upstream's test-time family is `VLLM_TEST_<THING>`; the fork's is `VLLM_TEST_XPU_<THING>` | naming.md rule 11, env-registry.md |
| 8 | An environment variable is a constant in `envs.py` | A typed constant under `if TYPE_CHECKING:` plus a lambda in `environment_variables`, between the documentation generator's markers | naming.md rule 2 |
| 9 | The KV cache dtype registry is new at this tag | `register_kv_cache_dtype` is also at `v0.35.0` (`vllm/config/cache.py:115`); at the tag (`cache.py:119`) its readers are wired (`vllm/v1/attention/selector.py:126`, `vllm/v1/kv_cache_interface.py:118`), but no handler is registered outside the tests (`tests/config/test_kv_cache_dtype.py`), on `main` as at the tag | [alignment-ledger.md](../registry/alignment-ledger.md) XP-09, phases.md P5 and P0.1 item 7, naming.md rule 5 |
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

The rows were read again at the mirror's head `db6f004d7f` and, at the third
pass, at `1d65a268ae`, with the same result: no hit for a fork name, and the
same four `VLLM_XPU_` names.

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

The four real hits it found on the first full run (a rule's wording, a
guide's prohibition, a trap-law entry) were fixed in the documents; nothing
was added to the allow file for them.

The first bank's upstream build log, once staged, was the first real use
of a line exception: upstream's build names UCX's UCT driver directory for
another vendor's accelerator in its configure, make, and directory
recursion lines, and the Rust crate it compiles in its cargo lines. The
exception was written from the first lines read and missed make's
`Making all in <directory>` form; the sweep caught it on the staged bank
(an ignored log is invisible to both sweeps until `git add -f` puts it in
the index, as the leak sweep's header already said), and the pattern now
covers the log's full 17-line census.

Its whole-runner twin, `tools/vllm-xpu/legacy_sweep_twin.sh`, is the
standing proof (L19): it copies the repository's sweep and allow file byte
for byte into scratch repositories and runs the real script from inside each,
with the predecessor names built at run time from fragments so the twin's
own tracked bytes never match the sweep. The first pass's manual arms A to H
are the same proofs the twin now carries:

| Arm | Condition | Result |
| --- | --------- | ------ |
| POS_CLEAN | a fork document and a line added to an upstream file, no name | all three scopes clean; exit 0 |
| POS_PHRASE | the hardware's name in a fork document (a phrase the allow file removes) | clean |
| POS_RECORDING | a predecessor name under `docs/xpu/registry/` | clean |
| POS_LINE_ALLOW | a line exception appended to the allow file | one `ALLOWED` line; clean |
| NEG_FORK | a predecessor name in a committed fork document | a worktree hit and a staged hit; exit 1 |
| NEG_UNTRACKED | the name in an untracked fork file | one worktree hit; exit 1 |
| NEG_STAGED_ONLY | the name only in the index | one staged hit; exit 1 |
| NEG_SERIES | the name on a line added to an upstream file | one series hit; exit 1 |
| NEG_COMPOUND | a compound predecessor name | exit 1 |
| NEG_LEGCODE | a predecessor leg-code shape | exit 1 |
| NO_TAG | no release tag reachable | exit 2 |
| NO_ALLOW | no allow file | exit 2 |

Green twice, 12 of 12, byte-identical. Proven both ways: over a copy of
the sweep with the host-image token removed from its list, exactly
`NEG_SERIES` failed (11 ok, 1 failed). Two authoring-time catches, each from
bytes: the allow file is itself a swept fork file, so the twin's first line
exception, which spelled the name out, was a hit in the allow file; an
exception spells a name as a bracket expression (`rad[i]ance`), and the
allow file's header now says so. The twin's own first spelling of that
expression was mistyped (`rad[i]iance`, a different word), so the exception
matched nothing; an isolated probe showed the mismatch, and the spelling was
taken from the allow file's header, not retyped.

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

The first bank then outran that command line. Windows caps one at 32,767
characters; the staged build spike is 439 fork files, 32,623 bytes of paths,
and the longest pattern put bash's command over the cap (`Argument list too
long`, exit 126), so the sweep printed `SCAN ERROR [tracked:rfc1918]` and
`[staged:rfc1918]` and exited 2. Honest, and useless as a gate: it could not
read its own bank. The list is now walked in batches of at most 16,000
characters of paths; a failed batch is still a scan error.

Its whole-runner twin, `tools/vllm-xpu/leak_sweep_twin.sh`, is the standing
proof (L19): the repository's sweep and allow file copied byte for byte into
scratch repositories, the real script run from inside each, every private
value the twin plants built at run time from fragments (an address from
three arithmetic pieces, a password line from two variables), so the sweep
runs over the twin as over any tracked file and finds nothing.

| Arm | Condition | Result |
| --- | --------- | ------ |
| POS_CLEAN | a committed fork document, nothing to find | clean; exit 0 |
| NEG_UNTRACKED | a private address in an untracked file | one untracked hit; exit 1 |
| NEG_TRACKED | the address in a committed fork document | a tracked and a staged hit; exit 1 |
| NEG_STAGED_ONLY | the address only in the index | one staged hit; exit 1 |
| NEG_LOCAL | a site pattern in `leak_sweep.local` | one hit under `local`; exit 1 |
| POS_LOCAL_CLEAN | the same pattern file, the probe removed | clean |
| POS_ALLOW | an allow entry for the file | one `ALLOWED` line; clean |
| NEG_ALLOW_OTHER | another pattern in the allowed file | the first allowed, the second a hit; exit 1 |
| NEG_SCANERR | an invalid site pattern | `SCAN ERROR` for each pass; exit 2, never `clean` |
| NEG_NOBASE, POS_NOBASE | no release tag | a hit with `base <none>`, then clean with `base <none>` |
| NEG_MANYFILES | 520 committed fork documents, 36,400 characters of paths, the address in the last | a tracked and a staged hit; exit 1 |
| POS_MANYFILES_CLEAN | the same scope, the address removed | clean; exit 0 |

Green twice, 11 of 11, byte-identical. Proven both ways: over a copy of the
sweep whose status test never fires (the `-gt 1` comparison disabled),
exactly `NEG_SCANERR` failed; the mutant printed the scanner's own
`fatal: -e option` refusal and then `clean` with exit 0, which is the
failed-scanner class the rebuild above closed.

The batching added the last two arms, the address in the last document so
that a sweep scanning only its first batch would miss it: 13 of 13, green
twice, byte-identical. Proven both ways on this host: the earlier bytes,
which hand the whole list to one `git grep`, fail exactly those two (11 ok,
2 failed, `Argument list too long` then `SCAN ERROR`, exit 2). A host
without the cap passes the earlier bytes too, so the proof is Windows'.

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

## The patch-series gate

`tools/vllm-xpu/patch_series.sh` is the gate over the form the fork's commits
take, before any patch file exists. `gen` writes one numbered patch per
commit of `git format-patch <base-tag>..HEAD`, the fork paths excluded;
`verify` proves five things, each proof failing the run when it does not
hold: the history from the base tag is linear; no commit mixes a fork path
with a product path, because a mixed commit cannot be split and the series
would carry governance or the repository would lose it; every series commit
starts with a bracketed tag, the convention upstream's PR titles follow; a
`patches/` directory, when present, is what `gen` reproduces byte for byte;
and the series applies with `git am` onto the base tag in a temporary
worktree to the tree `HEAD` carries on the product paths.

Its whole-runner twin, `tools/vllm-xpu/patch_series_twin.sh`, is the standing
proof (L19): the repository's script copied byte for byte into a scratch
repository per arm, with a scratch identity and fixed commit dates, so two
green runs print the same bytes.

| Arm | Condition | Result |
| --- | --------- | ------ |
| POS_TWO_TAGS | a `[Perf][XPU]` series commit beside a `[Docs][XPU-Fork]` fork commit | all five proofs ok; VERIFY OK |
| POS_SLASH_TAG | a `[CI/Build]` subject | VERIFY OK |
| POS_EMPTY | no commit on the base tag | `0 commit(s)`, empty series; VERIFY OK |
| POS_GEN | `gen` over one series commit | one patch written |
| POS_GEN_VERIFY | `verify` over what `gen` wrote | reproducible; VERIFY OK |
| NEG_STALE | the generated directory edited afterwards | FAIL reproducible; exit 1 |
| NEG_SUBJECT | an untagged series subject | FAIL subject, the history still ok; exit 1 |
| NEG_COLON | a `Docs:` subject | FAIL subject; exit 1 |
| NEG_MIXED | a commit touching a product path and a fork path | FAIL mixed, and the subject proof with it; exit 1 |
| NEG_MERGE | a merge commit in the range | FAIL history; exit 1 |
| USAGE, BADTAG, BADCMD | a missing argument, a missing tag, an unknown command | the usage line; exit 2 |

Green twice, 13 of 13, byte-identical. Proven both ways at the second pass:
over a copy of the script with its mixed-commit branch removed, exactly
`NEG_MIXED` failed (12 ok, 1 failed). The first pass's record had no section
for this gate and held no evidence of that proof; the second pass ran the
proof before writing this section.

## Second pass (2026-12-19): the three sweeps under D-16

[D-16](../directives.md) re-issued the validation after the first pass's
edits: the same three requirements, with "Do not cut corners". The second
pass ran the three sweeps over the bytes the first pass left, with the
mirror fetched to `db6f004d7f`. Twelve findings; each was fixed at its
bytes before the third pass started.

### Sweep 1: repository architecture and patch migration

| # | Finding | What the bytes say | Edit |
| --- | --- | --- | --- |
| 1 | The ledger's XP-04 census named the XPU model runner as the place of the graph capture | `vllm/v1/worker/xpu_model_runner.py` at the tag is 62 lines, a subclass of `GPUModelRunner` with no capture code; the capture is the generic runner's `capture_model` (`vllm/v1/worker/gpu/model_runner.py:1219`) behind the XPU platform's graph wrapper (`vllm/platforms/xpu.py:393-394`); the Qwen3.5 family runs a breakable XPU graph (`vllm/models/qwen3_5/__init__.py:7`, `is_breakable_cudagraph_enabled` at `vllm/compilation/breakable_cudagraph.py:53`), and the GDN core op already breaks out of the capture (`vllm/_xpu_ops.py:948-952`) | the XP-04 census names both implementations; [phases.md](phases.md) P2 |
| 2 | A rule gave the NVFP4 closure a hardware reason, "the hardware cannot run it" | upstream's XPU page tests Qwen4 on two Arc Pro B70 "with a BF16, FP8 or NVFP4 KV cache" (`docs/models/hardware_supported_models/xpu.md:86-88`); the Qwen4 XPU port accepts the dtype in its own attention (`vllm/models/qwen4_exp/xpu/qsa.py:235-246`) and stores it packed as E2M1 with E4M3 block scales (`vllm/models/qwen4_exp/xpu/ops/qsa_nvfp4.py`, 97 lines), while the generic XPU attention backend takes five dtypes (`vllm/v1/attention/backends/xpu_attn.py:71-77`) and views quantized pages as the platform's FP8 dtype (`:484-486`) | the closure stays the owner's (D-09); its reason is restated on these bytes in [rules.md](../rules.md) L14; the research D-19 asked for is [below](#the-nvfp4-verdict) |
| 3 | The toolchain pins were described as the Dockerfile's | the pins are in `requirements/xpu.txt` (`torch==2.15.0` at `:17`, `triton==3.9.0+xpu` at `:4`, `vllm_xpu_kernels==0.1.18` at `:24`); upstream's own package README names "PyTorch `2.14.0+xpu`" (`vllm/models/qwen3_5/xpu/specialized_decode/README.md:48`); the image builds from the requirement files | the pins-per-tag table in [build.md](../build.md), read from the requirement files; a document's sentence is named as no pin source |
| 4 | `build.sh` passed two build arguments the Dockerfile never declares, and said nothing | `docker/Dockerfile.xpu` declares neither `max_jobs` nor `buildkite_commit`; `.buildkite/image_build/image_build_xpu.sh:122-123` passes both anyway; the wheel's parallelism is `setup.py`'s own (`MAX_JOBS`, else one job per CPU) | `build.sh` states it; [build.md](../build.md) |
| 5 | The P5 postures cited bare file names, and the MX KV cache dtypes read as if the tag knew them | the online dispatch is `vllm/model_executor/model_loader/weight_utils.py:374` and the raise is at `:382`; the `fp8` replacement message is at `vllm/model_executor/layers/quantization/fp8.py:109-110`; `CacheDType` (`vllm/config/cache.py:44`) has no MX entry for attention KV | the P5 table names the fork's registrations as such (XP-09), with upstream's naming precedent; the bare names became full paths |

### Sweep 2: documentation, AI context, and legacy cleanup

| # | Finding | What the bytes say | Edit |
| --- | --- | --- | --- |
| 6 | The docs validator ignored `--root` for link targets and printed one Windows path | `check_target` took `root` and resolved against the process cwd; the `no docs under` line printed `str(Path)` where every other line printed the POSIX form | both fixed at the source in `tools/vllm-xpu/validate_docs.py`; its twin proves them both ways: a copy without the root-guide budget check fails exactly `NEG_BUDGET_ROOT`, a copy without the root resolution fails exactly the nine arms whose outcome depends on it |
| 7 | Upstream's shellcheck hook rejects the `A && B` fall-through idiom (SC2015) in the twins' copy check | the hook's own output over the fork's files | rewritten as a plain `if` in each twin |
| 8 | The gates needed whole-runner twins and a line in the rules | the four gate twins over the final tool bytes, each green twice byte-identical: the docs validator 19 of 19, the leak sweep 11 of 11, the legacy sweep 12 of 12, the patch-series gate 13 of 13; under upstream's hook set only the two Windows artifacts fail (`ty`, `update-dockerfile-graph`) | [rules.md](../rules.md) L4, L11, L12, L19; the twins under `tools/vllm-xpu/` |

### Sweep 3: the plan

| # | Finding | What the bytes say | Edit |
| --- | --- | --- | --- |
| 9 | Upstream's XPU page carries three facts the plan did not record | it lists `Qwen/Qwen4-35B-A3B-FP8` (`docs/models/hardware_supported_models/xpu.md:76`) and does not list the Qwen3.8 model; it says "Qwen3.5 models on XPU use eager execution" (`:83`); the Qwen3.8 recipe's XPU block says "`--enforce-eager` is required on this backend" (`recipes/models/Qwen/Qwen3.8-27B.yaml:431`) | P0.1 item 12 asks why; P2's reference is that behavior, not eager execution |
| 10 | P0.3 would have measured the stock image in a posture the recipe does not name | the recipe's XPU override adds `--enforce-eager` and nothing else (`recipes/models/Qwen/Qwen3.8-27B.yaml:295-298`); no `--kv-cache-dtype` is part of it | P0.3 measures the fork's target posture on the stock image as its own set |
| 11 | P0.3's "MTP recipe" had no citation | the recipe's own note for the model, `--speculative-config` with method `mtp` and three draft tokens (`recipes/models/Qwen/Qwen3.8-27B.yaml:104-105`); the acceptance counters are upstream's (`vllm/v1/spec_decode/metrics.py:200-201`) | P0.3 cites the recipe; P4's metric cites the counters |
| 12 | The first-pass record had no section for the patch-series gate and no evidence of its both-way proof | [the section above](#the-patch-series-gate) | the proof was run, then the section written |

## The NVFP4 verdict

[D-19](../directives.md) asked for research on the claim that no XPU lane can
support any NVFP4 implementation, because NVFP4 is only for NVIDIA. The
claim is two claims, and the bytes give them two different answers.

**The format is NVIDIA's.** NVIDIA defines NVFP4 as "an innovative 4-bit
floating point format introduced with the NVIDIA Blackwell GPU
architecture" ([Introducing NVFP4 for Efficient and Accurate Low-Precision
Inference](https://developer.nvidia.com/blog/introducing-nvfp4-for-efficient-and-accurate-low-precision-inference/),
the NVIDIA Technical Blog of 2025-06-24; the format page is
[NVFP4](https://developer.nvidia.com/nvfp4)). Intel documents the Xe2 matrix
units, XMX programmed through the SYCL joint-matrix extension, with int8 and
bfloat16 as the input combinations and names no FP8 or FP4 type
([Intel Xe GPU Architecture](https://www.intel.com/content/www/us/en/docs/oneapi/optimization-guide-gpu/2025-2/intel-xe-gpu-architecture.html)
and [Programming Intel XMX Using SYCL Joint Matrix Extension](https://www.intel.com/content/www/us/en/docs/oneapi/optimization-guide-gpu/2025-2/programming-intel-xmx-using-sycl-joint-matrix.html),
the Intel oneAPI GPU Optimization Guide 2025.2). Upstream registers its NVFP4
linear kernels for CUDA and ROCm only: fourteen entries for CUDA, the Torch
and Emulation kernels among them, and `EmulationNvFp4LinearKernel` for ROCm
(`vllm/model_executor/kernels/linear/__init__.py:642-663`). There is no XPU
entry, so the platform's list is empty where the selector reads it
(`vllm/model_executor/kernels/linear/__init__.py:1433`), and the selector
raises when no kernel is possible
(`vllm/model_executor/kernels/linear/__init__.py:1461`): no NVFP4 linear
layer can be built on the XPU platform at the tag. The
online shorthands `nvfp4_per_token` ("Blackwell + FlashInfer TRTLLM only")
and `nvfp4_weight_only` say the same (`vllm/config/quantization.py:312-321`).
Native NVFP4 compute on the Arc Pro B70 is therefore not available, and the
owner's statement is right about the format.

**Upstream nevertheless ships NVFP4 on XPU, as storage.** The Qwen4 XPU port
accepts `nvfp4` as its KV cache dtype, head size 256 required
(`vllm/models/qwen4_exp/xpu/qsa.py:235-246`), stores it packed as E2M1 with
E4M3 block scales, and dequantizes it inside the attention kernel
(`vllm/models/qwen4_exp/xpu/ops/qsa_nvfp4.py`, 97 lines); the n-gram
embedding stages its NVFP4 rows and decodes them on the host
(`vllm/models/qwen4_exp/xpu/host_staged_embedding.py:100-108`). These are
software format conversions: fewer bytes stored, the full-precision values
recomputed, no FP4 matrix product. They are tested: the Qwen4 XPU suites run
on one Arc Pro B70 (`.buildkite/intel_jobs/models_language_intel.yaml:5-28`),
and the page says Qwen4 is tested on two Arc Pro B70 with an NVFP4 KV cache
(`docs/models/hardware_supported_models/xpu.md:86-88`). The generic XPU
attention backend takes five dtypes only and views quantized pages as FP8
(`vllm/v1/attention/backends/xpu_attn.py:71-77`, `:484-486`), and the
quantization job deselects one NVFP4 test
(`.buildkite/intel_jobs/quantization_intel.yaml:83`). "Any XPU lane cannot
support any implementation of NVFP4" therefore does not hold as a statement
about upstream: two NVFP4 paths run on XPU at the tag, both inside the Qwen4
XPU port. Neither is on the fork's dense target: the Qwen3.5 XPU tree's only
NVFP4 bytes are a checkpoint workaround in the draft head
(`vllm/models/qwen3_5/xpu/mtp.py:65-73`, one layer forced unquantized when a
`modelopt_fp4` checkpoint is loaded), and every NVFP4 linear would fail at
the selector above.

**What the fork does.** D-09 closes every NVFP4 lane, and the closure stands
as the owner's directive; its reason is the record above, not "the hardware
cannot run it": no native FP4 matrix instruction on the hardware, upstream's
XPU NVFP4 paths confined to software conversions inside the Qwen4 XPU port,
and no NVFP4 linear kernel for XPU. The FP8 KV cache stays the permanent
fallback. The verdict rests on the pages linked above; Intel's longer
architecture documents and third-party write-ups were not read for this
record and are not quoted.

## The gemma checkpoint

[D-20](../directives.md) asked why the plan named `Google/gemma-4-31B-it`
and not `Google/gemma-4-31B`.

**Why `-it` was written.** The plan's decision D10 followed upstream's
recipe, and at the tag upstream names only the instruction-tuned checkpoint:
the XPU page row (`docs/models/hardware_supported_models/xpu.md:78`), the
recipe (`recipes/models/Google/gemma-4-31B-it.yaml`, verified on
`arc_pro_b60` and `arc_pro_b70`), the attention-backend design document, and
the tests (`tests/kernels/attention/test_attention_selector.py`,
`tests/v1/attention/test_mm_prefix.py`). The base repository id appears
nowhere in the tree at the tag, so the base checkpoint had no upstream
posture, recipe, or test to cite, and a first-pass rule was that every named
model has an upstream reference at the tag.

**What the base checkpoint is.** `google/gemma-4-31B` is the pretrained
checkpoint of the same architecture (`Gemma4ForConditionalGeneration`, the
architecture the page's row names for the `-it` twin). The predecessor served
the base checkpoint and recorded that it carries no chat template; D-20 names
it as the fork's target.

**The resolution.** D10 is reversed (D-20): the fork's gemma target is
`google/gemma-4-31B`, and the `-it` twin stays the fork's reference for what
upstream does with the architecture. Because the base checkpoint has no
upstream baseline of its own, P0.3 measures it on the stock image with
plain-text completion prompts and records whether an explicit
`--chat-template` is ever used; P9 runs the gemma lanes on the base
checkpoint. The spelling is the canonical lowercase repository id.

**The second measurement leg (2026-12-20) and D-23.** The non-text lane on
the base checkpoint is a path proof: on both gemma postures the two assets
are accepted and embedded (the requests carry 288 prompt tokens for the
image and 1,188 for the video) and the generation runs, but every answer
is one unit — `thought`, a newline and U+12000, nine code points —
repeated to the 128-token bound (386 characters), byte-identical for the
image and the video (the stock-baseline bank's section on the answers).
The owner asked whether anything is wrong in reality, since upstream has
solved this architecture; the cause is read from bytes, not inferred:

- The request is the recipe's default form. The recipe's template at the
  tag sets `enable_thinking` to false by default
  (`examples/tool_chat_template_gemma4.jinja:180`) and ends the generation
  prompt with `<|channel>thought\n<channel|>` when thinking is off (lines
  381 to 382), the scaffold the tree's own structured-diffusion server
  names "the empty thought block the chat template leaves to the model"
  (`examples/features/structured_diffusion/structured_server.py:111`);
  the checkpoint's own card documents the form ("if thinking is disabled,
  the model will still generate the tags but with an empty thought
  block"; the host-model census in the stock-baseline bank).
- The loop is plain vocabulary: in the base checkpoint's tokenizer the
  channel and turn markers are special tokens (ids 100, 101, 105, 106),
  but `thought` is a regular token (id 45,518) and the third unit a
  regular token at code point U+12000 (id 247,364) — a degenerate greedy
  continuation, not a special-token exchange.
- The two checkpoints are different models: the weights of the host's
  `gemma4-31b` and `gemma4-31b-it` differ at every sampled window (the
  first GiB of the first shard, 64 MiB at 20 GiB and at 40 GiB), the
  tensor index is the same, and the `-it` release carries the canonical
  `chat_template.jinja` (18,683 bytes, published 2026-07-09) that the
  base lacks.
- Upstream knows only the `-it` checkpoint: the base repository id appears
  nowhere in the tree at the tag; the XPU page's row is
  `google/gemma-4-31B-it`, BF16/Online FP8
  (`docs/models/hardware_supported_models/xpu.md:78`), the recipe is
  verified on `arc_pro_b70`, the generation test's image lanes run on
  `google/gemma-4-E2B-it`
  (`tests/models/multimodal/generation/test_common.py:420`) and the
  multimodal prefix-cache test on the 31B-it
  (`tests/v1/attention/test_mm_prefix.py:735`). Nothing upstream fixes a
  base checkpoint under an instruction format, because that is not a
  posture upstream serves or tests.

No serving-stack defect is evidenced: the template, the processor, the
chat route and the XPU port carry the request end to end, and the model
that answers is the one the checkpoint is. What the host has not yet
shown is the `-it` checkpoint answering the same request. The host holds
it (`/models/gemma4-31b-it`, since 2026-11-27; the bank's host-model
census) — a draft of the bank's text said the host does not hold it, a
claim made without a census, corrected before the bank was committed.
D-23 keeps the base checkpoint as the target; the reference measurement
on this host is P0.4.

## Third pass (2026-12-19): the final bytes under D-17

[D-17](../directives.md) restated the major directive as its preface
("always aligned from every angle in line upstream vllm") and required the
three sweeps a second and a third time. The third pass ran over the bytes the
second pass left and read the mirror at `1d65a268ae` (2026-12-19T11:04:02Z,
418 commits past the tag; no `v0.36.0` tag published).

- Repository architecture and patch migration: the fork names were read
  again at the new head with the same result (no fork name in the tree, the
  same four `VLLM_XPU_` variables, `register_kv_cache_dtype` still at
  `vllm/config/cache.py:119` with no handler registered outside the tests);
  the NVFP4 bytes are unmoved on `main` (the kernel registry, the XPU
  attention dtypes, the Qwen4 XPU port). One fact moved on `main` and is left
  to the rebase rung (below).
- Documentation, AI context, and cleanup: D-17 to D-20 written verbatim;
  [rules.md](../rules.md) L1 (the major directive in its strongest form), L4
  (the gates of a phase), L14 (the NVFP4 closure on the facts above), L19
  (the twins), and the new L23 (every change validated against upstream and
  its dependencies); [AGENTS.md](../AGENTS.md), [workflow.md](../workflow.md),
  [validation.md](../validation.md), and the [README](../README.md) carry the
  validation step; the gemma decision and the NVFP4 facts propagated to the
  plan, the registries, and the guides.
- The plan: the citation gate (next section) read every citation in the
  fork's documents against the tag; each error it found was fixed in the
  document or allowed with its reason.
- Upstream's pre-commit hook set over the final bytes found three fork-side
  items, each fixed at its bytes: `typos` rejected the ambiguous-name
  message's `(s)` plural of a word that does not take one (both nouns of
  the message now spell their plurals); `shellcheck` read the citation
  twin's fixture backticks as command substitutions that do not expand
  (SC2016), so the fixture pages are written as quoted heredocs, literal by
  construction and free of any directive. The first rewrite missed the one
  indented page call in the scratch repository's setup; two green runs hid
  it because a foreground command's standard input is empty, and a
  background run then waited on `cat` reading a live input. The call is a
  heredoc too, and a static gate over the twin's own bytes now refuses any
  page call that takes an argument; `markdownlint-cli2` removed an inner
  space from one code span in this document (MD038) and made two whitespace
  fixes in one of the plan README, the directives, and the workflow (the
  hook names the group, not the file; no prose line changed). The remaining
  hook failures are upstream's own on this host (the Windows-only type
  resolutions of the `ty` hook, the agent-file link check, the Dockerfile
  graph hook's missing `/bin/bash`).
- The push record, found and corrected after the commits: the status page
  said the commits were on `main` and pushed to `origin` while the fork's
  remote held no commits (the bare repository had been created with the
  global default branch name, its `HEAD` named a branch that did not exist,
  and no push had been issued for this repository). The line had been
  written from the intended flow; the fork's `main` tracked the upstream
  mirror, so `git status` measured against the wrong remote and no view
  showed the fork's own remote empty. Fixed at the bytes: `main` pushed to
  `origin`, the bare `HEAD` names `main`, `main` tracks `origin/main`, and
  the push step of [workflow.md](../workflow.md) and
  [AGENTS.md](../AGENTS.md) reads the remote back (`git ls-remote origin`
  prints the commit that `git rev-parse main` prints). The class is in
  [trap-laws.md](../trap-laws.md).

## The citation gate

The first two passes checked citations by reading; the third pass added a
gate so that the reading is repeated by a machine at every change:
`tools/vllm-xpu/check_citations.py`, the check of rule L1. It reads every
document under `docs/xpu/` and under `results/` (the banks, when the
directory exists), and checks four families of citation against the base
tag (the latest release tag `git describe` finds, or `--tag`):

- a path: it must exist at the tag or in the fork. A full path is read as
  written; a bare name resolves to a fork tool, a fork document, the last
  full path of that name in the document, a file beside a path cited on the
  same line, a root file of that exact name, or a unique basename at the
  tag; two holders or more is an advisory, zero an error.
- a line (`path:N` or `path:N-M`): inside the file's length at the tag; a
  span that fits only at a release tag named on the same line is accepted.
- an environment variable (`VLLM_...`): defined at the tag, in the fork's
  tools, or in the allow file.
- a flag (`--...` in a code span or a fence): defined at the tag, in the
  fork's tools, or in the allow file.

A provenance column (a header that names the predecessor) is not scanned:
the predecessor's identifiers are recorded there, not cited. A model
repository id, a pattern token, an image name followed by a tag, and the text
after `git` in a code span are not citations.
`tools/vllm-xpu/check_citations.allow` lists the tokens the tag cannot know,
each with its reason: planned fork files, the verdict file produced at
validation time, two machine-local files, two image names, seven flags of
other tools, one tooling variable of the fork's family, and one predecessor
variable recorded as not reused; a line written `!path` is a citation of
absence and fails when the path exists. Exit 0 clean, 1 with errors, 2 when
a check did not run.

Its twin, `tools/vllm-xpu/check_citations_twin.sh`, runs the gate end to end
over a scratch repository tagged twice; 27 arms, green four times
byte-identical: the positive and the negative of each family, the allow file
and its per-token scope, a line at a tag named on the line, the provenance
column and the same cell under another header, a citation of absence that
holds and one that does not, a fence, a bare name beside a named directory, a
model id, a brace list with a pytest node id, an ambiguous basename, the
default tag, the three exit-2 guards, and the usage line. Proven both ways: a
copy of the gate with its bounds comparison removed fails exactly `NEG_LINE`
and `NEG_TAGLINE` (25 ok, 2 failed).

The scope was widened at the first bank (P0.2, the build spike): the gate
had read `docs/xpu/` only, and the bank's verdict, which cites the tag on
every line, was outside it until the gate was run over it by hand and
caught a flag the tag does not spell that way. Three arms joined, green
twice byte-identical: a page under `results/` is read by default
(`POS_RESULTS`), a bad path in it fails (`NEG_RESULTS`), and an explicit
`--docs` reads that directory alone (`POS_RESULTS_ONE`); 30 arms. Proven
both ways: the earlier bytes, which read `docs/xpu/` only, fail exactly the
two bank arms (28 ok, 2 failed).

Three defects of the gate itself were found at authoring time, each from
bytes: `git cat-file` with a path missing under a valid revision exits 128,
which the gate first read as a failed git command and refused to run; a
two-part name with no file extension was taken for a model id even when its
first part was a known directory, so a provenance cell escaped the scan; and
a pytest node id's `::` suffix was cut from the whole line instead of from
its own span, so the second span on the line lost its closing backtick.

The first full run over the fork's documents reported 26 errors and 23
advisories; every one was classified from bytes:

| Class | Count | Resolution |
| ----- | ----- | ---------- |
| planned or produced fork files (`VERDICT.md`, four runner names, the gate's own twin) | 14 | allowed as planned files; the twin was written next |
| citations of absence (`_typos.toml`, `tests/platform/`) | 4 | allowed as `!path` lines, after proving each absent at the tag and in the fork |
| image names (`vllm/vllm-xpu`, `vllm/vllm-openai-xpu`) | 4 | allowed; upstream's docker page writes both without a tag |
| `VLLM_TEST_XPU_HOST` | 2 | allowed: no upstream ref carries the prefix (v0.30.0, v0.35.0, `db6f004d7f`, `1d65a268ae`) |
| `--files` | 1 | allowed: the pre-commit framework's own flag |
| the suffix of a twin's name, from the pattern `*_twin.sh` | 1 | a gate defect: `*` joined the lookbehind, and the pattern is no longer a citation |
| `pyproject.toml`, `setup.py`, basenames held by several files at the tag | 10 | a gate rule: a root file of that exact name resolves first |
| bare names with two or three holders at the tag (`vllm/model_executor/layers/quantization/fp8.py`, `vllm/config/cache.py`, `vllm/v1/attention/backends/flash_attn.py`, `vllm/model_executor/model_loader/weight_utils.py`, `vllm/models/qwen4_exp/xpu/host_staged_embedding.py`, `vllm/models/qwen4_exp/xpu/ngram_embedding.py`) | 13 | each rewritten as the full path after reading the cited lines at the tag |

The gate over the final bytes, after every pass's sections were written:
0 errors, 0 advisories, 695 citations checked (422 paths, 124 lines, 34
variables, 115 flags) across 19 documents, base `v0.36.0rc1`.

## The model cards

[D-21](../directives.md) asked for the cards of every Qwen and Gemma
model the plan serves to be researched on the Hub, so that every
validation and test is inline with the models' capabilities, on the
premise that none of them supports video input. The cards, the processor
configurations they ship and the stock tag's registrations were read on
2026-12-20.

**What the cards say.** Three checkpoints are served:
`Qwen/Qwen3.8-27B-FP8`, `Qwen/Qwen4-35B-A3B-FP8` and
`google/gemma-4-31B`.
[The Qwen3.8 card](https://huggingface.co/Qwen/Qwen3.8-27B-FP8) states
"Native support for image and video understanding, from STEM diagrams and
documents to hour-scale videos" and a context length of "262,144
natively and extensible up to 1,000,000 tokens".
[The Qwen4 card](https://huggingface.co/Qwen/Qwen4-35B-A3B-FP8) carries
image and video input sections and "Context Length: 1,048,576
natively". [The Gemma 4 card](https://huggingface.co/google/gemma-4-31B)
lists the 31B model under "Text, Image" and "No Audio" in its family
table, with a 256K context window, and states "All models support image
inputs and can process videos as frames whereas the E2B, E4B, and 12B
models also support audio inputs". All three repositories are tagged
`image-text-to-text`.

| Checkpoint | Text | Image | Video | Audio | Context, the card | Thinking | Sampling, the card |
| ---------- | ---- | ----- | ----- | ----- | ----------------- | -------- | ----------------- |
| `Qwen/Qwen3.8-27B-FP8` | yes | yes | yes | no | 262,144; 1,000,000 with YaRN | on by default; `chat_template_kwargs` with `enable_thinking: false` switches it off | thinking 1.0 / 0.95 / 20; non-thinking 0.7 / 0.80 / 20 and presence penalty 1.5 |
| `Qwen/Qwen4-35B-A3B-FP8` | yes | yes | yes | no | 1,048,576 | on by default at `reasoning_effort` `high`; `off`, which `enable_thinking: false` equals, switches it off | the same two recipes |
| `google/gemma-4-31B` | yes | yes | yes, as frames | no | 256K | the card's control tokens belong to its chat protocol; the base release ships no chat template | 1.0 / 0.95 / 64 |

The sampling cells read temperature / top_p / top_k, the values each
card publishes for use with its APIs. The Qwen4 card adds that the model
"may judge a task simple enough to answer directly without thinking, even
at non-`off` reasoning effort levels"; the Gemma card documents its
prompt order, image before the text, and its video input, which it
processes as a sequence of frames.

**What the tag registers.** The stock server takes its modality limits
from the model's processing info. `Qwen2VLProcessingInfo` returns
`{"image": None, "video": None}` from `get_supported_mm_limits`
(`vllm/model_executor/models/qwen2_vl.py:865-866`), inherited by
`Qwen3VLProcessingInfo`, whose default limit is 32 videos
(`vllm/model_executor/models/qwen3_vl.py:934-935`), and by
`Qwen3_5ProcessingInfo` (`vllm/model_executor/models/qwen3_5.py:108`),
the class of both Qwen architectures; the XPU ports mark their vision
tower for image and video (`vllm/models/qwen3_5/xpu/model.py:739`,
`vllm/models/qwen4_exp/xpu/model.py:1091`) and register upstream's
`Qwen3VLMultiModalProcessor` (`vllm/models/qwen3_5/xpu/model.py:689`,
`vllm/models/qwen4_exp/xpu/model.py:1032`). The gemma architecture
allows images and video unconditionally and audio only when the
checkpoint's `audio_config` is set (`vllm/model_executor/models/gemma4_mm.py:318-319`,
`:336-341`), sampling at most 32 frames per video (`:159`); the base
release's configuration carries `audio_config: null`, so its audio
refusal is the tag's own (`:321-333`). A modality a model does not list
is refused before any forward pass: the validation reads its limit as
zero and raises the tag's validation error (`vllm/multimodal/processing/context.py:761-775`).

**What the lanes ask for.** The non-text lane sends one image and one
video to each model with a vision tower ([phases.md](phases.md) P0.3),
the two modalities all three cards support, and sends no audio, which
none of them supports. Its video is generated with the tag's own class
(`generate_synthetic_video`, `vllm/benchmarks/datasets/datasets.py:961`)
at 128 by 128 pixels and 16 frames: an even frame count for the Qwen
processors' two-frame temporal patch and a side that is a multiple of
their 32-pixel merged patch, and within gemma's 32-frame bound. The
Qwen cards document the server's default video sampling, `fps=2` with
`do_sample_frames=True`, and the `--media-io-kwargs` route to a custom
rate, which the lane does not need. The thinking faces follow the cards:
thinking is on by default on both Qwen models and switched off per
request with `enable_thinking`, and the battery reads the content and
the reasoning fields together, so a direct answer at a non-`off` effort
passes; the gemma postures are driven with plain completions, because
the base release ships no chat template (P0.3's record). The third host
leg's six video errors were the runner's own one-byte request, not the
models: the video's base64 rode the argument list of a client tool, and
the fix feeds it through the tool's standard input
(`tools/vllm-xpu/run_battery.sh`; the history in
[status.md](../status.md)).

**The limits that are a posture's.** The cards' context windows are the
models'; the windows the postures serve are chosen by the recipes and
the two cards' memory. The published Qwen postures and every target
posture carry `--max-model-len auto`, the engine's own arithmetic: one
262,144-token sequence of Qwen3.8 needs more than two of these cards
leave, and Qwen4's 1,048,576 fits none (P0.3's record). The published
gemma posture carries `--max-model-len 5120` because the recipe's XPU
override names it, at a tensor parallel of four; its 8K and 32K prefill
cells are therefore refused by the posture upstream publishes,
`Bad Request max_model_len=5120 input_len=8192`. That is a limit of the
posture, not of the model, and the runner records it red with that
cause; the target posture, at `--max-model-len auto` with the FP8 KV
cache, measures both cells.

**The one difference in a face.** The output battery's sampled face
ran at temperature 1.0, top_p 0.95 and top_k 20 with a per-prompt
seed, a determinism check rather than a quality benchmark: the Qwen
cards' thinking recipe, sampled with thinking off. The gemma card's
recipe differs in top_k (64), and the Qwen non-thinking recipe in
temperature, top_p and the presence penalty. The runner now carries
each card's recipe as a posture's own sampling parameters, in the
change that adds the guided-output lane (D-22), proven by its
whole-runner twin (L19): the four Qwen postures sample at the Qwen
cards' non-thinking recipe, temperature 0.7, top_p 0.80, top_k 20 and
presence penalty 1.5 (the fields that differ from the engine's
defaults, `vllm/sampling_params.py:301-326`; the cards' `min_p` 0.0
and `repetition_penalty` 1.0 are those defaults), and the two gemma
postures at the gemma card's, 1.0, 0.95 and 64. The twin reads every
sampled request of every posture against its recipe, and a copy of
the runner whose gemma postures sample at the Qwen recipe is seen
red by that census alone (`tools/vllm-xpu/run_battery_twin.sh`). The
stock image's answers at the recipe are measured in that change's
host leg, the guided-output lane's bank after the stock baseline.

## What the revalidation left open

- The GA tag `v0.36.0` (P0.0): not published at the mirror's head
  `1d65a268ae` on 2026-12-19.
- The GitHub fork, the owner's one external action.
- Every `census pending` row of the alignment ledger (P0.1).
- The online-quantization dispatch on `main`: at `1d65a268ae`
  `vllm/model_executor/model_loader/weight_utils.py` no longer names
  `_ONLINE_SHORTHANDS` (at the tag the dispatch is its line 374); the fork
  reads it again at the rebase rung.
