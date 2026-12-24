# P4 benchmark basis: stock-image Run-7n (2026-12-24)

## Verdict

GREEN. The dedicated P4 basis runner booted one fresh engine of the stock
image's target posture and ran the predecessor's read-only Run-7n benchmark
client verbatim: both aggregate runs, both single runs, zero failed calls,
acceptance proven from the engine's own metrics, and a clean device-free
close with `RUNNER_SUMMARY ok=10 fail=0`. The stock-image basis is
265.67 tok/s aggregate and 79.63 tok/s single at the warm runs — below the
P4 gate on both axes, so the deficit the P4 lane must close is now measured,
not guessed.

## Provenance and scope

- Runner: `tools/vllm-xpu/run_p4_basis.sh`, md5
  `d7b77fa8da4c4f985d10bdc3133e4b4f`, sha256
  `1b34f732b3da34733c6c833afe47628a189d77b5d3e73681f7b688a7120e509e`;
  landed in `35088a5e47` with its whole-runner twin green twice.
- Client: the predecessor's `bench_run7n.py`, read-only donor bytes shipped
  unchanged, md5 `542a12bdb26ba3097ddecad464d986c9` (the leg records only
  the md5). Two facts of its own bytes shape the leg: it names the model
  `qwen3.8-27b-fp8` in every request body, so the serve line carries
  `--served-model-name qwen3.8-27b-fp8`; its URL hardcodes port 8000, so
  the runner refuses any other port.
- Image: `vllm-xpu:v0.36.0rc1-776a7671`, digest
  `sha256:6c70b4e47b6d8099401e8ee15c2c6581cdc8ba7a9ae3f1f17b68f3855c19993f`.
- Posture: TP2, FP8 KV cache, MTP with three draft tokens,
  `VLLM_USE_RUST_FRONTEND=1`; the complete arguments are in
  `results/2026-12-24-p4-basis-run7n/d35-p4-basis-run7n-1/preflight/posture.txt`.
- Scope: one posture, one fresh boot, the Run-7n battery alone. No battery,
  non-text, census, guided, or benchmark face, no reference container, and
  no runtime patch on the leg.

## Measured record

| Check | Result |
| --- | --- |
| Preflight | `PREFLIGHT_OK`; two GPUs, model census (66 safetensors), free port, image green |
| Quiesce | `QUIESCE_OK`, both devices at the 43 MiB idle floor before boot |
| Boot | `BOOT_OK identity=qwen3.8-27b-fp8`, 223 seconds, served id verified by `/v1/models` |
| Battery | `RUN7N_OK done=1 solo=2 agg=2 call_fail=0`, client rc 0, 13-second window |
| Serve log | `SERVE_LOG_OK lines=198` |
| Acceptance | `ACCEPTANCE_OK lines=1`: mean acceptance length 3.48, per-position 0.923/0.828/0.725, average draft acceptance 82.5% |
| Kernel window | `KERNEL_EVENTS_OK window=0`, no reboot, rings dropped reason=clean |
| Close | `QUIESCE_CLOSE_OK`, `CHAIN_STOPPED_OK device=free` |
| Summary | `RUNNER_SUMMARY ok=10 fail=0` |

The battery lines, from
`results/2026-12-24-p4-basis-run7n/d35-p4-basis-run7n-1/boot/run7n.log`:

| Lane | Run 1 | Run 2 |
| --- | --- | --- |
| agg4x256 (4 streams, ok 4/4) | 260.52 tok/s, wall 3.93 s | 265.67 tok/s, wall 3.85 s |
| solo200 | 79.61 tok/s | 79.63 tok/s |

The timeline records preflight at 18:35:33Z, Docker launch at 18:36:35Z,
boot complete at 18:40:18Z, the battery from 18:40:19Z to 18:40:32Z, and
chain stop at 18:41:44Z on 2026-12-24. Device memory after boot was
30094/32656 and 29601/32656 MiB.

## The basis against the P4 gate

| Lane | Stock basis (this leg, warm run) | P4 gate | Deficit |
| --- | --- | --- | --- |
| Aggregate 4x256 | 265.67 tok/s | at or above 280.23 tok/s | −5.2% |
| Single solo200 | 79.63 tok/s | at or above 84.56 tok/s | −5.8% |

The gate's origin is the same-host comparison's F3 row
(`docs/xpu/registry/reference-numbers.md`: single 84.56, aggregate 280.23,
the predecessor's float16 MTP-k3 posture). Against the predecessor's own
certified Run-7n progression, as the same registry records it, the stock
image matches its champion single bar (79.61/79.63 against 79.74) and beats
its aggregate first-run bar (260.52/265.67 against 254.33), while its
certified image reached 85.01-85.16 single and 297.65/297.94 aggregate.
The missing percent is the P4 lane's measured starting deficit: the plan
attributes it after XP-21 lands and a patch lands per proven gap.

## Evidence and redaction

The fetched leg tree contains 25 files and the leg log; the host manifest
has 26 lines, and every fetched file matched its host md5 before
redaction. The serve log's raw digest is retained in
`raw-serve-log-md5.txt`. No rig or pool address was present. Twelve Docker
gateway forms and one Docker IP form in the serve log were masked
byte-exactly; the byte delta was +13 and all 244 CR bytes were preserved.
The masked literals and proof are in
`results/REDACTION-2026-12-24-p4-basis-run7n.md`.

## Boundary and next step

This is a measurement-basis leg, not a patch leg and not an improvement
claim; no runtime byte changed anywhere. The next step is image A under
D-36 with P4 first: the patches' off/on legs measure against this basis,
normalized before any patch.
