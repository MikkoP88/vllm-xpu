# Status

The fork's status ledger: where the project is, what was completed last, and
what is next. Read it at the start of every session and regenerate it at
every phase or validation-leg boundary. It is tracked and carries no
addresses; the machine-local facts are in the untracked `CLAUDE.local.md`.

## Current position (2026-12-19)

- **Phase.** P0, the foundation. P1 is closed and P0.1, the census, is
  closed; P0.2, the build spike, is in progress: its runner is proven and
  the first image is next.
- **Base tag.** `v0.36.0rc1` (`89a179d9`). The GA tag `v0.36.0` was not
  published at this date (the mirror's `main` is `cde8b75cbc`, 423 commits
  past the tag, none touching a censused file); the tag-freeze gate (P0.0)
  is open and checks at every loop pass.
- **Last completed step.** The P0.2 runner proof:
  `tools/vllm-xpu/run_boot_generate.sh` boots the image under test in the
  five postures of the spike (Qwen3.8-27B eager and with graphs, Qwen4
  35B-A3B-FP8 with MTP, Gemma-4-31B at two memory-utilization values),
  takes one real generation per model, censuses the posture flags from the
  engine's own configuration line, runs the oneCCL allreduce probe
  (`tools/vllm-xpu/allreduce_probe.py`) in the two-card ring posture at
  the chain end, and restores the reference engine through the host's
  recipe. Its whole-runner twin (`run_boot_generate_twin.sh`) is green
  twice, byte-identical, over 31 arms: the healthy path twice, one negative
  arm per gate, the continue chain, and a runner with the generation gate's
  two judging lines removed. The twin found five runner defects before any
  host contact (the chat endpoint, an unbound variable under `set -u`, a
  division by zero at a zero poll interval, a configuration census written
  in an invented form and rewritten from the tag's `VllmConfig.__str__`,
  and the probe's place in the chain). The environment registry lists the
  runner's nineteen variables; [validation.md](validation.md) names the
  informational verdict line. Before it, P0.1: every row of the
  [alignment ledger](registry/alignment-ledger.md) names file and line at
  the tag and the state on `main`; no row is pending. Nine rows are retired
  at their pins (seven vLLM rows, two kernels rows), sixteen are planned
  behind their phase measurements (twelve vLLM, three kernels, one
  LMCache), and the two wiring rows are landed. The
  [inventory](registry/inventory.md) carries the same verdicts, the
  [environment registry](registry/env-registry.md) reuses two more upstream
  variables (`VLLM_USE_BREAKABLE_CUDAGRAPH`, `VLLM_USE_RUST_FRONTEND`), and
  the ledger's stock-posture section answers the two recipe questions: the
  eager requirement of upstream's Qwen3.8-27B recipe is the state of an
  image older than the graph default of PR #51600 (in the tag's history),
  and each recipe flag is read at the tag with its disposition on the
  two-card host. Before it, P1: the governance set, the tools with a
  whole-runner twin per gate, the wiring commits, and the plan's three
  revalidation passes ([plan/revalidation.md](plan/revalidation.md)).
- **Next step.** P0.0: check for the GA tag at every loop pass. P0.2: ship
  the checkout to the hardware host, build the first image with
  `tools/vllm-xpu/build.sh` (build time, disk use, and the toolchain
  listing recorded), run the runner once on it (one real generation per
  model, the eager comparison, the allreduce probe), and bank the leg
  under `results/<date>-p0-build-spike/`. If the source build fails or is
  impractical, the cause is analyzed from the build bytes and the fallback
  (the official wheel plus in-tree patches, or the official image) is
  recorded with its own proof before P2 starts.
- **Hardware host.** No leg is running; the host serves its reference
  engine (identity proven through `/v1/models`); 132 GB free on the
  Docker filesystem; the first fork image is not built yet (P0.2).
- **The predecessor project.** Halted by directive D-01
  ([directives.md](directives.md)) and a read-only donor. Its last validation
  leg closed and its reference engine was restored before the halt.

## Phase table

| Phase | State | Note |
| ----- | ----- | ---- |
| P0.0 Tag freeze | open | `v0.36.0` GA not yet published |
| P0.1 Census | done (2026-12-19) | no pending row; nine retired, sixteen planned, two landed |
| P0.2 Build spike | in progress | the runner and its twin proven (green twice); the first image, the leg, and the bank remain |
| P0.3 Stock baseline | pending | |
| P1 Repository and governance | done (2026-12-19) | the gates and their twins pass; the commits are on `main` and read back from `origin` |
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
| 2026-12-19 | P0.1, the census: every predecessor unit read against the tag and `main`, with the verdict in the ledger and the inventory; the stock-posture section answers why upstream's Qwen3.8-27B recipe requires `--enforce-eager` and what each of its flags is. P1 closed on its gate. The mirror at `cde8b75cbc`. |
| 2026-12-19 | The P0.2 runner proof: `run_boot_generate.sh` with the allreduce probe and its whole-runner twin, green twice byte-identical over 31 arms before any host contact; five runner defects and eight twin defects caught locally, each from the bytes. |
