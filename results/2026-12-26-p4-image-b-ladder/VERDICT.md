# P4 image-B ladder: the XP-20 on-leg and the MX-online lane seats (2026-12-26)

## Verdict

GREEN for the measured question, with both MX-online lane seats
answered structurally. Image B (`vllm-xpu:v0.36.0-36b67202`, the
fork's own line `v0.36.1.dev72+g36b672023`) is validated end-to-end:
the build closed unit-green, and the seven-suite upstream XPU CI run
(`run_ci_tests.sh`) closed `all suites passed` at 01:48:47Z — the
29280-line log is banked here as `ib_suites_20261225.log` (fetched
md5-identical both ends, `b10e15d0`). The ladder then held the GPU
for 30m30s (01:49:29Z to 02:19:59Z, LADDER_PID 3404647) through
the committed twin-proven runner, three fresh-boot legs, GPU-serial,
launched through the mechanical gate (suites pid gone + the terminal
green line + the shipped md5s read back).

**XP-20 (`VLLM_XPU_FP8_CONT_PREFILL=1`,
`docs/xpu/patches/20-fp8-cont-prefill.md`) is GREEN: the on-leg's
greedy outputs are byte-identical to the banked image-A off leg's,
and the prefill rate lanes improved.** All 18 greedy-family
responses (eight greedy + the thinking cell, the battery and its
in-boot repeat) equal the xp2324-off leg's banked bytes after
normalizing exactly the two per-request envelope fields (`id`,
`created`) — a cross-image identity bar (image B + knob on against
image A + knob off), re-derived in `xp20-compare.txt`. The bench
cells (mean of two in-boot runs, fresh boots): solo 83.851 against
the off leg's 83.917 (flat), aggregate 221.576 against 213.445
(+3.81%), prefill 8K 2217.87 against 2160.60 (+2.65%), prefill 32K
2563.23 against 2313.44 (+10.80%) — the ladder's criterion was
"prefill lanes no worse than the banked off numbers," and both
lanes are better, the 32K cell the large winner. Boot seconds 223
(a) / 222 (b) sit in the band the warmup legs also paid (222-223 s);
memory after boot is at parity with the off leg to 0.01 MiB
(30094.09/29601.64 against 30094.08/29601.63). Kernel events clean
(`KERNEL_EVENTS_OK window=0 before=47 after=47 reboot=0`, rings
dropped reason=clean). The leg closed `ok=18 fail=0` on faces
battery,census,bench — no guided face, so no compact-grammar cell
in this leg. The prefill deltas are cross-image end-to-end posture
deltas (image B carries the XP-20 patch plus its descale fix
`36b672023f` against image A's `dac160f5`), not a same-image knob
isolation; the solo cell's flatness bounds any steady-state effect.

**Both MX-online lane seats are closed structurally — RED, and the
red is upstream's own check, not a fork defect (law 14, byte-proven
from each leg's own serve log, both TP workers at weight
creation).**

- `ib-mx8-online` (rc=1, `ok=10 fail=1`): the online mxfp8 posture
  refused at `vllm/model_executor/layers/quantization/online/
  mxfp8.py:70 create_weights` — `ValueError: MXFP8 requires
  input_size_per_partition (4304) to be divisible by 32.`
- `ib-mx4-online` (rc=1, `ok=10 fail=1`): the online mxfp4 posture
  refused at `.../online/mxfp4.py:112 create_weights` —
  `ValueError: MXFP4 requires input_size_per_partition (4304) to be
  divisible by 32.`

The arithmetic: the model's hidden 8608 tiles the 32-wide MX block
(269 blocks), but under TP2 the per-shard input size is 8608/2 =
4304 and 4304 % 32 = 16, so upstream's own `create_weights` refuses
the posture before any request. The lane-seat question is answered:
the MX-online postures do not exist for qwen3.8-27b at TP2 without
TP1 (the full 8608 tiles) or upstream padding support — both
outside this lane; a fork-side pad would be an unnamed-gap
deviation under law 14 and no fix is owed. The two legs' batteries
never ran (each container exited at model load ~90 s in); each leg
closed through the runner's own clean path with
`KERNEL_RINGS kept reason=fail` preserving the failure evidence,
the device free after each.

### Rates (mean of two in-boot runs, fresh boots)

| Cell | off (image A, banked) | on (image B, this bank) | delta |
| --- | --- | --- | --- |
| Solo tok/s | 83.917 | 83.851 | -0.08% |
| Aggregate tok/s | 213.445 | 221.576 | +3.81% |
| Prefill 8K tok/s | 2160.60 | 2217.87 | +2.65% |
| Prefill 32K tok/s | 2313.44 | 2563.23 | +10.80% |

### Leg timeline (fresh boots, GPU-serial)

| Leg | Faces | Boot | Close | Summary |
| --- | --- | --- | --- | --- |
| ib-xp20-on | battery,census,bench | 223 s a / 222 s b | 02:05:38Z | ok=18 fail=0 |
| ib-mx8-online | battery,nontext,census,guided,bench | refused at load | 02:12:49Z | ok=10 fail=1 (the boot) |
| ib-mx4-online | battery,nontext,census,guided,bench | refused at load | 02:19:59Z | ok=10 fail=1 (the boot) |

## Provenance and scope

- Runner: `tools/vllm-xpu/run_battery.sh`, the committed
  twin-proven bytes of commit B, md5
  `38bb7f5b9a323195ee7c2c00e147dd49`, shipped `SHIP_OK` with md5
  readback before the launch; the ladder's per-leg faces select
  through its `VLLM_TEST_XPU_FACES`, the XP-20 leg's engine env
  carried the knob line, the MX legs' none.
- Driver: `ib_ladder.sh` (md5 `6add63f02b9744b0f785f2c1789f2b97`),
  banked verbatim beside this verdict; the driver log and the three
  per-leg runner logs are banked at the top of this directory.
- Image: `vllm-xpu:v0.36.0-36b67202`, the fork's GA-base build with
  the XP-20 patch and its descale fix plus the commit-B runner rows;
  the serve logs' own version line reads `v0.36.1.dev72+g36b672023`.
- Legs: each a fresh boot (a measurement leg never reuses a live
  engine), GPU serial across legs, 01:49:29Z to 02:19:59Z; the
  XP-20 leg ran the two-phase structure (a: battery, b: census +
  bench), the MX legs short-circuited at the a-boot refusal.
- Transfer: the three leg trees plus the five ladder logs are
  md5-identical to the rig bytes, 213 of 213 files; the bank's
  `fetch-manifest-md5.txt` is the rig-side census, and the five
  masked files intentionally differ from it by the redaction below
  — their raw digests are retained in `raw-masked-file-md5.txt`.
- The identity bar: greedy byte-identity across images is proven on
  the content with exactly the per-request `id` and `created`
  envelope fields normalized; the off-leg reference is the banked
  `results/2026-12-25-p4-xp2324-ladder` off leg, and
  `xp20-compare.txt` is the re-derived record.
- Redaction: `results/REDACTION-2026-12-26-p4-image-b-ladder.md` —
  four address classes over five files, byte-exact masks, +145 bytes
  total, native CR preserved, no other fetched byte changed.
- The GA tag `v0.36.0` appeared upstream during the ladder run
  (02:13Z); the fork's rebase onto it is the next rung, independent
  of this bank.
