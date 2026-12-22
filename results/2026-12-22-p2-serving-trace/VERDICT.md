# P2.2 serving-level profiler trace: launch 1 wedged the engine — the tag's default XPU profiler activities start a collector whose graph replay never completes

P2.2 is the serving-level profiler trace on the stock dense graph
posture, the second measurement of P2 after the replay ladder
(`results/2026-12-21-p2-graph-replay/VERDICT.md`). The runner
(`tools/vllm-xpu/run_serving_trace.sh`) boots the stock image's
qwen3.8-27b-fp8 target posture (TP2, MTP k3, kv fp8, the graph) under the
tag's own profiler and runs five profiled sessions — dec1, dec8, dec1s,
prefill8192, prefill32768 — each a reference generation without the
profiler and the same generation under it, the traces read by the
summarizer beside the runner. It owes the P3 analysis its host-side
timeline: step timing, scheduling gaps, the cost of each stage of the
serving loop, per posture.

## Verdict

RED. `RUNNER_SUMMARY ok=14 fail=28`, the runner's rc 143 (the owner's
early close, below). The boot, the boot generation and the first
unprofiled reference are green; the first profiled session never
answered. The engine hung from the profiler's first steps and the API
server declared it dead at 11:02:43Z, four minutes after the profiler
started; the four later sessions and their references then failed on the
dead engine (`n_ok=0`, `code=000`, every trace wait `timeout files=0`),
and the kernel window holds three engine resets. The second posture was
never booted. The measurement this phase owes is not delivered by this
launch; launch 2, on the fix below, delivers it and extends this
directory.

## The root cause, from the bytes

1. The posture carries no `torch_profiler_activities`
   (`results/2026-12-22-p2-serving-trace/launch1/qwen3.8-27b-fp8_tp2_target/posture.txt`:
   `{"profiler":"torch","torch_profiler_dir":"/traces","ignore_frontend":true,"torch_profiler_with_stack":false}`),
   so each worker used the tag's platform default, `"xpu": ("CPU", "XPU")`
   (`vllm/profiler/wrapper.py:706`, applied whenever the config is unset,
   `vllm/profiler/wrapper.py:746`).
2. The XPU activity starts PTI's Level-Zero collector in both workers:
   `SyncActivityProfilerHandler profiler_start` at 10:57:43Z on pids 952 and
   953 (lines 465 and 466 of
   `results/2026-12-22-p2-serving-trace/launch1.serve-log-masked.txt`).
   From the first minute the collector could not read a kernel timestamp
   back: 298 `zeEventQueryKernelTimestamp returned: 1` warnings (the collector's own header (ze_collector.h, line 1323):
   282 stamped 10:57, 9 at 10:59, 8 at 11:00, 1 at 11:01; lines 469 to
   780), and twice its host wait on a graph's completion event gave up at
   the hard-coded limit — `Failed to synchronize completion event … for
   graph …, result: 1. Timeout 250000000 ns` (ze_collector.h, line 3401,
   worker 952, stamped 10:59 and 11:01; lines 771 and 788). An
   instrumented graph replay never completed.
3. The engine's step never returned. The first `sample_tokens` RPC after
   the profiler start timed out at 11:02:43Z (`core.py:1813`, lines 852
   and 854); the API server logged `engine core reported fatal failure`,
   the process tree shut down, and the container exited at
   11:02:47.35Z with `exit=1 oom=false` (the capture's `docker inspect`
   line, line 2 of the serve log file). The runner's dec1 reference had
   answered at 10:57:40Z (`in=63 out=600`) and the profiled dec1 never
   did (`REQUESTS_dec1: FAIL n_ok=0`).
4. The kernel's signature of the hang. At the process's teardown the
   driver reset three engines it could not retire cleanly — a compute
   engine (`engine_class=ccs, guc_id=13`) and a blitter (`bcs, guc_id=17`)
   on `0000:da:00.0`, and a blitter (`bcs, guc_id=22`) on `0000:b1:00.0`
   (`results/2026-12-22-p2-serving-trace/launch1/close/kernel_events.txt`;
   kernel stamp 1461938.14) — and `pf_worker_restart_func [xe] hogged
   CPU` followed 63 s later. The ring holds sixteen earlier resets from
   December 13 to 21 — twelve blitter-class, four compute-class (December
   15 and 16, the predecessor project's legs) — none in this leg's window,
   which the runner counts as exactly its three new lines (`before=34
   after=37`); a compute-engine reset is not new to this host, and what
   this bank adds is the chain that leads to one, read end to end
   (`results/2026-12-22-p2-serving-trace/launch1.kernel-dmesg-dating.txt`).
   The resets are the consequence that proves the hang, not its cause:
   the shutdown began at 11:02:43Z with the RPC timeout, and the resets
   fall at 11:02:47.0Z, inside the exit. Dating note: `dmesg -T` prints
   them at 11:01:53Z, 54 s early; the kernel clock is anchored here on
   the container's own stamps — its interface created at kernel
   1461390.79 for `started=10:53:39.65Z` and removed at 1461938.45 for
   `finished=11:02:47.35Z`.
5. What is not proven: the instruction-level spin site inside the
   collector — which append or query pair never retires. That needs the
   PTI source of the image's build. This bank proves the chain from the
   unset knob to the dead engine, every link read from the leg's bytes.

The upstream read (the first-lookup rule): global vLLM main
(`7ac6bdd52a`, 594 commits past the tag) carries no commit on
`vllm/profiler/`, `vllm/config/profiler.py` or
`docs/contributing/profiling.md` — nothing to adopt; the stock image is
not fixed upstream. The documented knob is the stock fix:
`torch_profiler_activities` (`docs/contributing/profiling.md`, the field at
`vllm/config/profiler.py:81`) takes `["CPU"]`, which records the host side
of the serving loop — what this phase measures — without starting the
device collector. Upstream PTI's #1307 (`41bfb8b`, 2026-11-09) makes the
250 ms limit a knob, `PTI_GRAPH_SYNC_TIMEOUT_MS`, for this error line; the
image's PTI predates it (its collector header carries the constant). The
device-side timeline, where a later phase needs one, is a kernel-level
measurement on the tag's own kernels, not the torch profiler's XPU
activity on this image.

## The fix (the launch-2 runner)

The profiler posture passes `torch_profiler_activities ["CPU"]` (the
knob above, overridable by an environment variable the runner documents), the
posture record prints it, and a new gate reads the collector's own
lines after the battery: `PROFILER_COLLECTOR_<posture>` counts the PTI
error and warning lines and the device events of the summarised traces —
any PTI error line fails, device events under a CPU-only posture fail,
no device events under an XPU posture fail — so this wedge class can
never again pass as a trace timeout. The trace wait ends at once when
the posture's container is not running (`engine-exited files=<n>`): a
dead engine costs one read, not five 600-second waits. No runtime patch:
the image is untouched.

## The leg

| Preflight (UTC) | Commit | Runner sha256 | Twin before it | Result | The red |
| --- | --- | --- | --- | --- | --- |
| 2026-12-22T10:50:34Z | `6c508af99f` | `b2eccf103ef4` | twice over the committed bytes (the tools commit's twin pair) | `RUNNER_SUMMARY ok=14 fail=28`, rc 143 | the five profiled sessions, four references after the first, the kernel window |

The reference engine stopped at 10:52:36Z, the posture's container
started at 10:53:39Z and answered its generation at 10:57:32Z, the
dec1 reference ran 10:57:33Z to 10:57:40Z, the profiler started at
10:57:43Z, the engine died at 11:02:43Z. The runner, with no dead-engine
short-circuit, waited each trace to its 600 s: dec1 to 11:07:44Z, dec8
to 11:17:47Z, dec1s to 11:27:51Z, prefill8192 to 11:37:52Z, prefill32768
to 11:47:49Z
(`results/2026-12-22-p2-serving-trace/launch1/timeline.txt`). The image
is `vllm-xpu:v0.36.0rc1-0a987f57`; the runner's bytes on the host are
the commit's (`results/2026-12-22-p2-serving-trace/launch1/runner_sha256.txt`).

## The early close

Under the owner's pace directive of 2026-12-22 (every wedge captured and
closed as soon as its evidence is complete) the leg was closed through
the runner's own clean path: the evidence was complete at 11:02:47Z and
what remained was about 85 minutes of trace waits on a dead engine. A
TERM to the runner at 11:45:28Z is its exit trap; bash holds a trapped
signal until the foreground command returns, and the trace wait runs in
a command-substitution subshell that does not inherit the trap — so the
subshell (its parent proven to be the runner, both argv the runner's)
was TERMed at 11:47:46Z and the trap fired at 11:47:49Z. The close:
`KERNEL_EVENTS: FAIL window=3 before=34 after=37`, `QUIESCE_CLOSE_OK`,
the restore begun at 11:48:52Z — the reference recipe's 240-second settle
after a restart of the blitter-reset class, its serve launched at
11:52:53Z, `RESTORE_HEALTH_OK` at 11:57:16Z, `RESTORE_KERNEL_EVENTS n=0`,
`RESTORE_GEN_OK`, `RESTORE_FINAL rc=0`
(`results/2026-12-22-p2-serving-trace/launch1/close/restore.log`) — then
`REFERENCE_RESTORED_OK`, `REFERENCE_GENERATION_OK n_ok=1`. The restore
boot is the GPU-health proof for the reset class: no kernel event in
its window.

## The bank

`launch1/` is the leg's tree as the host wrote it, 142 files, every
digest verified against the host's manifest at the fetch
(`host-manifest.md5`, 143 lines with the log), except the three reference
files the fork's banks mask
(`results/REDACTION-2026-12-22-p2-serving-trace.md`). `launch1.log` is
the leg's log. Three captures the runner never wrote sit beside the
tree, never inside it: `launch1.serve-log-masked.txt` is the posture's
serve log — the runner writes a posture's serve log only at the posture's
end, which this posture never reached — read at 11:05Z through `docker
logs` from the exited container, its first line the container's state;
masked at capture (7 rig-form and 6 pool-form lines) and in a second
byte-exact pass for the docker bridge addresses of the API server's
access log (6 gateway, 1 container); 896 lines, its 250 native CR
preserved. `launch1.kernel-dmesg-dating.txt` is the kernel ring's reset
lines with their `dmesg -T` rendering and the raw context around them (48
lines; the capture's container list after them is not banked).
`launch1.wedge-capture-1103.txt` is the wedge state at 11:03:36Z — the
container's shutdown lines, the ring's tail, both devices back at
43 MiB, the engine's memory released — with the device's name masked
twice. Both kernel ring files of the tree are the runner's digests (83
bytes each), banked.

## Next

Launch 2 on the fix: the CPU-only posture, both postures, a fresh boot.
Its bank extends this directory.

## Launch 2 — CPU-only profiler activities, both postures

The launch-2 runner was the fixed CPU-only form of the P2.2 runner, committed
as `93b8a1d4b44e5af391b91f4addaa28b9b794f461` and shipped with its checksum
verified before launch. Preflight was 2026-12-22T14:24:35Z; the image is
`vllm-xpu:v0.36.0rc1-0a987f57` (the engine reports
`v0.36.0rc2.dev10+g0a987f57c`). Both the MTP and non-speculative postures
booted on fresh engines, all request, trace, summary, step and stack checks
were green, and the close restored the reference and completed one real
generation. The final record is `RUNNER_SUMMARY ok=108 fail=2`; the restore
returned 0.

The two red lines are `PROFILER_FLAGS_<posture>-boot: FAIL router=0 enabled=1`
one per posture. They are a runner gate defect, not an engine or profiler
failure: each posture has `PROFILER_COLLECTOR_..._OK` with `pti_error=0` and
`device_traces=0 of 10 activities=CPU`, and the serve logs contain the Rust
frontend's route warning at `rust/src/server/src/routes.rs:302`
(`profiler is enabled in the API server; this should only be used for local
development`, `mode="torch"`). The runner forces `VLLM_USE_RUST_FRONTEND=1`
(`posture.txt`), while the gate searched only the Python frontend's warning
at `vllm/entrypoints/serve/profile/api_router.py:63-68`. The live logs also
record `Frontend selection: frontend=rust mode=forced`. Thus the Python
marker is legitimately absent on this path; the gate's expectation was wrong.

Upstream read: the base tag's Rust route registration emits its own warning
and attaches `/start_profile` and `/stop_profile` at
`rust/src/server/src/routes.rs:301-309`; the Python route has the different
warning quoted above. No runtime change is needed or made. Launch 2 therefore
delivers the CPU-only host-side trace measurement but remains a red gate
record. The next step is a minimal runner/twin correction that accepts both
upstream frontend markers, proven in both directions and green twice before
a fresh measurement leg.

`launch2.log` is the runner's complete verdict log and
`host-manifest-launch2.md5` is the raw fetch manifest. `twin/` carries the four
authoring runs, including the corrected green pair used before this leg. The
launch-2 masks and their byte/CR proofs are recorded in
`results/REDACTION-2026-12-22-p2-serving-trace-launch2.md`.

The bank is byte-faithful: every unmasked file equals its fetched bytes.
Upstream's `markdownlint-cli2` hook runs with `--fix`, and its MD037
expression reads the underscore of `_report_usage_worker` and
`_report_continuous_usage` in the two dec1s trace summaries (four lines each)
as an emphasis marker with a space inside it, so its fix would delete that
space from banked evidence. The bank carries a scoped
`.markdownlint-cli2.jsonc` that disables only MD037 under this directory,
proven both ways on the raw files (eight issues without it, none with it).
The durable fix belongs in the trace-summary generator
(`tools/vllm-xpu/xpu_trace_summary.py`), whose identifier cells become code
spans with the next runner change; no banked byte was edited.
