# Status

The fork's status ledger: where the project is, what was completed last, and
what is next. Read it at the start of every session and regenerate it at
every phase or validation-leg boundary. It is tracked and carries no
addresses; the machine-local facts are in the untracked `CLAUDE.local.md`.

## Current position (2026-12-19)

- **Phase.** P1, the repository, governance, and tooling phase.
- **Base tag.** `v0.36.0rc1` (`89a179d9`). The GA tag `v0.36.0` was not
  published at this date; the tag-freeze gate (P0.0) is open and checks
  daily.
- **Last completed step.** P1's work: the governance set under `docs/xpu/`,
  the tools under `tools/vllm-xpu/`, the wiring commits (the `typos` exclude
  entry and the index wiring), and the plan's three
  revalidation sweeps and three naming passes
  ([plan/revalidation.md](plan/revalidation.md)). The gates pass on every
  touched file (upstream's pre-commit hook set, the documentation validator,
  the leak sweep, the legacy sweep, and the patch series check); the commits
  are on `main` and pushed to `origin`.
- **Next step.** P0.0: check for the GA tag. Then P0.1, the census, which
  replaces every `census pending` row of the
  [alignment ledger](registry/alignment-ledger.md) with the upstream read at
  the frozen tag.
- **Hardware host.** No leg is running; the host serves its reference
  engine. The first fork image is not built yet (P0.2).
- **The predecessor project.** Halted by directive D-01
  ([directives.md](directives.md)) and a read-only donor. Its last validation
  leg closed and its reference engine was restored before the halt.

## Phase table

| Phase | State | Note |
| ----- | ----- | ---- |
| P0.0 Tag freeze | open | `v0.36.0` GA not yet published |
| P0.1 Census | pending | starts after P1 closes |
| P0.2 Build spike | pending | |
| P0.3 Stock baseline | pending | |
| P1 Repository and governance | in progress | this document set; the gates pass; first commits landing |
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

- The GitHub fork of the repository is the owner's one external action; the
  `github` remote is wired when it exists. Until then `origin` is the push
  target.
- The gemma target checkpoint follows upstream's recipe (decision D10 in
  [plan/README.md](plan/README.md)); the owner may overrule it.
- The plan's revalidation sweeps are recorded in
  [plan/revalidation.md](plan/revalidation.md); a material rewrite of a phase
  re-runs them.

## History

| Date | Event |
| ---- | ----- |
| 2026-12-19 | The fork is created from the local upstream mirror at `v0.36.0rc1` with the `upstream` and `origin` remotes; the predecessor project is halted and becomes a read-only donor (D-01, D-02, D-04, D-05, D-06). |
| 2026-12-19 | P1: the governance set, the tools, the index wiring, and the first commits. |
| 2026-12-19 | The plan's three revalidation sweeps and three naming passes; the upstream mirror refreshed to the current `main` (`0de17f47d8`) so the collision checks read current bytes. |
