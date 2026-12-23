# P2.2b small-copy probe: on the image's own UMD, every copy form of at most 64 KiB blocks behind in-flight work — the cliff is exact

P2's second measurement, on the stock image and with no fork patch in the
way: the host cost of the step's first host-to-device copies behind
in-flight work. The P2.2 serving trace names the class (the first copy of
every step blocks for the previous step's remaining device time: ~25 ms
behind the target forward, ~6.5 ms behind the draft forward); the
torch-xpu-ops bytes name the mechanism (issue #5403, PR #6264: Level Zero
serves a `sycl::queue::memcpy` of at most 64 KiB with a host-side memcpy
that first drains the queue). Whether the image's own UMD does so is a
measurement, never an assumption: the rig's effective stack is the image's
OMIX bundle (driver 1.17.39395+16), a third stack upstream never tested
(neither the async-validated 1.15.38308 nor the failing nightly's
1.15.39122+14). The probe (`tools/vllm-xpu/xpu_memcpy_probe.py`) runs
inside the image under plain python3 on one card: eleven copy forms x
seven sizes, each timed on an idle queue and behind the graph-replay
holder (a 20000-node chain, ~20 ms drain) and, for the eager cell, behind
an eager matmul chain; plus the reuse, view and overwrite facts once. The
runner runs the probe once per adapter environment setting (default,
immediate command lists off, copy engine on, copy engine off) and reads
the record two ways.

## Verdict

On the image's own stack the class is confirmed, in every adapter
setting, with an exact cliff: a `copy_(pinned_cpu, non_blocking=True)`
H2D copy of 64 B or 64 KiB returns after 20.1-20.4 ms behind the holder —
the holder's whole drain — where the same copy costs 12.6-19.1 us once
the queue is drained. At 65544 B (64 KiB + 8) the same copy returns in
16.1-17.1 us while its wall still carries the drain: the copy is
enqueued, not waited on. The cliff sits exactly at 64 KiB, the
torch-xpu-ops #5403/PR #6264 threshold, on a UMD upstream never tested.
The same holds for the contiguous UVA same-device copy
(`dst.copy_(uva_view)`) the speculator's `_copy_request_inputs` already
takes: 64 B and 64 KiB block, 65544 B returns. The forms that do NOT
block behind in-flight work: copies above 64 KiB, kernel reads of UVA
and device memory (26-28 us busy), device-to-device copies from device
memory, and the non-contiguous UVA D2D form (34-39 us busy — the
copy_kernel path, not `q.copy`). The UR adapter knobs — immediate command
lists off, copy engine on and off — do not change the class: the payload
is byte-identical in all four settings. The eager holder's drain (~15 ms)
is too short against its own empty launch (~7-9 ms) to classify: that
cell reads inconclusive by the runner's band rule, and the finding does
not ride on it.

The leg closed `RUNNER_SUMMARY ok=21 fail=0`: every gate green, the
reference engine stopped for the probe and restored at the close, a real
generation read on the restored engine. There is no red. The
classification lines are information, never a gate: a measurement has no
failing value.

## The leg

| Preflight (UTC) | Commit | Runner sha256 | Twin before it | Result | The red |
| --- | --- | --- | --- | --- | --- |
| 2026-12-23T04:29:57Z | `2c5f228985` | `c4a5d1a86be7` | twice, `twin/green1.log` and `twin/green2.log` (TWIN: 60 ok, 0 failed) | `RUNNER_SUMMARY ok=21 fail=0` | none |

The probe on the whole committed runner, the preflight done at
2026-12-23T04:30:00Z, the reference engine stopped at 04:32:01Z, the four
probe cells run 04:33:07Z to 04:35:42Z (each ~37 s of device work, rc 0),
the restore begun at 04:36:45Z and `RESTORE_FINAL rc=0` at 04:45:15Z, the
close done at 04:45:16Z. The probe's bytes on the host are the commit's:
`runner_sha256.txt` reads the runner at `c4a5d1a86be7...` and the probe
at `7c71a74910fe...`, both equal to the committed files by this
verdict's generator. The image is `vllm-xpu:v0.36.0rc1-0a987f57`. The
fetched tree is 45 files and its log, every digest verified against the
host's manifest (46 lines) at the fetch; 43 are in the bank. The two
full kernel-ring captures (the preflight's `dmesg_before` and the
close's `dmesg_after`, 543 KB each, 6959 `veth<hash>` lines apiece)
are not: the ring names docker's interfaces by random hex, the `typos`
hook reads the three-letter runs between the digits as misspellings, and
no hook is reconfigured. Their digests are in the manifest, the host's
leg directory holds them, and the census's evidence is the window file
`results/2026-12-23-p2-memcpy-probe/launch1/close/kernel_events.txt`
(empty: `KERNEL_EVENTS_OK window=0 before=31 after=31 ... reboot=0`),
which is banked.

The docker line each probe cell ran under is `docker run --rm --name
vllm-xpu-memcpy-probe --device /dev/dri --privileged --ipc=host
--log-driver json-file` with the setting's adapter variables after the
probe flags, the tools read-only at `/probe` and the leg's
`memcpy-probe/<setting>/` read-write at `/out`, under the runner's
timeout (`results/2026-12-23-p2-memcpy-probe/launch1/memcpy-probe/default/docker_run.txt`).

## The cells

Microseconds; 20 trials, 2 warmups, medians. The holder: graph drain
19.5-20.5 ms, graph empty launch 29.7-54.3 us, eager drain ~15 ms, eager
empty launch 7.3-8.8 ms. The default setting's readings for the cells
that decide the class (the other three settings read the same class):

| Cell | Size | Idle (us) | Busy (us) | Busy wall (us) | Class |
| --- | --- | --- | --- | --- | --- |
| `h2d_pinned` (the engine's `async_tensor_h2d` form) | 64 | 12.6 | 20085.1 | 20103.8 | blocks |
| `h2d_pinned` | 65536 (64 KiB) | 19.1 | 20355.1 | 20376.2 | blocks |
| `h2d_pinned` | 65544 (64 KiB + 8) | 14.6 | 17.1 | 20262.3 | returns |
| `d2d_uva_copy` (the speculator's `_copy_request_inputs` form) | 64 | 12.4 | 20339.0 | 20348.8 | blocks |
| `d2d_uva_copy` | 65536 | 18.8 | 20300.8 | 20321.3 | blocks |
| `d2d_uva_copy` | 65544 | 14.0 | 16.1 | 20361.2 | returns |
| `kernel_read_uva` (a compute kernel reading the UVA view) | 64 | 21.8 | 28.2 | 20184.6 | returns |
| `kernel_read_uva` | 65536 | 21.8 | 26.1 | 20387.5 | returns |
| `noncontig_d2d_uva` (`dst[::2].copy_(view[::2])`) | 64 | 29.4 | 38.9 | 20208.2 | returns |
| `noncontig_d2d_uva` | 65536 | 29.4 | 34.3 | 20554.8 | returns |

The full per-setting payload, identical in all four:

```text
h2d_64B=blocks h2d_64K=blocks h2d_64K8=returns h2d_1M=returns
pageable_64B=blocks sync_64B=blocks to_64B=blocks uva_64B=blocks
uva_64K=blocks dev_64B=returns kernel_uva_64B=returns
kernel_uva_64K=returns kernel_dev_64B=returns
noncontig_uva_64B=returns noncontig_h2d_64B=blocks eager_64B=inconclusive
```

`pageable_64B=blocks` and `sync_64B=blocks` are the controls (the
pageable form takes the staging branch, the sync form waits by design);
`dev_64B=returns` is the device-memory D2D control. The record is
`results/2026-12-23-p2-memcpy-probe/launch1/memcpy-probe/default/xpu_memcpy_probe.json`.

## The facts

Measured once per setting, identical class in all four:

| Fact | Reading | Meaning |
| --- | --- | --- |
| `record_stream` | unsupported | pinned memory on this build does not accept `record_stream` (AttributeError/RuntimeError/TypeError) |
| `reuse_blocked_unrecorded` | false | an UNRECORDED pinned block is handed out again at once while a kernel enqueued behind the holder still reads its view — the #5403 reuse hazard shape is real on this build |
| `view_same_ptr` | true | the UVA view is the host pointer itself |
| `view_correct` | true | a kernel reads the UVA view's bytes correctly |
| `overwrite_result` | original | the source overwritten at once after the non_blocking copy did not corrupt the destination — consistent with the copy having drained before it returned |
| `view_make_us` | 22.2-35.2 | the UVA view's host cost |

The `record_stream=unsupported` + `reuse_blocked_unrecorded=false` pair is
a second finding for the pinned-allocator path, separate from the copy
barrier: on this build the caching host allocator cannot record the
stream, so a pinned block's reuse is not held back by any event.

## The toolchain census

The probe's own census of what it ran on, read from torch (identical in
all four settings):

| Field | The record |
| --- | --- |
| torch | 2.15.0+xpu (git d0f2af8b66b20da4baa50644c0cd3f887a2eae2e) |
| Device | the host's Intel B70 card (its registered-mark name is in the record's `census.device`), device_id 0xE223, driver 1.17.39395+16, platform "Intel(R) oneAPI Unified Runtime over Level-Zero V2", 32656MB, 256 CUs, 2 devices |
| vllm-xpu-kernels | 0.1.18 (registers the UVA view op) |
| SYCL runtime / UR adapter | 2026.1.2 / 2026.1.2 |
| Adapter env | all five adapter variables unset in the default cell; the other cells set their own pair |

The first-lookup read, written before the probe was authored: global
vLLM at the tag routes the step's small inputs through
`async_tensor_h2d` (`vllm/utils/torch_utils.py:726-752`, pinned staging
then `.to(device, non_blocking=True)`) and the speculator's
`_copy_request_inputs` through a UVA view (`speculator.py:722-749`,
`temperature.copy_(temperature)` over
`get_accelerator_view_from_cpu_tensor`, `vllm/platforms/xpu.py:765-788`);
torch-xpu-ops `Copy.cpp` @ main 1466d0b3 serves both with
`q.memcpy`/`q.copy` and has no H2D kernel path (the dtype-converting and
non-contiguous H2D forms take the temporaries branch and copy by the same
`q.memcpy`). The measurement is the fork's own: the image's UMD is the
deciding layer, and it is the image's OMIX pin, inside the repository's
scope.

## The close

The close quiesced and restored the reference engine through the host's
clean recipe (`results/2026-12-23-p2-memcpy-probe/launch1/close/restore.log`): attempt 1, the devices idle
before the boot (`dev0=43MiB dev1=43MiB`), the settle guard at 241 s (no
boot inside its window), the serve launched at 2026-12-23T04:40:46Z,
health at 04:45:09Z, a generation (`Helsinki, which is also the country's`,
finish length), `RESTORE_FINAL rc=0`. The runner's own kernel window is the
stamped one: `KERNEL_EVENTS_OK window=0 before=31 after=31 start=1524767705081 end=1525110587163 reboot=0`.
The close's generation on the restored engine: HTTP 200, the same
`Helsinki` completion (its response file was removed under D-27, see
`results/2026-12-23-d27-predecessor-reference-removal/VERDICT.md`).

## What it means for the plan

- The P2.2 trace's barrier class is confirmed on the image's own stack,
  at the exact 64 KiB threshold the torch-xpu-ops bytes name: the first
  P2 series patch targets the small-copy forms. The candidates, in the
  order the measurement points: the UVA zero-copy view machinery
  (`vllm/platforms/xpu.py:765-788`) for the step's small inputs (no copy
  command at all — `kernel_read_uva` returns behind in-flight work), and/or
  the dependency-layer OMIX pin (a rebuild), which is where the
  maintainer named the fix belongs. The non-contiguous H2D forms are NOT
  an alternative: `Copy.cpp` has no H2D kernel path, they convert on the
  host and copy by the same `q.memcpy`.
- The eager holder's cell is inconclusive by the band rule (its drain is
  shorter than ten of its own empty launches); the finding does not ride
  on it, and no twin or re-run is owed for it.
- The `record_stream=unsupported` + `reuse_blocked_unrecorded=false`
  pair is banked as a finding for the pinned-allocator path; it is not
  gated and no fix is proposed from it here.
- The runner's two full kernel-ring captures are not bankable under the
  hook set (the ring names docker's interfaces by random hex, the `typos`
  hook reads the three-letter runs between the digits as misspellings);
  the leg's rings stay the host's record, their digests in the manifest.
- P0 stays open on P0.0 alone (the GA tag is checked at every pass).

## The twin

Before the leg, the whole-runner twin ran twice over the committed runner
bytes (md5 `25d30b9e734069e8201a39b70f3efae1`, the file under `--script`,
proven equal to the leg's `runner_sha256.txt` runner by sha256
`c4a5d1a86be7...` and to the commit's blob):
the two logs in `twin/`, each `TWIN: 60 ok, 0 failed` in 55 arms, the two
logs identical in their bodies (md5 `27c093e4c6f8e5214c1d3e935c548c5f`,
117 lines each) — the green leg, the determinism pair, the four
classification bands, the four environment settings, the preflight
refusals, the probe's rc / hang / no-marker / no-record / bad-record /
missing-key / line-drift reds, the kernel family, the toolchain and
package listings, the restore family, and five DEFECT arms, every defect
arm seen. The first full run was 29/31; all four reds were root-caused
from the printed bytes before any fix (the second reader's row-join, the
twin's two container-line pins, the BAD_RECORD loop-continuation
expectation, the kernel-delta arms' per-container count) and are
recorded in the tools commit `2c5f228985`.

## Evidence layout

- `launch1/`: the leg's directory as the host wrote it — `preflight/`
  (the device census, the image, the toolchain, the reference engine's
  identity), `memcpy-probe/<setting>/` for default, icc0, ce1, ce0
  (`docker_run.txt`, `probe.log`, `rc.txt`, `record_medians.txt`,
  `cell_lines.txt`, `xpu_memcpy_probe.json`), `quiesce.log`,
  `reference_stop.log`, `runner_sha256.txt`, `timeline.txt`, `close/`
  (the restore's record, the close's generation, the kernel window
  file), and `commit.txt`; the two full kernel-ring captures are not in
  the bank (the leg section says why).
- `launch1.log`: the runner's log, the 21 verdict lines.
- `host-manifest.md5`: the host's 46 digests of the tree and log as they
  were fetched (the two kernel-ring files differ in the bank and are
  named in the leg section; every other digest verified 46/46 at the
  fetch).
- `twin/`: the two green logs and the runner digest.
