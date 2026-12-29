# XP-15 Qwen4 fused hyper-connection off-leg plan (D-35 launch plan, host-side authored 2026-12-28)

The census verdict (the alignment ledger's XP-15 row): ADOPT the tag's
package whole; no file is imported; the fused hyper-connection
operations are the one P7 measured candidate. This leg is the P7 step
(1) off leg: the stock image measured against the bars, the patch only
where the measurement shows the gap.

## The candidate, precisely (from bytes)

The tag's `vllm/models/qwen4_exp/xpu/ops/hc.py` (458 lines) and the
predecessor's `vllm_gaudi/xpu/qwen4/ops/hc.py` (its r355 radiance
port, header bytes: "Triton ports of the fused combine + grouped
RMSNorm glue kernels ... no PDL ... launched unconditionally without
dependent-launch fences") are both fused combine + grouped RMSNorm
kernel files. The tag's is the newer lineage: the PDL fences are
guarded behind `current_platform.is_arch_support_pdl()` (dead on XPU —
the stock launch is the same no-PDL form), the row index carries an
int64 cast, and the call surface is richer (`GatedSharedMoEOutput` /
`BlockOutput`, the gated-shared-MoE combine the predecessor's file
lacks). The Triton kernel bodies are otherwise the same ports. The
a-priori expectation is parity; the leg proves it with cells or finds
the gap.

## THE BARS LOCATING RECORD (the P7 input, closed host-side)

The predecessor's canonical P7.8 wall-clock battery NEVER RAN before
the 2026-12-19 halt: its master plan carries ~25 future-tense "then
P7.8" mentions (lines 17390-18718, e.g. 17717-17719 "...round -> r432
-> P7.8 -> the P8 upgrade -> P7.8b), then the NEW P7.8c...") and its
own P7.0 record reads "perf is a P7.8 MEASUREMENT, never a promise".
The bank census (read-only, every path verified against the tree):

- r353 VERDICT (sha256 4a16dca7902da3e5..., line 113): the recipe's
  expectation "~330 tok/s single / ~2,660 tok/s @64" — a recipe-page
  number on other hardware, the file's own words "never a promise".
- r364 VERDICT (sha256 ee410a6f0b8dc60c...): 0 "tok/s" lines — the
  first-serve bank carries no rate cells.
- r383 VERDICT (verified present): 0 "tok/s" lines — the MTP-k3 bank
  carries no rate cells.
- r386 VERDICT (sha256 eca10a5435ba54ea..., line 123): the only
  measured rates anywhere — probe-scale A/B windows "11.8 / 6.4 tok/s
  vs B 9.8 / 8.4 tok/s", an acceptance instrument, never a throughput
  bar.
- The LMC-era banks (r429 and later) carry only the serve-logger
  window lines (~21-22 tok/s under the kv-fp8+LMC probe posture) — the
  known-flat logger class, never a bar.

NO canonical predecessor bar exists at any posture. The comparison
floor is therefore the fork's OWN prior measurement, the P0.3 stock
baseline (2026-12-20, image `vllm-xpu:v0.36.0rc1-0a987f57`):
`qwen4-35b-a3b-fp8_tp2_target` — boots 379/379 s, solo 138.628
(leg-3 repeat 138.618, +0%), aggregate 328.905 (331.588, -1%), prefill
8K 4917.15 (4916.47, +0%), 32K 5328.53 (5327.52, +0%); the
published-posture context +92% solo / +47% aggregate. The banked
leg3-vs-leg4 envelope (fresh boots each, the same image) is the
declared noise class: ±1%.

## THE QUESTION (pre-declared)

Does the CURRENT stock image `vllm-xpu:v0.36.0-106a6bd8` (the GA-era
rebuild — the P0.3 cells were measured on the rc1 image and the
rebase consumed upstream's GA bytes) hold the rc1-era target-posture
class on every cell — in which case the tag's fused hyper-connection
operations are measured at par and the predecessor's kernel-body forms
are owed nothing — or does any cell fall outside the banked envelope,
a delta that must then be attributed from bytes (the rebase, the boot
class, or the hc-ops path) before any patch rung opens?

## THE MEASUREMENT (one leg, faces-only, fresh boot, quiesced start)

The `qwen4-35b-a3b-fp8_tp2_target` posture byte-for-byte (the P0.3
posture.txt): `/models/qwen4-35b-a3b-fp8`, TP2, prefix caching, gmu
0.96, max-num-seqs 32, tool/reasoning parsers qwen4, kv fp8, MTP
`mtp:3` with `index_share_for_mtp_iteration`, the rust frontend,
graphs on — on the current stock image. The cell battery exactly as
the P0.3 legs ran it: boot a/b, solo, aggregate, prefill 8K/32K. No
engine change, no new instrument.

## THE CRITERIA (verdict paths, pre-declared)

- PARITY: every cell within the banked ±1% envelope of its rc1 cell →
  XP-15 RETIRES in the ledger with its measurement: the tag's fused
  ops measured at par, no patch owed — the predecessor's file is
  API-incompatible with the tag's call surfaces (the
  `GatedSharedMoEOutput`/`BlockOutput` combine) and its kernel bodies
  are the same no-PDL Triton ports, so an import would be an
  unnamed-gap deviation (law 14). Re-open condition: a later measured
  cell (P10's full matrix or any later battery) below the rc1 class
  at this posture with the hc path proven as cause.
- DRIFT: any cell beyond ±1% but within ±5% → a banked finding naming
  the cell and the delta; the candidate still retires at par (no
  hc-ops cause is declarable from a delta this small — the
  predecessor's own probe-scale A/B deltas were larger); the drift
  record joins P10's watch list.
- GAP: any cell beyond ±5% → root-cause FIRST from bytes (law 13):
  the serve logs and kernel windows, the upstream rc1-to-GA delta on
  the `qwen4_exp` package (read from the tag diff, host-side), the
  boot class — only a cause PROVEN to live in the hc-ops path opens
  the on-leg rung (the predecessor's kernel-body forms as a minimal
  file/patch with provenance); any other cause banks with the leg and
  the candidate retires with the cause named.
- GUARD: a boot failure or serve refusal is the leg's own record,
  root-caused from the serve bytes; it never auto-opens the patch
  rung.

## COST + GATES

One fresh boot (~379 s class) + the battery; zero engine change. The
runner derives from the committed battery runner (count-asserted edits
at the derivation source, never a retype); the whole-runner local twin
GREEN TWICE before any rig contact (the pre-rig validation directive);
the five standing gates on the staged bytes; ship in a separate ssh +
md5; launch in a separate ssh call; no sleep-polls; the hot-chain
close; the bank (redaction census first, SUMS last) under
`results/<launch-date>-xp15-qwen4-offleg/` with this plan banked in
its probe-src.

## NO-FIX declaration (law 13)

A measurement leg: no engine byte changes. Whatever verdict lands, the
follow-up is a host-side read first, and any fix names its proven
cause from bytes — a verdict without a proven cause is a measurement
result, never a patch.
