# D-35 runner first rig use: one-face census (2026-12-24)

## Verdict

GREEN. The landed battery runner completed its first hardware-host leg with
`RUNNER_SUMMARY ok=13 fail=0`, selected exactly the census face, booted one
fresh target-posture engine, read the post-boot configuration census, and
closed with `CHAIN_STOPPED_OK device=free`. No runner process remained and the
port was free at the final read-only check.

## Provenance and scope

- Runner: `tools/vllm-xpu/run_battery.sh`, md5
  `ce71de32fcd05f951f86324c5b630059`, sha256
  `1448c8ced54d584f6745db8d3af30c88bfb303f2cede76a7df6dd41a3acac8e8`;
  the runner change landed in `7c196ec36c` and the parallel harness in
  `44a4a144e4` did not alter it.
- Image: `vllm-xpu:v0.36.0rc1-776a7671`, digest
  `sha256:6c70b4e47b6d8099401e8ee15c2c6581cdc8ba7a9ae3f1f17b68f3855c19993f`.
- Posture: `qwen3.8-27b-fp8_tp2_target`, TP2, FP8 KV cache, MTP with three
  draft tokens, `VLLM_USE_RUST_FRONTEND=1`; the complete arguments are in
  `results/2026-12-24-p0-d35-runner-census/d35-runner-census-1/qwen3.8-27b-fp8_tp2_target/posture.txt`.
- Selection: `VLLM_TEST_XPU_FACES=census`, `VLLM_TEST_XPU_CHAIN=stop`, one
  posture, one boot `a`, and no reference container, model, or restore command.
  No battery, non-text, guided, or benchmark face ran.

## Measured record

| Check | Result |
| --- | --- |
| Preflight | `PREFLIGHT_OK`; bench client, non-text assets, two GPUs, model, and free port green |
| Face selection | `FACES census` |
| Boot | `BOOT_qwen3.8-27b-fp8_tp2_target-a_OK`, 223 seconds |
| Posture census | `POSTURE_FLAGS_qwen3.8-27b-fp8_tp2_target-a_OK` |
| Engine configuration | `v0.36.0rc2.dev46+g776a76718`, eager=False, `FULL_AND_PIECEWISE`, breakable=True, KV=FP8, speculative=MTP:3 |
| Structured outputs | backend=auto, disable_any_whitespace=False |
| Kernel window | `KERNEL_EVENTS_OK window=0`, no reboot |
| Close | `QUIESCE_CLOSE_OK`, `CHAIN_STOPPED_OK device=free` |
| Summary | `RUNNER_SUMMARY ok=13 fail=0` |

The timeline records preflight at 16:31:09Z, Docker launch at 16:32:11Z,
boot at 16:35:54Z, stop at 16:36:05Z, and chain stop at 16:37:08Z on
2026-12-24. The leg directory contains the preflight, posture, boot `a`,
quiesce, and close records; the whole kernel rings were dropped because the
window was clean.

## Evidence and redaction

The fetched leg tree contains 31 files and the leg log; the host manifest has
32 lines including the log, and every fetched file matched its host md5 before
redaction. The serve log's raw digest is retained in `raw-serve-log-md5.txt`.
The address census found no rig or pool address. Two Docker gateway forms and
one Docker IP form in the serve log were masked byte-exactly; the byte delta
was +3 and all 247 CR bytes were preserved. The masked literals and proof are
in `results/REDACTION-2026-12-24-p0-d35-runner-census.md`.

## Boundary and next step

This is a runner/selector leg, not a P4 benchmark and not a claim about output
equivalence or throughput. The next measurement is the stock-image P4 basis:
the donor's `bench_run7n.py` verbatim on one fresh target-posture boot, before
any patch. The launch scratch script's post-launch diagnostic had an awk
quoting/column error; the live process and log were verified with a corrected
read-only census, and no runner or image bytes were changed.
