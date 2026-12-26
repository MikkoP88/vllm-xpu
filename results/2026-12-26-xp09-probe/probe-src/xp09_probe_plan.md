# XP-09 probe launch plan (D-35) — the in-image KV round-trip probe

Authored 2026-12-26, BEFORE any rig time (D-35; D-36 host-side first).
The rung the bank `results/2026-12-26-xp09-onlegs/` names: split the
MX-KV quality defect's cause class with one measurement leg.

## The question

The bank proved the defect PRECISION-INDEPENDENT (the calibration
fp8-KV lane byte-exact 18/18 vs stock; both MX lanes byte-identical
degenerate on 6/9 incl. every degenerate cell). Which stage of the
MX store→read chain diverges from the bit-law reference at REAL
request geometry — the geometry the unit pins never cover?

## The suspects, each named from code (the classes the probe splits)

1. **S-SCALE — the store-side E8M0/encode path at real value
   distributions.** `store.py` mirrors `quant.ceil_log2_exact` exactly
   and is pinned byte-exact on `randn` fixtures
   (`test_store_kernel_bytes_match_reference`), but real model K/V
   group-amax distributions (bf16 activations, GQA Hk=4, D=256) hit
   scale codes the fixture never samples.
2. **S-READ — the unpack/dequant read path at real paged geometry.**
   `dequant.py` + the v2 decode lane are pinned exact at N=48 on ONE
   block; serving walks ~234 blocks for the 14931-token probe prompt
   with real block tables, partial tiles, GQA 24/4.
3. **S-V5 — the verify lane's packed-fp16 deltas (mxfp8 only).**
   `mx_decode_rows_dot` carries NO unit pin. Its K2/K3 lanes
   dequantize into fp16 with `_f16_scale` clamping scales to
   [2^-14, 2^15] (`decode.py:93`), cast the query to fp16
   (`decode.py:413-420`), and run the score path on fp16 operands
   with f32 accumulate — the kernel's own comment declares a 2e-3
   gate vs v2 (`decode.py:384`). mxfp8's EVERY MTP verify step rides
   this lane (the impl's pinned dispatch,
   `vllm/v1/attention/backends/mxfp_attn.py:604-608`).
   Cannot alone explain the mxfp4 divergence (mxfp4 rides v2 at solo
   shapes) — but must be MEASURED to attribute the mxfp8 lane.
4. **S-META — the TQ metadata integration (shared, structural).**
   The impl inherits `TurboQuantMetadataBuilder` with
   `_init_reorder_batch_threshold(1, ...)` — batch reorder at
   threshold 1 — plus TQ slot_mapping/block_table laws. A
   wrong-row/wrong-limit read here is format-independent and absent
   from the fp8 lane (different backend). Not coverable by raw
   kernel fixtures at all: only the real engine's metadata can
   prove it.
5. **S-INHERENT — none of the above.** If S1-S4 are clean at real
   geometry, the perturbation is the MX quantization error itself
   amplified at real geometry (chunked-prefill re-reads, MTP draft
   loops) beyond the fp8-per-tensor class — a format verdict, not a
   code defect, and the lane closes as banked data per its
   retirement condition.

## The minimum measurement (one leg per dtype, the incumbent image)

Image `vllm-xpu:v0.36.0-106a6bd8` (the measured legs' own bytes — the
probe is TEST code, no runtime change, NO rebuild). Per dtype
(mxfp8, mxfp4 — two legs, sequential GPU use, the process-wide
one-format law):

- **Capture** (the exec-hook pattern — import hook, patched at class
  level inside every worker process; never a runtime-file edit): a
  probe hook module wraps `MxfpAttentionImpl._store_kv` and
  `_prefill_attention`. CAPTURE-SAFETY LAW: serving decode/verify
  steps replay inside XPU graphs — a wrapper doing `.cpu()` there
  would poison the replay (the pageable-H2D-under-capture class) —
  so the hook captures only EAGER calls, guarded by the stream's
  capture state, and skips silently under capture. The eager surfaces
  are exactly the real-data surfaces: the chunked-prefill STORES
  (prefill never replays) and the CONTINUATION-prefill calls (the
  dequant + flash path). Each capture saves key/value/slot_mapping
  (cpu clones), the touched pool blocks PRE and POST (the engine's
  warmup leaves garbage in the pool — never assume zeros), the
  metadata fields (block_table/seq_lens), and the call's output.
  The engine boots the banked probe prompt (14931 tokens, chunked
  prefill, graphs + MTP k3, the fix-2 leg posture verbatim) and runs
  ~20 greedy steps.
- **Compare** (in-image, after engine close): four stages over the
  captured bytes —
  - S1 store bytes: the written pool slots (POST minus PRE over the
    touched blocks) vs `quant.encode_*` of the captured K/V — byte
    equality per slot.
  - S2 dequant: `mx_dequant_cache` driven by the compare over the
    captured pool/block table vs `quant.decode_kv` of the reference
    bytes — f32 max abs diff; PLUS the engine's own eager
    continuation-prefill output vs the reference attention over the
    reference-decoded pool (the impl-level dequant path).
  - S3 decode lanes: `mx_decode` (v2) and `mx_decode_rows_dot` (v5)
    driven by the compare over the captured pool at the real
    geometry (the captured block table, limits derived by the impl's
    own inversion law, q at the real head count — captured real q if
    an eager decode call was seen, else synthetic q, declared) vs
    the float64 reference softmax — max abs diff per lane, v5's
    delta vs v2 MEASURED, never assumed.
  - S4 metadata cross-checks from the captured bytes: the block
    table covers exactly the stored slots, the slot extents match
    the captured seq_lens, and the inversion law recomputed from
    the engine's own slot_mapping/block_table agrees with the
    engine's own limits — the TQ metadata integration named from
    its own bytes, no live engine needed.

## The criteria (pre-declared, a red = law 13 from the new bytes)

| Stage red | The named class |
| --- | --- |
| S1 mismatch | S-SCALE: the store/E8M0 path at real distributions |
| S2/S3-v2 diff | S-READ: the unpack/dequant walk at real geometry |
| S3-v5 > its 2e-3 gate or vs v2 | S-V5: the verify lane's fp16 packed lanes (mxfp8 attribution) |
| S2B or S4 diff with S1-S3 green | S-META: the TQ metadata/reorder/limits integration |
| All green | S-INHERENT: format-amplified quantization error — the lane closes per its retirement condition |

No fix ships in this leg regardless of outcome — the probe NAMES the
class; the fix is its own gated rung with its own root-cause record.
The bytes bank either way (law 13; frozen banks never edited).

## Governing directives

- D-35: this plan precedes any rig leg; faces-only (probe + compare
  + report); in-boot repeats not second legs.
- D-36: host-side authoring first — the probe, driver, and twin are
  authored and validated on the host; no rig time before the twin is
  green twice.
- D-37: all local test runs in parallel; the twin = self-contained
  arm groups, EQUIVALENT vs serial; NEVER the host-side twin on the
  rig.
- The whole-runner twin before any rig leg (the standing
  pre-rig-runner-validation directive); ship + launch in separate
  ssh calls with md5 between; nohup `< /dev/null`; the hot-chain law
  does not apply (a MEASUREMENT leg never reuses a live engine; the
  preflight removes any parked head + the quiesce wait before the
  boot).
- mxk8v4 excluded (D-25). The lane stays a working candidate,
  UNGATED (law 11 untouched by this leg).
