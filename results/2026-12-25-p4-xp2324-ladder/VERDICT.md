# P4 knob ladder: the image-A XP-23/XP-24 legs (2026-12-25)

## Verdict

GREEN, and both image-A knob questions are answered with data. Four
fresh-boot measurement legs ran the target posture
(`qwen3.8-27b-fp8_tp2_target`, MTP k3, FP8 KV) on
`vllm-xpu:v0.36.0-dac160f5` through the committed twin-proven battery
runner: the off leg carries the full battery face set and closed
`ok=26 fail=1` — the one fail is the banked stock compact-grammar cell,
byte-identical to every leg since the P0.3 stock baseline
(`docs/xpu/status.md:698`, the Rust frontend's structural-tag branch;
no fix owed, unchanged on `main`) — and the three knob legs closed
green (runner summaries `ok=13`, `ok=14`, `ok=18`, every one
`fail=0`, each running only the faces its question
needs, D-35). All four legs closed `KERNEL_EVENTS_OK window=0` with
the device free; the whole ladder took 55 minutes of GPU time
(21m06s off, 11m04s xp23-on, 6m44s xp24-on, 16m11s allon).

**XP-23 (`VLLM_XPU_WARMUP_FULLSIZE=1`), the boot-warmup question: the
first-request cliff is real, the knob converts it, and the conversion
costs seconds, not throughput.** The off leg's first bench run after
boot pays the cliff the ablation banked: solo run 1 lands 79.661 tok/s
against its own run 2 at 88.173 (−9.7%), aggregate run 1 at 200.711
against 226.179 (−11.3%) — the same shape as the stock baseline's own
banked runs (79.69/88.234 and 225.31/230.656). With the warmup on,
the first-run deficits shrink to −3.0% solo (85.561 against 88.177)
and −2.8% aggregate (222.102 against 228.398), and the allon cell
composes the same conversion (solo 85.576/88.201, aggregate
236.424/234.011 — its run 1 sits at run-2 level). Steady-state is
untouched: every leg's run 2 matches the off leg and the stock
baseline within the battery's run-to-run spread (solo 88.173-88.234,
prefill 8K 2162.2-2165.9, prefill 32K 2303.9-2317.3). The conversion
cost: boot seconds 217-218 off against 222 (xp23-on b) and 223
(allon b) on — at most +5-6 s, landing exactly at the stock
baseline's own boot band (222-223 s) — plus 163 MiB per card resident
after boot (allon a-boot 30257.33/29764.56 MiB against the off leg's
30094.08/29601.63), the full-budget step's warmed buffers.

**XP-24 (`VLLM_XPU_MTP_SHARED_EMBED=1`), the draft-weights question:
the drafter's own byte-copies are skipped at the read, a pure
boot-read win measured at zero cost.** The off leg's every boot reads
a second 6.04 GiB draft checkpoint — the own bf16 `embed_tokens` and
`lm_head` byte-copies the P4 read traced to the tag's loader — while
every XP-24-on boot reads 0.44 GiB (−5.60 GiB, the MTP layer and fc
alone), exactly the `Qwen4ExpMTP` form the patch ports. Boot seconds
are at parity (217 on against 218 off), device memory after boot is
at parity to 0.01 MiB (30094.074/29601.633 against
30094.082/29601.625 — the skipped copies were boot-transient, as the
P4 read predicted), and the battery outputs are byte-identical: all
17 battery response files (eight greedy, eight sampled, the long-form
cell) equal the off leg's after normalizing exactly the two
per-request envelope fields (`id`, `created`); the in-boot repeat
holds `greedy_same=9/9` on every leg.

**The composed posture (both knobs) carries both effects with no
interaction red**: the allon leg shows the XP-23 cliff conversion and
the XP-24 0.44 GiB draft read together, kernel-clean, outputs
byte-identical to the off leg.

### Rates (mean of two in-boot runs, fresh boots)

| Cell | off | xp23-on | allon | stock baseline |
| --- | --- | --- | --- | --- |
| Solo tok/s | 83.917 | 86.869 | 86.889 | 83.962 |
| Aggregate tok/s | 213.445 | 225.250 | 235.218 | 227.983 |
| Prefill 8K tok/s | 2160.60 | 2161.42 | 2163.72 | 2162.40 |
| Prefill 32K tok/s | 2313.44 | 2312.73 | 2308.12 | 2314.51 |

No throughput claim beyond the cliff conversion: the aggregate
column's single-run values span 200.7-236.4 across fresh boots of
near-identical postures, so the knob legs' higher means are their
converted first runs; their steady-state runs sit at the off leg's.
The means are at stock parity.

### Boot seconds and boot cost

| Leg | Boot | Seconds | Draft read | Memory after boot (MiB, card 0/1) |
| --- | --- | --- | --- | --- |
| off | a / c / b | 218 / 218 / 217 | 6.04 GiB | 30094.08 / 29601.63 |
| xp23-on | b | 222 | 6.04 GiB | — (bench face only) |
| xp24-on | a | 217 | 0.44 GiB | 30094.07 / 29601.63 |
| allon | a / b | 217 / 223 | 0.44 GiB | 30257.33 / 29764.56 |

## Provenance and scope

- Runner: `tools/vllm-xpu/run_battery.sh` at `HEAD`, md5
  `ce71de32fcd05f951f86324c5b630059` — the committed twin-proven
  bytes, verified identical on the rig clone before launch; the
  ladder's per-leg faces select through its `VLLM_TEST_XPU_FACES`
  and its `VLLM_TEST_XPU_ENGINE_ENV` carries the knob lines.
- Driver: `xp2324_ladder.sh` is banked verbatim beside this verdict
  (md5 `370ccc14d065f5639d082eee858aca9e`, the exact bytes shipped to
  the rig and launched there); the driver log and the four per-leg
  runner logs are banked at the top of this directory.
- Image: `vllm-xpu:v0.36.0-dac160f5`, the fork's first patch image on
  the GA base — the serve logs' own version line reads
  `v0.36.1.dev69+gdac160f5a`. Both knobs are default-off patches on
  this image (XP-23, XP-24; the docs
  `docs/xpu/patches/23-warmup-fullsize.md` and
  `24-mtp-shared-embed.md`); the off leg is their shared off-state
  baseline on the same image, so every delta below is same-image.
- Legs: `xp2324-off` (battery,nontext,census,guided,bench),
  `xp23-on` (bench), `xp24-on` (battery,census),
  `xp2324-allon` (battery,census,bench) — each a fresh boot (a
  measurement leg never reuses a live engine), the GPU serial across
  legs, 20:35:02Z to 21:30:07Z.
- Transfer: the fetched leg trees are md5-identical to the rig bytes,
  530 of 530 files, censused both sides (the bank's
  `fetch-manifest-md5.txt` is the rig-side census; the seven serve
  logs intentionally differ from it by the redaction below).
- Redaction: `results/REDACTION-2026-12-25-p4-xp2324-ladder.md` —
  three address classes, byte-exact masks, +133 bytes total, native
  CR preserved; no other fetched byte was changed.
- The identity bar: greedy byte-identity across legs is proven on the
  content, with exactly the per-request `id` and `created` envelope
  fields normalized; the stock baseline comparison is the banked
  `results/2026-12-20-p0-stock-baseline` target-posture rates.
