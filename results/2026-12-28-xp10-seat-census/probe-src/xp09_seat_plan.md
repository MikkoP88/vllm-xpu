# XP-10 seat-census leg plan (D-35 launch plan, host-side authored 2026-12-28)

The seat census's measured state (this record: blocks 1-5 of
`.scratch/xp09_seat_census1_record.md`): the perturbation is GLOBAL from
position 0, the prefill is ONE 69-token chunk, the slot-residue class is
closed by bytes, the collectives' kernel choice is shape-driven, the
sampler is closed. Two live classes remain; this leg discriminates them.

## The QUESTION (pre-declared)

The cross-pass logit perturbation (~0.01-0.14 top-1 delta; pos-0 top-2
gap swing ~0.33; no text flip under f32) is present at the FIRST sampled
token of a single-chunk 69-token cold prefill with identical request
bytes. Which class carries it:

1. STALE-BYTE COUPLING — in-boot accumulated state (boot history, prior
   requests' buffer lanes) enters the compute through masked/padded
   reductions (XPU-graph static-bucket padding, GEMM workspace residue).
2. RUN-TO-RUN GEMM NONDETERMINISM — the XPU/oneDNN stack is not
   bit-reproducible for identical shapes and inputs (split-k/heuristic
   instability).
0. NEITHER IN-BOOT — the perturbation appears only cross-pass through a
   namespace-coupled path (would reopen the salt axis as a compute
   carrier, contradicting the salt law's namespace-only reading).

## The MEASUREMENT (one leg, faces-only, in-boot repeats; two fresh
## boots GPU-serial — the head-f32 ladder's own leg shape)

Posture: the BANKED measurement row
`qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32` byte-for-byte (the f32 head
is the measurement arm — continuous values make exact-float cross-run
comparison meaningful; never an adopted posture) on the STOCK image
`vllm-xpu:v0.36.0-106a6bd8`, MTP k3, TP2, graph on.

- Boot 1 (fresh boot, quiesced start):
  - A1: `prompt03_thinking` probe, fresh salt `vllm-xpu-seat-a1` (cold).
  - A2: probe, fresh salt `vllm-xpu-seat-a2` (cold; the banked c/d pair
    re-measured back-to-back).
  - CHURN: the battery's longest greedy stem (a ~512-token generation,
    a different shape class; text discarded, no logprobs).
  - A3: probe, fresh salt `vllm-xpu-seat-a3` (cold, AFTER the churn —
    the churn-interleaved cold pair).
  - W1: probe, salt `vllm-xpu-seat-a1` AGAIN (warm on A1's blocks; its
    own comparison class, informs never gates).
- Boot 2 (fresh boot, same posture, quiesced start):
  - A1': probe, fresh salt `vllm-xpu-seat-a1` (cold; the same salt
    string re-created in a fresh namespace) — THE CROSS-BOOT PAIR.

Every probe is the banked ladder request byte-for-byte (temperature=0,
`logprobs=2`, `max_tokens=512`, the thinking template kwargs) with only
the `cache_salt` value differing — derived from the banked request JSON,
never retyped.

## The COMPARATOR (pre-declared math)

Exact float equality over all 512 positions' (top1 tok, top1 lp, top2
tok, top2 lp) pairs, plus: the first-divergent-position census, the
delta profile (min/max/percentiles of |d_lp1| over same-token
positions), the per-pass top-2 gap profile. The analyze script derives
from `.scratch/xp09_seat_census2.py` + `.scratch/xp09_seat_census1.py`
(the banked analyzer's own walk forms).

## The CRITERIA (pre-declared verdicts)

- V1 STALE-BYTE: A1 == A1' BIT-IDENTICAL (all 512 positions, exact)
  AND the in-boot cold pairs differ at the measured scale → the in-boot
  accumulated state is the carrier; the follow-up is a host-side hunt of
  the buffer class (graph-bucket padding reads, workspace residue) — NO
  FIX without a proven single buffer (law 13).
- V2 NONDETERMINISM: A1 vs A1' differ at the same ~0.01-0.14 scale as
  the in-boot cold pairs → the GEMM stack is not bit-reproducible
  run-to-run; the perturbation is an irreducible kernel-noise class; the
  census closes with the amplifier account complete (the bf16 head cast
  amplifies irreducible ~0.1-class noise at sub-margin seats) and NO
  engine change (the certified lanes stand).
- V3 SALT-REOPEN: A1 == A1' AND A1 == A2 == A3 all bit-identical
  (contradicting the banked c/d spread) → a namespace-coupled compute
  path exists; a new census block opens; no fix.
- The W arms inform, never gate: W1-vs-A1 measures the warm-vs-cold
  roundtrip (expect the flash-capture ~3e-3 class); a surprise there is
  a finding banked with the leg.
- GUARD: a token divergence (text flip) in any arm is recorded; it does
  not change the verdict paths (f32 margins are expected to hold).
- The churn axis: if A2-vs-A3 (churn-interleaved) deltas are LARGER than
  A1-vs-A2 (back-to-back) deltas, the churn shift is a stale-byte
  corroboration inside V1; equal scales stay silent on the axis.

## COST + GATES

Two fresh boots GPU-serial, ~10 requests, zero engine change; the runner
derives from the banked head-f32 ladder's shipped runner (count-asserted
edits at the derivation source, never a retype), the whole-runner local
twin GREEN TWICE before any rig contact (the pre-rig validation
directive), the five standing gates on the staged bytes, ship in a
separate ssh + md5, launch in a separate ssh call, no sleep-polls, the
hot-chain close, then the bank (redaction census first, SUMS last).

## NO-FIX declaration (law 13)

A measurement leg: no engine byte changes; whatever verdict lands, the
follow-up is a host-side read first, and any fix names its proven
buffer/cause from bytes — a verdict without a proven cause is a census
result, never a patch.
