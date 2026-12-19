# Status

The fork's status ledger: where the project is, what was completed last, and
what is next. Read it at the start of every session and regenerate it at
every phase or validation-leg boundary. It is tracked and carries no
addresses; the machine-local facts are in the untracked `CLAUDE.local.md`.

## Current position (2026-12-19)

- **Phase.** P1, the repository, governance, and tooling phase.
- **Base tag.** `v0.36.0rc1` (`89a179d9`). The GA tag `v0.36.0` was not
  published at this date (the mirror's `main` is `1d65a268ae`, 418 commits
  past the tag); the tag-freeze gate (P0.0) is open and checks daily.
- **Last completed step.** P1's work: the governance set under `docs/xpu/`,
  the tools under `tools/vllm-xpu/` with a whole-runner twin per gate, the
  wiring commits (the `typos` exclude entry and the index wiring), and the
  plan's three revalidation passes (three sweeps and three naming passes
  each, [plan/revalidation.md](plan/revalidation.md)), the last two under
  the owner's directives D-16 and D-17. The gates pass on every touched
  file (upstream's pre-commit hook set, on which only its own Windows-host
  artifacts fail; the documentation validator; the citation gate; the leak
  sweep; the legacy sweep; the patch series check); the commits are on
  `main` and pushed to `origin`.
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
| P1 Repository and governance | in progress | this document set; the gates and their twins pass; the commits are on `main` |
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
- The gemma target is the base checkpoint `google/gemma-4-31B` (D-20, which
  reversed D10 in [plan/README.md](plan/README.md)); the base checkpoint has
  no upstream baseline of its own, which P0.3 records.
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
