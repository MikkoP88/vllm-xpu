# P4 posture ladder: five upstream flags on the stock image (2026-12-25)

## Verdict

GREEN, and the posture ladder's questions are answered with data. Five
fresh-boot cells ran the predecessor's read-only Run-7n client three
back-to-back passes each on the unmodified stock image, every cell the
banked basis posture verbatim plus exactly one upstream flag, plus one
cell carrying all four flags together: forty checks, all green
(`RUNNER_SUMMARY ok=40 fail=0`), device free at close. No flag lifts
the aggregate: every per-pass aggregate mean sits within
4.1% of the banked basis pass means
(271.86/275.00/268.99 for the best cell), inside the up-to-7.9%
intra-pass bounce the ablation bank measured directly, so a lift
inside the bounce is no lift. The solo column carries the ladder's
only real signals: probdraft (79.53-79.78) and block64
(79.69-79.89) hold the basis solo band
(79.56-79.82), while capture320
(77.73-77.93, mean 77.81), ssmfp16
(78.52-78.75, mean 78.65) and allon
(75.45-76.81, mean 76.31) sit below it
with internally flat six-measurement spreads -- real single-stream costs of -2.4%, -1.3% and -4.2%.
Acceptance is at par everywhere: every SpecDecoding window across the
five cells lands in 3.39-3.63 against the banked
basis 3.53, and no flag disturbs the draft chain.

One structural root cause proven from the serve logs (law 13): the
capture320 family boots faster because its explicit
`FULL_DECODE_ONLY` compilation config SKIPS the default PIECEWISE
capture phase entirely -- 0 PIECEWISE capture lines in the capture320
and allon serve logs against 128 in each of the three default-posture
cells -- cutting boot from 223 to 193/197 seconds at the cost of 320 MiB more resident memory per device. The honest ladder answer for
the plan: none of the four
upstream flags is a throughput lever on this stock image; the P4
improvement direction remains the warm-conversion lever class the
ablation banked (XP-05/XP-06).

## Provenance and scope

- Runner: `tools/vllm-xpu/run_p4_posture.sh`, md5 `f9078c2d8fb6cd8f2e5f5c659c788126`,
  landed on main with its whole-runner twin green twice
  (byte-identical consecutive runs); the landing commit is the one
  `git log -- tools/vllm-xpu/run_p4_posture.sh` names. The launch
  plan, cells and gates are the runner's own header (D-35).
- Client: the predecessor's `bench_run7n.py`, read-only donor bytes
  shipped unchanged, md5 `542a12bdb26ba3097ddecad464d986c9` -- the same bytes as the banked basis
  and ablation legs (the rig's own `run7n_md5.txt` proves it).
- Image: `vllm-xpu:v0.36.0rc1-776a7671` -- the same image the banked
  basis and ablation ran, so every number below compares against
  `results/2026-12-24-p4-ablation-run7n/VERDICT.md` on identical bytes.
- Cells: each is the banked k3 basis posture verbatim plus exactly one
  flag -- capture320 adds the
  `--compilation-config {"cudagraph_mode":"FULL_DECODE_ONLY",...}`
  capture list ending at 320, probdraft adds
  `"draft_sample_method":"probabilistic"` inside the speculative
  config, block64 adds `--block-size 64`, ssmfp16 adds
  `--mamba-ssm-cache-dtype float16`, and allon carries all four. The
  complete argument sets are in
  `results/2026-12-25-p4-posture-run7n/d35-p4-posture-run7n-1/preflight/posture_capture320.txt`
  and the four posture files beside it.
- Scope: the Run-7n ladder alone, five cells, one image, no battery,
  non-text, census, guided or benchmark face, no runtime patch. A red
  cell would have been that cell's answer and the leg would have
  continued; only a preflight refusal stops a leg. None redded.

## Measured record

| Check | Result |
| --- | --- |
| Preflight | `PREFLIGHT_OK`, two Arc Pro B70 at the 43 MiB idle floor, image and served id verified, repeats=3 |
| Quiesce x5 | one `QUIESCE_<CELL>_OK` per cell, device free before every boot |
| Boot x5 | five `BOOT_<CELL>_OK identity=qwen3.8-27b-fp8` lines, served id verified each time |
| Passes x15 | every `RUN7N_<CELL>_P<N>_OK done=1 solo=2 agg=2 call_fail=0`, client rc 0, `BENCH_RUN7N_DONE` in all fifteen logs |
| Serve x5 | `SERVE_CAPTURE320_OK lines=219`, `SERVE_PROBDRAFT_OK lines=232`, `SERVE_BLOCK64_OK lines=224`, `SERVE_SSMFP16_OK lines=225`, `SERVE_ALLON_OK lines=222` |
| Acceptance x5 | five `ACCEPT_<CELL>_OK lines=4` -- four SpecDecoding windows per cell |
| Kernel window | `KERNEL_EVENTS_OK window=0` (before=36 after=36, no reboot), rings dropped reason=clean |
| Close | `QUIESCE_CLOSE_OK`, `CHAIN_STOPPED_OK device=free`; the close-time `docker stop` found the last container already removed by its quiesce -- the same benign no-op form the ablation bank carries |
| Summary | `RUNNER_SUMMARY ok=40 fail=0` -- eight checks per cell, five cells |

The leg started at `2026-12-25T03:43:30Z` (the rig's own
`started_at.txt`) and the cells' serve spans run capture320
03:45:13-03:47:44, probdraft 03:50:08-03:53:10,
block64 03:55:34-03:58:34, ssmfp16
04:01:00-04:04:00, allon 04:06:26-04:09:01 -- the
whole five-boot ladder inside roughly twenty-six minutes, well inside
the ~90-minute D-35 plan.

## The ladder

Aggregate means per pass (mean of the two `agg4x256` runs), per cell,
from the fifteen client logs under
`results/2026-12-25-p4-posture-run7n/d35-p4-posture-run7n-1`:

| Cell | agg P1/P2/P3 (tok/s) | per-run pairs P1 / P2 / P3 | delta vs basis P1/P2/P3 | cell mean |
| --- | --- | --- | --- | --- |
| basis k3 | 270.64/264.50/272.91 | 260.31+280.98 / 264.02+264.99 / 264.96+280.86 | -- | 269.35 |
| capture320 | 266.90/265.91/265.35 | 255.51+278.30 / 253.12+278.71 / 252.28+278.41 | -1.4%/+0.5%/-2.8% | 266.06 |
| probdraft | 259.63/274.25/268.84 | 253.84+265.43 / 267.40+281.11 / 256.61+281.07 | -4.1%/+3.7%/-1.5% | 267.58 |
| block64 | 263.56/273.02/267.26 | 261.18+265.94 / 264.58+281.47 / 268.83+265.69 | -2.6%/+3.2%/-2.1% | 267.95 |
| ssmfp16 | 271.86/275.00/268.99 | 262.39+281.32 / 268.50+281.51 / 256.65+281.32 | +0.4%/+4.0%/-1.4% | 271.95 |
| allon | 260.15/268.56/261.67 | 242.07+278.24 / 258.82+278.31 / 244.95+278.39 | -3.9%/+1.5%/-4.1% | 263.46 |

Single stream, acceptance, boot and memory per cell:

| Cell | solo range (tps) | solo mean | acceptance windows | draft acceptance | boot (s) | device MiB |
| --- | --- | --- | --- | --- | --- | --- |
| basis k3 | 79.56-79.82 | -- | 3.39-3.56 (mean 3.53) | 84.4% | 223 | 30094/29601 |
| capture320 | 77.73-77.93 | 77.81 | 3.49-3.58 (mean 3.53) | 82.9-86.1 (mean 84.4%) | 193 | 30414/29921 |
| probdraft | 79.53-79.78 | 79.66 | 3.41-3.59 (mean 3.51) | 80.3-86.2 (mean 83.6%) | 223 | 30080/29587 |
| block64 | 79.69-79.89 | 79.83 | 3.40-3.63 (mean 3.50) | 80.0-87.8 (mean 83.3%) | 223 | 30094/29601 |
| ssmfp16 | 78.52-78.75 | 78.65 | 3.41-3.59 (mean 3.52) | 80.4-86.2 (mean 83.9%) | 223 | 30130/29638 |
| allon | 75.45-76.81 | 76.31 | 3.39-3.62 (mean 3.50) | 79.7-87.4 (mean 83.5%) | 197 | 30456/29964 |

The solo band comparison is the ladder's discriminating column: the
banked basis solo spread is 0.3% across its six measurements, so a
cell whose six solo values sit flat but OUTSIDE the band is a real
flag effect, not noise. capture320 holds
77.73-77.93 (0.26% internal spread), ssmfp16
78.52-78.75 (0.29%), allon 75.45-76.81 -- every
value in all three cells below the band floor 79.56, while
probdraft and block64 sit inside it. The aggregate column cannot
discriminate: the 7.9% intra-pass bounce dwarfs every per-pass
delta, exactly as the ablation measured.

## What each flag answers

1. **capture320** -- the extended `FULL_DECODE_ONLY` capture list is
   not a throughput lever on this workload (the Run-7n decode batches
   never reach the new sizes), but it is a real boot lever: the
   PIECEWISE compile-and-capture phase the default posture pays is
   skipped whole (0 against 128 PIECEWISE capture lines in the serve
   logs), so boot drops 223 -> 193 s
   while resident memory rises
   320 MiB per device and solo
   pays -2.4%. A
   boot-speed-for-memory trade, banked as data for the image-A
   posture decision.
2. **probdraft** -- the probabilistic draft sampler is inert on this
   workload: aggregate inside the bounce, solo
   79.53-79.78 inside the band, acceptance windows
   3.41-3.59 (mean 3.51) against the basis 3.39-3.56, draft
   acceptance 80.3-86.2 (mean 83.6%) against the banked
   84.4%. The flag changes neither the draft chain's
   acceptance nor the throughput.
3. **block64** -- free on this workload: aggregate inside the bounce,
   solo 79.69-79.89 at the band top, acceptance at par,
   and the post-boot device memory
   30094/29601 MiB is identical
   at MiB resolution to the banked k3 boot -- the bigger blocks
   change nothing the ladder can see.
4. **ssmfp16** -- the float16 SSM cache buys nothing and costs solo:
   aggregate inside the bounce, acceptance at par, memory
   +36 MiB, but solo
   78.52-78.75 flat and below the band,
   -1.3%.
5. **allon** -- the four flags combined land where their solo costs
   land: aggregate inside the bounce (the capture family's boot
   saving shows here too, 197 s, 0 PIECEWISE lines),
   acceptance at par, memory
   +362 MiB, solo
   75.45-76.81 -- -4.2%,
   roughly the capture320 and ssmfp16 solo costs together. No
   interaction claim beyond that.

## Evidence and redaction

The fetched leg tree carries 118 files plus the leg log; the host
manifest has 119 lines, every one an md5 that matched the rig bytes
before redaction (`FETCH_OK files=119`, `VERIFY bad=0 total=119`).
The raw serve-log digests are retained in `raw-serve-log-md5.txt`.
The twenty serve/snap files were masked byte-exactly: 499 Docker
gateway forms and 20 Docker IP forms across the five cells, plus a
NEW address class this leg surfaced -- 14 rig-address forms in the
probdraft cell alone, seven `RustFrontend` access_log lines at
03:53:40 plus their snapshot copies, all `GET /v1/models` identity
probes from the pool's reach through the host LAN address, no
generations, a benign external load the ablation logs never carried.
The three masks are `<docker-gw>`, `<docker-ip>` and `<rig-addr>`;
the byte delta is +519 (the two Docker masks add one byte per hit,
the rig mask is length-neutral), and the native CR bytes are
preserved, 151 in the capture320 serve log,
246 in probdraft, 244 in block64,
244 in ssmfp16, 150 in allon, with
the snapshot files carrying the same counts per family. The masked
literals and per-file counts are in
`results/REDACTION-2026-12-25-p4-posture-run7n.md`; the host manifest
remains the pre-redaction provenance record, so the twenty masked
files intentionally differ from it (the bank-time proof: exactly 99 of
its 119 lines still digest true, the 20 mismatches are precisely the
masked set).

## Boundary and next step

This is a measurement leg, not a patch leg and not an improvement
claim; no runtime byte changed anywhere. The P4 posture ladder is
banked and the four upstream flags are seated as data: none carries
the missing warm conversion, and none is a throughput lever. The next
step is image A under D-36 with P4 first, carrying the
warmup-interlock lever class the ablation banked (XP-05/XP-06); the
capture320 boot/memory trade is the one posture datum the image-A
decision takes from this bank.
