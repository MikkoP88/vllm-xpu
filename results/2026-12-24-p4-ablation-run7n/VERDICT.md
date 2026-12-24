# P4 warm-conversion ablation: stock-image Run-7n repeat ladder (2026-12-24)

## Verdict

GREEN, and the ablation's question is answered with data. Two fresh-boot
cells ran the predecessor's read-only Run-7n client three back-to-back
passes each on the unmodified stock image: the basis posture verbatim
(MTP, three draft tokens) and the same posture with the speculative pair
removed entirely. Nineteen checks, all green
(`RUNNER_SUMMARY ok=19 fail=0`), device free at close. The aggregate
ladder is FLAT in both cells — the stock engine converts no repeated
passes at all — so the missing warm conversion is not a spec-path
artifact: the predecessor's +14.8% conversion is added mechanism, absent
from this tag. That lever class is what image A must carry.

## Provenance and scope

- Runner: `tools/vllm-xpu/run_p4_ablation.sh`, md5
  `2d051a5023236c8e0f7fd93ec790d686`, sha256
  `3613844a57319435acc213d458c843663f0c61d703dcee77fbd64c5b8972ae39`;
  landed in `63dc59aa58` with its whole-runner twin green twice.
- Client: the predecessor's `bench_run7n.py`, read-only donor bytes
  shipped unchanged, md5 `542a12bdb26ba3097ddecad464d986c9`, the same
  bytes as the basis leg.
- Image: `vllm-xpu:v0.36.0rc1-776a7671`, digest
  `sha256:6c70b4e47b6d8099401e8ee15c2c6581cdc8ba7a9ae3f1f17b68f3855c19993f`
  — the same image the banked basis ran, so every number below compares
  against `results/2026-12-24-p4-basis-run7n/VERDICT.md` on identical
  bytes.
- Cells: k3 is the basis posture verbatim
  (`--speculative-config {"method":"mtp","num_speculative_tokens":3}`);
  k0 is the same posture minus that pair, nothing else changed. Each cell
  is a fresh boot with its own quiesce; `REPEATS=3` passes run
  back-to-back against the one live engine. The complete argument sets are
  in `results/2026-12-24-p4-ablation-run7n/d35-p4-ablation-run7n-1/preflight/posture_k3.txt`
  and
  `results/2026-12-24-p4-ablation-run7n/d35-p4-ablation-run7n-1/preflight/posture_k0.txt`.
- Scope: the Run-7n ladder alone, two cells, one image. No battery,
  non-text, census, guided, or benchmark face, no reference container, and
  no runtime patch on the leg. A failed boot aborts the leg; a red pass
  does not.

## Measured record

| Check | Result |
| --- | --- |
| Preflight | `PREFLIGHT_OK`; two GPUs, model census, free port, image green |
| Quiesce k3 | `QUIESCE_K3_OK`, both devices at the 43 MiB idle floor |
| Boot k3 | `BOOT_K3_OK identity=qwen3.8-27b-fp8`, 223 seconds, served id verified |
| k3 passes | `RUN7N_K3_P1_OK`/`P2_OK`/`P3_OK`, each `done=1 solo=2 agg=2 call_fail=0`, client rc 0 |
| k3 serve log | `SERVE_K3_OK lines=224` |
| k3 acceptance | `ACCEPT_K3_OK lines=4`: stable mean acceptance length 3.53 (first 10-s window 3.39, then 3.56/3.53/3.53), per-position 0.935/0.841/0.756, average draft acceptance 84.4% |
| Quiesce k0 | `QUIESCE_K0_OK`, devices back at the idle floor before the second boot |
| Boot k0 | `BOOT_K0_OK identity=qwen3.8-27b-fp8`, 162 seconds |
| k0 passes | `RUN7N_K0_P1_OK`/`P2_OK`/`P3_OK`, each `done=1 solo=2 agg=2 call_fail=0`, client rc 0 |
| k0 serve log | `SERVE_K0_OK lines=191` |
| k0 acceptance | `ACCEPT_K0_OK lines=0 spec_off` — no SpecDecoding metrics line exists without the draft chain, a proven absence |
| Kernel window | `KERNEL_EVENTS_OK window=0`, no reboot, rings dropped reason=clean |
| Close | `QUIESCE_CLOSE_OK`, `CHAIN_STOPPED_OK device=free` |
| Summary | `RUNNER_SUMMARY ok=19 fail=0` |

## The ladder

Aggregate and single means per pass, derived from the six client logs
under `results/2026-12-24-p4-ablation-run7n/d35-p4-ablation-run7n-1/cell-k3`
and `results/2026-12-24-p4-ablation-run7n/d35-p4-ablation-run7n-1/cell-k0`
(three run7n pass logs per cell):

| Cell | Pass | agg4x256 mean (tok/s) | solo200 mean (tok/s) |
| --- | --- | --- | --- |
| k3 | 1 | 270.64 | 79.75 |
| k3 | 2 | 264.50 | 79.70 |
| k3 | 3 | 272.91 | 79.62 |
| k0 | 1 | 114.09 | 32.19 |
| k0 | 2 | 114.43 | 32.20 |
| k0 | 3 | 114.38 | 32.17 |

The per-run aggregate values behind the k3 means — 260.31/280.98,
264.02/264.99, 264.96/280.86 — bounce up to 7.9% WITHIN a single pass;
the k3 inter-pass mean spread is 3.1%, inside that bounce. Solo is dead
flat in both cells: k3 79.56–79.82 (0.3% spread), k0 32.16–32.20. The k0
aggregates — 116.53/111.66, 109.84/119.02, 117.03/111.74 — bounce the
same way with no trend.

The timeline records preflight at 22:40:12Z, the k3 boot 22:41:15Z to
22:44:58Z, k3's three passes inside 22:44:58Z–22:45:37Z (13 s each), the
k0 boot 22:46:41Z to 22:49:23Z, k0's passes 22:49:24Z–22:50:53Z (29–30 s
each), and chain stop at 22:51:57Z on 2026-12-24. Device memory after
boot: k3 30094/29601 MiB (identical to the basis boot, the same posture),
k0 28225/27665 MiB (no draft chain resident).

## The answer, and what it closes

1. The warm ceiling is FLAT. Repeating identical passes against a live
   stock engine moves nothing: k3 means 270.64 to 264.50 to 272.91 with
   solo flat at 79.7, k0 flat at ~114 aggregate and ~32.2 solo. The
   stock tag carries no pass-to-pass conversion mechanism, spec on or
   spec off.
2. The basis leg's cold-to-warm +2.0% (260.52 to 265.67) sits inside the
   intra-pass bounce this leg measured directly — it was never a
   conversion.
3. The predecessor's +14.8% warm conversion is therefore added mechanism
   from its certified patch work — the warmup-interlock lever class —
   not something the stock engine does and this fork lost. The P4
   deficit attribution is closed: cold is at par, acceptance is at par,
   the no-spec step is at par, and the remaining gap is exactly the
   missing warm-conversion mechanism, seated for image A (XP-05/XP-06).
4. Cross-check against the banked trace steps: k0 solo 32.19 tok/s is
   31.06 ms per output token against the banked no-spec 30.4 ms; k3 solo
   79.7 tok/s at acceptance 3.53 implies ~43.7 ms per accepted step,
   against the banked MTP-k3 42–46 ms band. MTP carries 2.35x on
   aggregate (268.0 vs 114.3) and 2.48x on solo.

## Evidence and redaction

The fetched leg tree contains 55 files plus the leg log; the host
manifest has 56 lines, and every fetched file matched its host md5
before redaction. The raw serve-log digests are retained in
`raw-serve-log-md5.txt`. No rig or pool address was present. Docker
gateway and Docker IP forms were masked byte-exactly across the eight
serve/snap files, 196 gateway forms and 8 IP forms, byte delta +204,
with the native CR bytes preserved (247 in the k3 serve log, 105 in the
k0 serve log). The masked literals and per-file counts are in
`results/REDACTION-2026-12-24-p4-ablation-run7n.md`; the host manifest
remains the pre-redaction provenance record, so the eight masked files
intentionally differ from it.

## Boundary and next step

This is a measurement leg, not a patch leg and not an improvement claim;
no runtime byte changed anywhere. The warm-conversion question the plan
posed at the P4 gate is answered and banked. The next step is P0.0 (the
GA-tag rebase, already recorded in the ledger) and then image A under
D-36 with P4 first, carrying the warmup-interlock lever class this
ablation seated.
