# P10 certificate leg 1 — the Qwen4 FP8-checkpoint + FP8-KV boot (cert_36)

Date: 2027-01-02
Phase: P10 (the certificate validation campaign, owner-directed 2027-01-02)
Candidate image: `vllm-xpu:v0.36.0-106a6bd8`
Checkout: the rig's fresh clone at the certificate-gate series tip
`37af80741c` (clean; runner bytes sha256
`bb5cecb6b081562a203f722044e3999eb2a35945e8e8a40b4bacc73310655c32`,
the committed bytes; both leg records pin the same sha).

## Verdict

`RUNNER_SUMMARY ok=14 fail=0` — zero failed checks,
`CHAIN_STOPPED_OK device=free`. The D-35 leg plan's success criteria
(zero failed checks + a clean chain stop) are met on the second launch;
the first launch is kept as the honest environment-red record below.

- `BOOT_..._OK` — one fresh boot, 389 s (`boot_seconds.txt`).
- Identity: `/models/qwen4-35b-a3b-fp8`, `max_model_len=750720`,
  `owned_by=vllm-frontend-rs` (the declared `VLLM_USE_RUST_FRONTEND=1`).
- `OUTPUT_BATTERY_..._OK n_ok=17` — the fixed battery, 17 responses,
  content-hashed (`battery/SHA256CONTENT`).
- `BATTERY_REPEAT_... greedy_same=9/9 differs=-` — the in-boot repeat;
  every greedy/thinking response byte-identical to the first pass.
- Post-request census (`config_census.txt`): `kv_cache_dtype=fp8`,
  `speculative=mtp:3`, `enforce_eager=False`,
  `cudagraph_mode=FULL_AND_PIECEWISE`, `use_breakable_cudagraph=True`,
  `structured_outputs_backend=auto`, `disable_any_whitespace=False`,
  version `v0.36.1.dev84+g106a6bd85` — exactly the declared seat.
- `KERNEL_EVENTS_OK window=0 ... reboot=0`; `KERNEL_RINGS dropped
  reason=clean`; `QUIESCE_CLOSE_OK`; no GPU-fault class.

## The seat

Certificate row `cert_36_qwen4-35b-a3b-fp8_posture_posture_fp8_checkpoint_fp8_kv`
(the spec's declared faces `battery census`): the FP8 checkpoint
`/models/qwen4-35b-a3b-fp8` served at TP2 with `--kv-cache-dtype fp8`,
MTP k3 (`index_share_for_mtp_iteration`), `--gpu-memory-utilization 0.96`,
`--max-num-seqs 32`, LMCache off — the fp8-checkpoint + fp8-KV combined
posture of the 83-row enumeration. Launched through the certificate
interface (the generated posture spec, sourced via the runner's
spec-file seat, md5-verified both ends against the regenerated
manifest).

## Launch provenance

- Launch 1 (`p10leg1`, pid 2980434, ~10:54Z): closed RED at the docker
  bind — `Bind for 0.0.0.0:8000 failed: port is already allocated`
  (`results/2027-01-02-cert36-qwen4-fp8kv-boot/p10leg1/cert_36_qwen4-35b-a3b-fp8_posture_posture_fp8_checkpoint_fp8_kv/a/docker_run.err`).
  Root cause proven from the rig's own bytes: the standing third-party
  container `nemo-test` (restarted ~2026-12-31) publishes
  `0.0.0.0:8000->8000/tcp` while its backend is HTTP-silent, so the
  runner's curl-based `NO_REFERENCE_OK port=free` preflight passed over
  a held bind — the curl-blind-bind class (an existence-only gate
  cannot see a silent bind-hold). The Dec-25..29 legs ran under
  nemo-test's older incarnation, which did not publish 8000. The
  failed leg closed cleanly and its record is banked unaltered.
- Launch 2 (`p10leg2`, pid 2986533, detached ~11:06Z, host port 8001
  via the runner's documented `VLLM_TEST_XPU_PORT` lever — `--publish
  8001:8000`, engine unchanged on container port 8000): the green leg
  banked here. `nemo-test` untouched (a third-party container, never
  stopped by this campaign). The amended D-35 leg plan (machine-local,
  untracked) records both.

## Transfer

139 files fetched from the rig and md5-verified both ends
(`fetch-manifest-md5.txt`, sorted, `md5sum -c` 139/139 OK), plus the
two runner logs. The redaction census over the fetched bytes found
zero rig-form and zero pool-form literals; the only RFC1918 forms were
Docker's internal bridge classes in the green leg's serve log (28
gateway forms, 1 container-bridge form), masked byte-exactly with the
inherited complete banked mask set — count-asserted, born-redacted
before the first commit, the raw pre-redaction digest retained in
`raw-serve-log-md5.txt`; the note is
`results/REDACTION-2027-01-02-cert36-qwen4-fp8kv-boot.md`.

## Findings banked, never gated

- The curl-blind-bind preflight defect: the runner's port gate reads an
  HTTP answer, not the listener table, so a silent bind-hold passes as
  `port=free`. The stronger form (an `ss`-style listener read before the
  docker run) is a future runner derive+twin rung; the campaign's
  legs run on host port 8001 where no standing holder exists.
- The launch-ssh channel-hold class (both launches): the detached
  `setsid nohup ... < /dev/null` runner survives the local channel
  stop; verified by the separate read-only poll each time.

## Certificate standing

This bank is the real-data evidence for the cert_36 row's `battery` +
`census` faces. The row itself goes green only when the certificate
producer merges and validates it against the 83-row enumeration;
`CERT_CUT_ALLOWED` still requires every required lane's evidence plus
the fresh census (the cut remains gated, owner-reviewed).
