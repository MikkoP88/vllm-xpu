# XP-09 KV round-trip probe — VERDICT

**THE CLASS: S-V5 — the verify lane's fp16 packed lanes — DUAL-LANE (mxfp8 + mxfp4).**

The pre-declared criteria table (`.scratch` launch plan, quoted from
`results/2026-12-26-xp09-probe/probe-src/xp09_probe_plan.md`) fired
its S-V5 row on BOTH
lanes: `S3-v5 > its 2e-3 gate or vs v2 → S-V5: the verify lane's fp16
packed lanes`. The S-META row requires "S1-S3 green" and S3-v5's red
blocks it by the table's own condition; both reds ride below.

## The stages (both lanes, the complete reports)

| Stage | mxfp8 (m8probe) | mxfp4 (m4probe) |
| --- | --- | --- |
| S1 pool bytes vs quant reference encode | OK slots=11972 mismatched=0 | OK slots=18900 mismatched=0 |
| S2 dequant kernel vs reference decode | OK elems=147456 maxdiff=0.0 | OK elems=221184 maxdiff=0.0 |
| S2B engine continuation out vs f64 reference attn | FAIL rows=64 maxdiff=0.6939 (atol 0.05) | FAIL rows=96 maxdiff=2.2978 (atol 0.05) |
| S3-v2 mx_decode vs f64 softmax | OK captures=16 maxdiff=6.774e-06 | OK captures=24 maxdiff=5.019e-06 |
| S3-v5 mx_decode_rows_dot vs per-row mx_decode | FAIL 2.343e-03 (gate 2e-3) | FAIL 2.540e-03 (gate 2e-3) |
| S4 metadata cross-checks | OK (16 captures) | OK (24 captures) |
| VERDICT | S-V5 | S-V5 |

**Refuted classes.** S-SCALE: the store path is byte-exact at real
value distributions (30,872 slots total, zero mismatches). S-READ's
dequant-and-walk: `mx_dequant_cache` is exact vs the reference decode
(maxdiff 0.0) AND the decode kernel's masked walk over the paged pool
reproduces the float64 reference softmax to 5-7e-06 at real geometry —
the reference math itself is thereby validated by the kernel. S-META's
metadata census: every capture's block table is covered and distinct,
a true row-0 continuation, and the slot law holds byte-exactly.

**The S2B carried red (the open question for the fix rung).** The
engine's own continuation output diverges from the same validated
reference by 0.694 (mxfp8) / 2.298 (mxfp4) — 14x / 46x the declared
flash-class budget. The reference survived the full ref-harness audit:
arithmetic line-verified, and semantics confirmed against the impl's
own bytes (`_continuation_prefill` dequants the PRE-pool prefix —
fp16-exact for MX payloads, proven by S2a's zero-mismatch — then flash
`causal=True`, bottom-right at the cached offset, the reference's own
lim law). The flash-alignment suspicion is exonerated by banked bytes:
stock passes the identical varlen call shape for every multi-chunk
prompt on XPU and the incumbent's stock battery reproduced the banked
battery green — a mis-aligned port would break stock itself.

**Capture-geometry provenance (read from the row counts).** ALL
captured continuations are q_len=4 (rows 64/16 and 96/24) — the MTP
verify shape (k=3 + 1) at the boot profile/warmup steps: the hook's
capture budget filled before the bench faces ran. They rode the SPLIT
path (`_split_verify_decode` → `mx_decode_rows_dot`), not the flash
continuation path. The composite reading: per-row `mx_decode` equals
the f64 reference (5-7e-06); `mx_decode_rows_dot` sits 2.3-2.5e-03 from
per-row (over its declared 2e-3 gate); the engine's LIVE verify output
sits 0.69/2.30 from the same reference — the divergence localizes to
the verify-path integration (the slot-inversion limits machinery and
the live call params), exactly the machinery the S-V5 class names. The
mxfp4/mxfp8 magnitude ratio (3.3x) is format-dependent, matching the
on-legs quality-defect pattern (both lanes degenerate, the coarser
format worse).

## The ladder's honest record

Both legs GREEN in the runner's accounting on the incumbent image
v0.36.0-106a6bd8 (the probe image sha256:1294c2bf, one layer over it,
the hook on PYTHONPATH — test code, no runtime change); the in-leg
compares both NO-REPORT (the operational-fail record below); the
ladder exited 2 by design.

- m8probe: rc=0, end 12:32:11Z, `RUNNER_SUMMARY ok=18 fail=0`,
  `CHAIN_STOPPED_OK device=free`; rates solo 68.496 / agg 263.949 /
  prefill8k 2161.14 / prefill32k 2524.72 tok/s (runs=2 each).
- m4probe: rc=0, end 12:49:49Z, `RUNNER_SUMMARY ok=18 fail=0`,
  `CHAIN_STOPPED_OK device=free`; rates solo 69.1145 / agg 193.892 /
  prefill8k 1953.71 / prefill32k 2480.09 tok/s. The agg gap (-26% vs
  mxfp8) matches the banked on-legs unpack-tax finding.
- Both batteries reproduce the known in-boot drift form
  (`OUTPUT_BATTERY n_ok=17` — the calibration-era prompt03_thinking
  class; the runner's own accounting green either way).
- The engine configs prove the intended machinery live:
  `kv_cache_dtype=mxfp8|mxfp4`, `speculative=mtp:3`,
  `cudagraph_mode=FULL_AND_PIECEWISE`, `enforce_eager=False`.
- The runner: md5 242fa20f (sha256 a510a2ac), the twin-proven face,
  UNCHANGED — the probe rode its ENGINE_ENV seam.

## The three law-13 compare-crash records (root-caused from bytes)

1. **The entrypoint two-layer defect.** The driver's compare
   `docker run` lacked `--entrypoint python3`, so the script never
   ran: the image's ENTRYPOINT is `vllm` and a bare argv is consumed
   by the vllm CLI (the original traceback — `RuntimeError: Failed to
   infer device type` — was the CLI's own config build, not the
   script). Layer two: no device flags — with devices the CLI died at
   argparse instead. The runner's own auxiliary forms (the in-repo
   evidence, `run_battery.sh` — the `--entrypoint` overrides) were
   missed at authoring; the twin's stub docker had abstracted the
   entrypoint away (the proven twin limit: stubs validate the
   driver's logic, the real image's entrypoint semantics are a
   separate population).
2. **The retry-1 log overwrite (an authoring defect of the retry
   chain).** Retry #2 reused `probe_compare_retry.log` at its 12:57Z
   launch, overwriting retry #1's bytes — the `unrecognized arguments`
   line that exposed layer one survives only as the read-at-the-time
   record; the chain is retry2/retry3-suffixed from there on.
3. **The S3 kvh-slice defect.** The v2 reference line dropped the
   `[:, kvh]` slice on the 3D `ref_k`; torch's 3D@1D broadcast
   produced `[seq_len, hk]` scores (the crash shapes: mm 9x2 vs
   9x256) — the exact form the S2B stage had right. Fixed at the
   derivation source (compare md5 398a6867), the image rebuilt
   (sha256:df8ad7ba), retry #3 delivering the complete reports.

The compare is retryable by design on the persisted caps — no second
boot was paid at any point (the in-boot repeats law).

## The bank

- `m8probe/`, `m4probe/` — the complete leg trees (the runner's
  posture outputs, the compare chain per leg: the original crashed
  `probe_compare.log`, the retry2 partial-verdict log with the S3
  traceback, the retry3 complete log, the `probe_report.md` verdicts,
  the quiesce/preflight/close records, the timeline, the runner sha).
- `hook-logs/` — the caps dirs' hook.log per leg (the wave-identity
  proof for the capture provenance).
- `probe-src/` — the AS-RUN instrument bytes from the rig (Dockerfile,
  sitecustomize.py, the hook, the fixed compare, the ladder) plus the
  launch plan and the twin. The rig's ladder copy predates the
   entrypoint fix; the host `.scratch` source carries it for any
  future rung.
- The caps (~2 GB) stay rig-side on the HF-cache mount
  (`xp09probe-m8probe`, `xp09probe-m4probe`) for the fix rung's
  reuse; this bank holds reports and logs only.

## NEXT (the fix rung — no fix shipped in this leg, per the plan)

The S-V5 fix rung: the verify lane's `mx_decode_rows_dot` fp16 packed
lanes vs per-row decode, at the real-serving geometry. First census:
per-capture path and limits distribution — the slot-inverted limits vs
the seq_lens-derived window on the verify shape — plus the
real-bench-continuation captures the boot budget never reached. The
S2B verify-path integration question rides the same rung.

## Hygiene

Born-redacted before the first commit: 330 files scanned; 4 serve
logs carried host-form addresses (the census table and byte deltas in
`results/REDACTION-2026-12-26-xp09-probe.md`); the binary-mode pass
is byte-exact (line endings untouched, the CR census preserved); the
loopback/bind constants are not host addresses and stay as-is.
`SHA256SUMS` covers every file except itself (the no-self-line
convention).
