# XPU fork: agent guide

Read this before changing anything in the fork that is not a plain upstream
contribution. The root [AGENTS.md](../../AGENTS.md) holds vLLM's own design
principles and contribution policy; they apply here unchanged. This guide adds
what the fork needs on top.

## Read first

1. [status.md](status.md): where the fork is. The current phase, the last
   completed step, the next step. Read it at the start of every session and
   regenerate it at every phase or validation-leg boundary.
1. [plan/README.md](plan/README.md): the goal, the evidence base, the decisions.
1. [plan/phases.md](plan/phases.md): the phase you are in, with its inputs,
   outputs, and gates.
1. [rules.md](rules.md): the laws. [directives.md](directives.md) holds the
   owner's directives they derive from, verbatim.

## The directive everything else follows

Keep every change in line with vLLM upstream. Search the upstream bytes at
the base tag and on `main` before writing a line: if upstream has the
mechanism, the name, the config field, the environment variable, or the fix,
use it verbatim. A patch exists only for a measured gap that upstream does not
close, names that gap, and is deleted when upstream closes it. All details are
in [rules.md](rules.md) and [naming.md](naming.md).

## Repository shape

- One git parent: `upstream` is vllm-project/vllm (by way of a local mirror).
  The fork is `origin`; a GitHub fork is the second push target. Sync only
  from upstream release tags, never from `main`; never push to `upstream`.
- `main` sits on an upstream release tag plus the patch series plus the
  fork's governance commits. One branch per patch item,
  `feat/xpu-<NN>-<slug>`; release branches `rel/xpu-v<tag>-b70-cert<N>`.
- Two commit classes, never mixed in one commit:
    - **Series commits** touch only upstream paths. They carry upstream's
    bracket-tagged subject (`[Perf][XPU] ...`), a `Signed-off-by`, and the
    tests and docs an upstream PR would carry. They are the patch series.
    - **Fork commits** touch only fork paths (`docs/xpu/`, `tools/vllm-xpu/`,
    `results/`, `patches/`), tagged `[Docs][XPU-Fork]`, `[CI][XPU-Fork]`, or
    `[Misc][XPU-Fork]`. They never enter the series.
- `tools/vllm-xpu/patch_series.sh verify <tag>` proves the split and that the
  series applies cleanly on the tag and reproduces `main` on product paths.
  Every gate has a twin beside it (`patch_series_twin.sh`,
  `validate_docs_twin.sh`, `leak_sweep_twin.sh`, `legacy_sweep_twin.sh`,
  `check_citations_twin.sh`) that proves the gate itself; a twin is run
  twice, byte-compared, after any change to its gate
  ([validation.md](validation.md#the-runner-twin)).

## Session protocol

1. **Start.** Read [status.md](status.md). Confirm the working tree is clean,
   the current tag is the plan's frozen tag, and no validation leg is still
   running on the hardware host (a leg is never killed mid-flight).
1. **Work.** Follow the phase's steps in order. For every change: read the
   upstream bytes first, then the [patch workflow](workflow.md).
1. **Close.** Update [status.md](status.md) and the
   [alignment ledger](registry/alignment-ledger.md); run the gates
   (`pre-commit run`, `python tools/vllm-xpu/validate_docs.py`,
   `tools/vllm-xpu/leak_sweep.sh`, `tools/vllm-xpu/legacy_sweep.sh`,
   `python tools/vllm-xpu/check_citations.py`,
   `tools/vllm-xpu/patch_series.sh verify`), and the twin of any gate whose
   bytes changed, twice, byte-compared; commit with the right class; push to
   both remotes, and read the remote back: `git ls-remote origin` prints
   the commit that `git rev-parse main` prints. A line in
   [status.md](status.md) that says the commits are pushed is written after
   that read-back.

If a bug or a failure appears, stop and prove its cause from the failing
bytes before changing anything; [rules.md](rules.md) states the law and
[trap-laws.md](trap-laws.md) the classes already paid for.

## Patch protocol in brief

1. Measure stock upstream on the target hardware; write the gap down with
   numbers (the phase's baseline battery).
1. Search upstream: the tag, `main`, open issues and recent PRs; then the
   dependency upstreams (the kernels package, LMCache, PyTorch XPU, Triton,
   the oneAPI toolchain); then the vendor documentation and technical
   publications. Record the finding as the patch's "upstream read", with its
   sources, and state why the change is technically possible on the hardware
   ([rules.md](rules.md) L23).
1. Implement the minimal delta with upstream's names; add an upstream-style
   test under `tests/`, and add its path to a job in
   `.buildkite/intel_jobs/` or to a suite of
   `.buildkite/scripts/hardware_ci/run-intel-ci-test.sh` that a job runs.
   Upstream's `check-test-tethering` hook fails any test that no Buildkite
   job collects.
1. Validate per [validation.md](validation.md): local checks, upstream's XPU
   suites, the fork's battery on the hardware host, A/B against the baseline
   with the patch on and off.
1. Document per [workflow.md](workflow.md), land, and add the row to the
   [alignment ledger](registry/alignment-ledger.md).

## Validation in brief

- Nothing runs on the hardware host before its runner passes a local
  whole-runner twin, proven both ways and green twice.
- A measurement never reuses an engine; a battery-only leg may reuse a live,
  verified engine on the same image.
- Throughput claims count real tokens; instrumented baselines are never the
  reference; a change is proven by its own on/off pair on the same image.
- Every bank is born complete: a `VERDICT.md`, the logs, and a `SHA256SUMS`
  generated last, under `results/YYYY-MM-DD-<phase>-<slug>/`.

## Hardware host in brief

The host runs one serving engine at a time. Consecutive legs on the same image
chain without a restart; a new image or posture, a GPU fault, or a wedged
engine ends the chain. After any GPU fault, the reference engine is brought
back with the clean restore recipe and a kernel-event check before anything
else runs. The generic procedure is [rig-manual.md](rig-manual.md); the
address, the credential handling, and the name of the host's reference engine
are machine-local and live only in the untracked `CLAUDE.local.md` at the
repository root.

## Hard prohibitions

- No secrets, private host addresses, credentials, or private identities in
  tracked files. `tools/vllm-xpu/leak_sweep.sh` must exit 0 before every push.
- No internet publishing; pushes go to the fork's own remotes only.
- No runtime change outside a gated validation leg.
- No subagents.
- No attribution trailers in commits; upstream's DCO `Signed-off-by` only.
- No legacy names from the predecessor project in code, configuration, docs,
  or tooling. They appear only in the `registry/` provenance columns, the
  rename map in [naming.md](naming.md), and the verbatim directives in
  [directives.md](directives.md). `tools/vllm-xpu/legacy_sweep.sh` must exit
  0 before every push.

## Where to record what

| Fact | Record |
| ---- | ------ |
| Phase state, next step | [status.md](status.md) |
| A patch's gap, upstream read, decision, retirement | [registry/alignment-ledger.md](registry/alignment-ledger.md) |
| An environment variable the fork adds or reuses | [registry/env-registry.md](registry/env-registry.md) |
| A measured failure and its cause | [trap-laws.md](trap-laws.md) and the leg's bank |
| A directive from the owner | [directives.md](directives.md), then the rule it changes |
| A validation leg | `results/YYYY-MM-DD-<phase>-<slug>/` with `VERDICT.md` |
