# The flash-path capture leg (2026-12-26, the fix rung's second act)

A RIG LEG (D-35): two lane boots (m8, m4), the armed hook capturing
CONTINUATION-PREFILL calls at real bench faces — the population the
boot budget never sampled, the named seat of the quality defect after
the S2B root-cause bank (`results/2026-12-26-xp09-s2b-rootcause/`,
commit 7c02cc6ebd: the verify path proven correct to its declared
kernel class; the red was two reference defects). The engine ships NO
change — the hook + driver + compare are fork-owned TEST code.

## Question

Does the engine's LARGE-continuation path (`_continuation_prefill`,
mxfp_attn.py:653) at REAL bench shapes — multi-k prompts through
chunked prefill, q_len > 128, cached_len of the same order — agree
with a correctly-modeled f64 reference to the flash kernel's declared
numerics class, or does a new / larger / shape-scaling class emerge
there (the quality defect's engine-side seat)?

## Root-cause basis (read from the dispatch bytes before any authoring)

- The dispatch tree at `_prefill_attention` (:460/:480/:505): q_len <= 8
  the split verify path (S2B's population, exonerated); 8 < q_len <= 128
  the per-row synthetic decode; q_len > 128 the flash path — the flash
  population is reachable ONLY at real prefill sizes, never at the boot
  warmup (a single first-chunk call: q_len == seq_len, no cached
  prefix) — why no probe cap ever held it.
- THE POPULATION LAW FOR THIS PATH (the verify path's opposite,
  :676-:692): the cached prefix rides the POOL's MX payloads dequanted
  into FLOAT16 workspace buffers (`mx_dequant_cache` writing fp16), then
  `.to(qdtype)` (bf16) — an fp16 intermediate on top of the MX
  quantization (a modeled double-roundtrip); the FRESH chunk rides the
  call's own RAW bf16 K/V (`k_full[cached_len:] = key_chunk`) — on this
  path the fresh chunk is NEVER pool-roundtripped. A reference that
  pool-roundtrips the fresh chunk here (the S2B pop=rt law applied to
  the wrong path) would be the same defect class as the one this rung
  just retired.
- The residual class after a correctly-modeled reference = the flash
  varlen kernel's own bf16 numerics (`_flash_attn_varlen` over qdtype
  tensors, :701-710; the SDPA fallback :711-725 never gates — the image
  carries flash). The v5 fp16-P class (2.86e-3/3.13e-3 rel, the S3-v5
  band) does NOT ride this path; the acceptance band is pre-declared
  for the flash class, not carried over blindly.
- Law 14 (upstream first): the path's structure is the parent's own
  form carried at the fork point ("the parent's structure, MX dequant,
  no inverse rotation", :503-504; the workspace law :674-676) — no fork
  deviation names itself here; this leg MEASURES the path, it changes
  nothing.

## Measurement (the leg shape)

1. HOST-SIDE AUTHORING (D-36, no rig time). AMENDED AT AUTHORING TIME
   from the driver's own bytes (law 13 — the arm gate retired): the
   probe ladder rides the committed battery runner
   (VLLM_TEST_XPU_FACES=battery,census,bench — the runner drives every
   face internally, xp09_probe_ladder.sh:107-112), so a mid-run
   arm-touch would force a runner edit; and the probe-era lesson is
   precisely that a BARE prefill budget fills on the battery face's
   verify calls (row-0 continuation shape, q_len = k+1 <= 8) before
   the bench's multi-k chunks ever run. The single shape gate is the
   complete reservation: the hook gains ONE default-inert env gate —
   `XP09_PROBE_MIN_Q` (an int, default 0; a call must exceed it to
   spend budget). This leg sets 128: the verify rows (q <= 8), the
   per-row synth band (q <= 128), and every first-chunk call
   (the _row0_cont gate) are structurally excluded — the budget holds
   for the flash-path continuations alone, whichever face fires them.
   Budget: `XP09_PROBE_MAX_PREFILL=16` (spanning the battery's ~1-2k
   chunk continuations AND the bench face's prefill8k/32k chunks — the
   runner's own face set is the size spread, no new prompts authored),
   `XP09_PROBE_MAX_STORE=0` (the prefill capture payload already
   snapshots row-0's pool blocks; the store kind is redundant here).
2. THE LEG: one boot per lane (m8 then m4 — the KV format is a boot
   posture; two boots), the armed hook installed the same way
   (PYTHONPATH sitecustomize, caps dir on the HF-cache mount). In-boot
   face repeats allowed (D-35), no second legs. The compare pass is the
   retryable in-image form (docker run over the persisted caps, NO
   second boot — the S2B pass's class), both lanes in parallel (D-37).
3. THE COMPARE (the flash stage, a new stage in the same harness
   family): per captured row-0 continuation, the f64 reference over
   [pool-MX dequant modeled through fp16 (the double-roundtrip
   canceled) + the RAW fresh chunk], per-row causal limits
   cached_len + r + 1 (the limits census's proven form; slot inversion
   cross-checked as in S2B), rel_max the PRIMARY metric; a SECONDARY
   census quantifies the fp16 intermediate's own contribution (the
   same reference dequanted direct-to-f64 vs via-fp16) — informational
   for the improvement direction, never a gate.

## Pre-declared criteria

- CONFIRMED (the attention path exonerated at production geometry):
  every armed flash capture on BOTH lanes lands rel_max <= 1e-2 vs
  the modeled reference, with no monotone growth of rel against
  q_len / cached_len beyond flat-class noise. Consequence: the quality
  defect's seat moves OUTSIDE attention (both hot paths proven correct
  to class at real shapes); the flash/v5 classes accepted at
  production geometry; the XP-09 probe question closes with the
  class-map complete.
- NEW-CLASS (the defect's engine seat FOUND): any capture with
  rel_max > 1e-2, or a shape-scaling pattern. Then the population
  terms are re-audited FIRST from that capture's own bytes (the
  pop-law above is the audit list) before any engine-side conclusion;
  if the population is proven correct, the class is named from the
  bytes and the fix rung's next leg narrows to it with this leg's
  caps as evidence.
- INSTRUMENT-FAIL (honest): fewer than 4 usable captures on either
  lane (arm / gate / budget failure) reds the INSTRUMENT, never the
  engine; the bank records the honest state and the reservation
  defect is fixed at source before any re-leg.

## Hygiene

The caps stay rig-side on the HF-cache mount (the S2B class, ~2 GB
per lane); the whole-runner twin runs green twice BEFORE any rig time
(the pre-rig-validation directive); ship and launch in separate ssh
calls + md5 between; no sleep-polls (bounded polls); the bank
born-redacted before the first commit; frozen banks never edited —
this leg's verdict lands as its own bank.
