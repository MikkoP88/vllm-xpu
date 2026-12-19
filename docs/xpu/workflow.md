# Patch workflow

How a change is proposed, validated, landed, and retired in the fork. The
laws behind each step are L1 to L4, L7, L8, L22, and L23 in
[rules.md](rules.md); the names are in [naming.md](naming.md).

## Choose the commit class first

Every commit belongs to exactly one of two classes, decided by the paths it
touches. A commit never mixes them; `tools/vllm-xpu/patch_series.sh verify`
proves the split.

| Class | Touches | Subject | In the patch series |
| ----- | ------- | ------- | ------------------- |
| Series | upstream paths only: `vllm/`, `tests/`, `.buildkite/`, `docker/`, `docs/` outside `docs/xpu/`, root files | `[<Type>][<Scope>] <imperative subject>` with upstream's tags | yes |
| Fork | fork paths only: `docs/xpu/`, `tools/vllm-xpu/`, `results/`, `patches/` | `[<Type>][XPU-Fork] <imperative subject>` | no |

A change to an upstream configuration file that exists only because of fork
content is a series commit by the path rule, one line per file: an index
that wires fork content in (one line in the root `AGENTS.md` guide list, one
in the docs navigation, the docs exclude list) as `[Docs][XPU] ...`, the
last commit of the series; or an entry in the `typos` exclude list of
`pyproject.toml` for the one fork file that must not be spell-checked, the
verbatim directives, as `[CI][XPU] ...`. The series alone is a product
tree: its docs index names a section that exists only on the fork's `main`.

## A series patch, step by step

1. **Branch.** `git switch -c feat/xpu-<NN>-<slug> main`.
1. **Read upstream first.** The base tag and `main`: what upstream does
   about the problem, by file and line; which issues and pull requests
   touch it. Then the dependencies the change stands on (the kernels
   package, LMCache, PyTorch XPU, Triton, the oneAPI toolchain) and the
   vendor documentation and technical publications that show the change is
   possible on the hardware (L23). The finding is the patch's "upstream
   read", with its sources, and is recorded in the
   [alignment ledger](registry/alignment-ledger.md).
1. **Prove the gap.** A measurement or a failing test on the stock tree at
   the tag: the number or the bytes that show the gap. No patch without one.
1. **Implement the minimal delta.** Upstream's names, locations, and
   mechanisms; the fewest lines that close the gap. A fix lands only after
   its cause is proven from the failing bytes.
1. **Test the upstream way.** A test under `tests/` next to the code it
   covers, named `test_xpu_<subject>.py` or `test_<subject>_xpu.py` when it
   is XPU-specific, and collected by an Intel job: its path appears in a job
   under `.buildkite/intel_jobs/` or in a suite of
   `.buildkite/scripts/hardware_ci/run-intel-ci-test.sh` that a job runs.
   Upstream's `check-test-tethering` hook rejects a test that no Buildkite
   job collects.
1. **Pass upstream's hooks.** `pre-commit run --files <touched files>` with
   the upstream hook set. Nothing is skipped and nothing is suppressed, and
   no hook is reconfigured outside upstream's own configuration files: the
   fork's one entry in them is `docs/xpu/directives.md` in the `typos`
   exclude list of `pyproject.toml`, because a verbatim quotation is not
   corrected. On a Windows checkout three of upstream's hooks report the
   platform or upstream's own bytes, not the fork's content: `ty` on
   upstream's own files (POSIX-only stdlib attributes), `update-dockerfile-graph`
   (it runs under `/bin/bash`), and `check-agent-files`, whose directory set
   comes from `Path.parents` and so carries backslashes there: every
   directory link of upstream's own agent files, a bare `#anchor` link
   included, is reported missing. The same hook rejects a link to a file
   that is not in the index yet (stage first). A finding on a fork file is
   the fork's to fix.
1. **Validate on the hardware.** Per [validation.md](validation.md):
   upstream's XPU suites in the image, the fork's battery, and the on and
   off pair against the baseline. The runner was twin-proven before it ran.
1. **Commit.** `git commit -s`, one commit per patch, in the form below.
1. **Land.** `git switch main && git merge --ff-only feat/xpu-<NN>-<slug>`;
   a branch with several commits is squashed first, so history stays linear.
   Add the ledger row, write the patch document, run the gates, push to both
   remotes, and read the remote back: `git ls-remote origin` prints the
   commit that `git rev-parse main` prints. The fork's `main` tracks
   `origin/main`, so `git status -sb` measures against the fork's own
   remote; a status line that says the commits are pushed is written after
   the read-back.

## Commit message forms

A series commit:

```text
[<Type>][<Scope>] <imperative subject, no period>

Upstream gap: <path and line at the base tag, and what is missing there>
Upstream read: <what the tag and main already do; the issues and PRs checked; the dependency and vendor sources that make the change possible>
Change: <the minimal delta, and why this shape>
Evidence: <the results/ bank that proves it>
```

A fork commit:

```text
[<Type>][XPU-Fork] <imperative subject, no period>

<what changed, and which phase or bank it serves>
```

The types are upstream's (`docs/contributing/README.md`, "PR Title and
Classification"): `Bugfix`, `Feature`, `Perf`, `Refactor`, `CI` or `CI/Build`,
`Test`, `Doc` or `Docs`, `Misc`. The scopes are upstream's, complete: `Model`,
`Frontend`, `Rust Frontend`, `Core`, `Kernel`, `Model Runner V2` or `MRV2`,
`Attention`, `Multimodal`, `Quantization`, `MoE`, `Spec Decode`, `LoRA`,
`KV Connector`, `KV Offload`, and the hardware scopes `ROCm`, `XPU`, `CPU`,
`Hardware` with a vendor behind it (`[Hardware][Vendor]`). A type tag comes
first and the scope tags after it, as upstream's examples order them
(`[Bugfix][KV Offload] Fix block accounting`). Every commit carries
`Signed-off-by` and no other trailer.

## The patch document

Every series patch ships `docs/xpu/patches/<NN>-<slug>.md` with these
sections, listed in `docs/xpu/.nav.yml`. The directory is created with the
first patch. A patch whose document is incomplete does not land.

1. **Summary**: what changes, for which models and hardware.
1. **The gap, with evidence**: the measured symptom (the bank, the numbers)
   and the root cause from bytes.
1. **Upstream read**: file and line at the base tag and on `main`; the
   verdict (adopt upstream, absent upstream, fork-only by necessity); the
   named gap; the sources that make the change possible (the dependency
   upstreams and materials, the vendor documents and publications), each
   with a link (L23).
1. **The change**: design, touched files, and the minimal-delta argument.
1. **Names**: every environment variable, config field, and data type name
   introduced or used, with defaults and what each replaces.
1. **Validation**: the legs, gates, and bars that prove it, red then green.
1. **Contribution readiness**: the upstream pull request story and what
   blocks it today.
1. **Provenance**: the donor file and its checksum, and the byte
   relationship (verbatim, re-cut, rewritten) with the derivation diff
   banked.
1. **Retirement condition**: the upstream change that makes the patch
   unnecessary.

## Retiring a patch

At every rebase onto a new release tag, each patch's retirement condition is
checked against the new bytes. A patch upstream made redundant is deleted in
the rebase commit, its ledger row marked retired with the upstream commit
named. A patch whose gap moved is re-cut minimal against the new bytes, and
the cause of every conflict is analyzed before anything is resolved.

## The rebase rung

1. Fetch the tag in the local upstream mirror, then `git fetch upstream
   --tags` in the fork.
1. `git rebase --onto <new-tag> <old-tag> main`.
1. Check every retirement condition; drop, re-cut, or carry each patch.
1. Regenerate `patches/` and run `tools/vllm-xpu/patch_series.sh verify
   <new-tag>`.
1. Build the image, run the stock and patched batteries
   ([validation.md](validation.md)), and bank them.
1. Update [status.md](status.md), the ledger, and the per-tag toolchain table
   in [build.md](build.md); push to both remotes.

## Changing the governance set

A new directive goes into [directives.md](directives.md) verbatim and then
into the rule it changes. The class of a measured failure goes into
[trap-laws.md](trap-laws.md). A phase boundary regenerates
[status.md](status.md). These are fork commits and pass the same gates.
