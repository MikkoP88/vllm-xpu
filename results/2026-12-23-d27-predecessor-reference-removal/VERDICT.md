# VERDICT — D-27: the predecessor's reference model removed from the fork's banks

Date: 2026-12-23. Owner directive D-27 (recorded verbatim in the untracked
governance layer, `docs/xpu/directives.md`): every element, model and note of
the predecessor project's reference model is to be fully removed from the
docs and every place. The predecessor's reference model was never part of
this plan; it was the halted project's own serving incumbent, used by this
fork's early battery runner only as a port-identity probe and a close-time
generation proof.

## What was removed from the banks (this record carries no name of the model)

27 files, every one a banked close-step probe (a completions request and its
response, the request naming the reference model) or the reference
identity read. `removed-files.txt` in this bank lists each removed
path with its SHA256 — the file's own pin from its bank's `SHA256SUMS`,
verified against the file bytes immediately before the removal.

Three lines of `results/2026-12-20-p0-stock-baseline/host-model-census.txt`
(the three model-directory rows of the reference model in the `/models`
listing of 2026-12-20) were deleted; the rest of the listing stands as the
leg wrote it. Two verdicts were edited where they named the model or cited a
removed file: `results/2026-12-21-p0-gemma-reference/VERDICT.md` (the
identity sentence, the two record listings) and
`results/2026-12-23-p2-memcpy-probe/VERDICT.md` (the close-generation
citation). No other bank text changed.

## The frozen-bank resolution

The seven affected banks are frozen (every file pinned in its `SHA256SUMS`).
The directive overrides the freeze for exactly these entries: each bank's
`SHA256SUMS` was re-frozen in place — the removed files' pins dropped, the
two edited files re-pinned to their new bytes, no self-line, written last.
The historical commits keep the removed bytes (no history rewrite; the
`github` `main` is protected), so every digest above stays verifiable
against `git show <commit>:<path>` at the commit preceding this bank.

| Bank | Pins dropped | Pins re-pinned |
| --- | --- | --- |
| `2026-12-19-p0-build-spike/` | 10 | 0 |
| `2026-12-20-p0-stock-baseline/` | 4 | 1 |
| `2026-12-21-p0-gemma-reference/` | 1 | 1 |
| `2026-12-21-p0-guided-lane/` | 2 | 0 |
| `2026-12-21-p2-graph-replay/` | 2 | 0 |
| `2026-12-22-p2-serving-trace/` | 6 | 0 |
| `2026-12-23-p2-memcpy-probe/` | 2 | 0 |

## The host side (the rig's own manifest is the record)

The rig's removal ran in two passes on 2026-12-23 (13:52:52Z, 14:02:48Z),
manifest first: containers, the model directories, the runtime stores, the
staging trees, the Hugging Face cache entry, the scripts and notes naming the
model (the census's own text match, 218 files), and the named elements in
sub-directories (3 directories, 6 files). Free space went from 744 GB to
1.1 TB. The host manifests (`/root/build/logs/d27_removal_20261223_135252/`
and `/root/build/logs/d27_removal_pass2_20261223_140248/`, each with
its before-manifest and the manifest's digest) carry the per-element digests; they
stay on the host because the paths name the model.

Left in place and reported, not elements of the model by identity: the
predecessor's docker images (their containerd snapshots carry the model's
layers; ~250 GB, rebuildable from the halted project's repositories), the
predecessor's run logs (353 log files, 142 log directories), its working
trees whose text mentions the model (~60 GB), and upstream's own base-tag
files that name their model of the same family (`recipes/`, `tests/evals/`,
`tests/models/qwen4_exp/`, `docs/features/`) — upstream content, never
edited.

## What it means for the plan

The battery runner's reference-engine dependency (the `VLLM_TEST_XPU_REFERENCE_*`
contract: the identity gate, the stop, the close-time restore) is retired at
its next derivation: the greedy baseline for every pair is the banked stock
battery, never a serving incumbent. The legacy sweep gains the model's tokens
so no fork-owned byte can reintroduce them.
