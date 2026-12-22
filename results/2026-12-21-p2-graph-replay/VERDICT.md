# P2.1 graph replay: a second replay of the same executable returns while its first is in flight

P2's first measurement, on the stock image and with no fork patch in the
way: the XPU graph capture and replay behavior of the tag's own toolchain.
It answers the alignment ledger's XP-04(b) row — the predecessor shipped a
double buffer because, on the torch of its day, a second replay of the
same executable blocked until the first had drained; whether the tag's
torch still does is a measurement, never an assumption. The probe
(`tools/vllm-xpu/xpu_graph_replay_probe.py`) runs inside the image under
plain python3 on one card: a ladder of seven graphs (1 to 6000 in-place
multiplies of a 2048 x 2048 half tensor) and a group of in-flight cells on
a 20000-node chain, recorded as one JSON file and one stdout line per cell,
which the runner reads two ways.

## Verdict

XP-04(b) reads `returns`. On the image's toolchain (torch 2.15.0+xpu, git d0f2af8b66b2, oneAPI MKL 2026.1-Product Build 20260612) a second replay of the SAME
executable, launched while its first is draining a 26.16 ms chain, returns in
6.8 µs (trials 6.5, 6.8, 10.1)
— 0.0003 of the drain, under the classification's hundredth, and below the
9.9 µs an idle launch costs. The predecessor's
13.96 ms block is not on this toolchain: no double buffer is owed for
XP-04(b), and the ledger row closes with this bank. The classification
rule is the runner's own: blocks when the same-executable launch costs at
least a tenth of the drain, returns at most a hundredth, inconclusive when
the drain is shorter than ten empty launches.

The ladder's two facts for the engine: the replay's host cost is flat —
8.8 µs at one node, 13.6 µs at 6000 (0.8 ns per node) —
while the eager host cost grows 11.4 µs per node (16.5 µs to
68.5 ms); and the replay's wall grows 4.16 µs per node
against the eager's 11.4, the graph's wall speedup 50: 2.62x, 135: 2.70x, 400: 2.68x, 1000: 2.72x, 6000: 2.74x.

The leg closed `RUNNER_SUMMARY ok=12 fail=0`: every gate green, the reference engine stopped
for the probe and restored at the close, a real generation read on the
restored engine. There is no red.

## The leg

| Preflight (UTC) | Commit | Runner sha256 | Twin before it | Result | The red |
| --- | --- | --- | --- | --- | --- |
| 2026-12-21T22:02:58Z | `a4b4c0a991` | `8d27d43d965a` | twice, `twin/green1.log` and `twin/green2.log` (TWIN: 48 ok, 0 failed) | `RUNNER_SUMMARY ok=12 fail=0` | none |

The probe on the whole committed runner, the preflight at 2026-12-21T22:02:58Z, the reference engine stopped at
2026-12-21T22:05:01Z, the devices found free on the
first poll (`22:05:04Z graph-probe used0=43 used1=43`), the probe begun at 2026-12-21T22:06:04Z and
rc 0 at 2026-12-21T22:06:18Z — 14 s of device work — the close's quiesce at
22:06:22Z, the restore begun at 2026-12-21T22:07:22Z and `RESTORE_FINAL rc=0` at
2026-12-21T22:15:52Z. The probe's bytes on the host are the
commit's: `runner_sha256.txt` reads the runner at `8d27d43d965a` and the
probe at `bc8ace98f5b7`, both equal to the committed files by this
verdict's generator. The image is `vllm-xpu:v0.36.0rc1-0a987f57`
(`/opt/venv/lib/python3.14/site-packages` is where the probe read the graph class).
The fetched tree is 24 files and its log, every digest verified against the
host's manifest (25 lines) at the fetch; 22 are in the
bank. The two kernel-ring captures (the preflight's `dmesg_before` and the
close's `dmesg_after`, the kernel ring whole) are not: the ring names docker's
interfaces by random hex, the `typos` hook reads the three-letter runs
between the digits as misspellings, and no hook is reconfigured. Their
digests are in the manifest, the host's leg directory holds them, and
the census's evidence is the window file
`results/2026-12-21-p2-graph-replay/launch1/close/kernel_events.txt`,
which is banked.

The docker line the probe ran under is `docker run --rm --name vllm-xpu-graph-probe --device /dev/dri
--volume /dev/dri/by-path:/dev/dri/by-path --shm-size=16g --privileged --ipc=host --log-driver json-file`,
the tools read-only at `/probe` and the leg's `graph-probe/` read-write at `/out`,
under the runner's timeout (`results/2026-12-21-p2-graph-replay/launch1/graph-probe/docker_run.txt`).

## The in-flight cells

A chain of 20000 allocating multiplies on 256 elements, replayed
from an idle queue first, then a second replay of the same executable while
the first drains; two further cells launch a second graph onto a draining
one with another shape of sharing. Microseconds; three trials each.

| Cell | Readings | Median |
| --- | --- | --- |
| One replay's drain (launch to sync) | 26162.6 | — |
| A launch on the idle queue | 9.9 | — |
| The SAME executable launched while its first drains | 6.5, 6.8, 10.1 | 6.8 |
| The pair's wall (second launch to sync) | 40125.9, 40125.9, 40125.0 | — |
| Two executables sharing one memory pool, alternated | 11.0, 7.1, 6.5 | 7.1 |
| Two executables with separate pools, alternated | 15.4, 12.1, 6.4 | 12.1 |

The pair's wall is 40.1 ms, less than twice the single drain (52.3 ms): the
device overlaps the two chains' small kernels rather than queueing the
second behind the first, and the order test — a one-node graph adding one
to a counter, replayed twice in flight — reads 2.0 (`ordered=true`):
two in-flight replays of one executable keep their order. Nothing in the
launch path waits on the executable. The record is
`results/2026-12-21-p2-graph-replay/launch1/graph-probe/xpu_graph_replay_probe.json`.

## The ladder

For each graph: the capture wall (the first capture carries the lazy
one-time work), the first replay's wall, the isolated replay's host cost
and wall, the eager control (the same multiplies enqueued one by one), the
timed repetitions. Medians; the minimum, the ninth decile and the count
are in the record.

| Nodes | Capture (ms) | First replay (µs) | Replay host (µs) | Replay wall (µs) | Eager host (µs) | Eager wall (µs) | Iters |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 200.7 | 1575.1 | 8.8 | 53.8 | 16.5 | 40.1 | 200 |
| 10 | 0.4 | 188.6 | 9.2 | 58.9 | 120.2 | 132.0 | 200 |
| 50 | 0.7 | 230.7 | 9.6 | 225.4 | 578.5 | 590.5 | 200 |
| 135 | 1.7 | 587.9 | 10.0 | 579.3 | 1552.3 | 1564.7 | 200 |
| 400 | 4.2 | 1689.7 | 10.2 | 1698.4 | 4538.6 | 4551.7 | 200 |
| 1000 | 9.9 | 4236.3 | 10.5 | 4194.0 | 11389.7 | 11402.6 | 50 |
| 6000 | 58.2 | 25049.4 | 13.6 | 24999.7 | 68470.6 | 68487.0 | 50 |

Readings the generator computes from the cells: the capture costs about
9.6 µs per node once the one-time work is paid (the one-node
cell's 200.7 ms is that work); the replay's host cost is flat at
0.8 ns per node; the replay's wall grows 4.16 µs per node, the
eager's 11.4 — the eager's wall tracks its host cost (the host is
the eager's bottleneck at every size), and the graph's wall speedup is
50: 2.62x, 135: 2.70x, 400: 2.68x, 1000: 2.72x, 6000: 2.74x.

## The toolchain census

The probe's own census of what it ran on, read from torch:

| Field | The record |
| --- | --- |
| torch | 2.15.0+xpu (git d0f2af8b66b20da4baa50644c0cd3f887a2eae2e) |
| oneAPI MKL | 2026.1-Product Build 20260612 |
| Device | the host's Intel B70 card (its registered-mark name is in the record's `census.device`), device_id 0xE223, driver 1.17.39395+16, 32656MB, 256 CUs, 2 devices |
| The graph class | `torch.xpu.XPUGraph` from `/opt/venv/lib/python3.14/site-packages/torch/xpu/graphs.py` |
| `replay` | `def replay(self) -> None: r"""Replay the XPU work captured by this graph.""" super().replay()` |
| Capture warnings | none |

The first-lookup read, written before the probe was authored: global vLLM
at the tag aliases `torch.cuda.CUDAGraph` to `torch.xpu.XPUGraph`
(`vllm/v1/worker/xpu_model_runner.py:59`) with no in-flight handling of
its own, and this torch's `replay` is one launch of the captured graph
with no event and no second executable — the behavior is the device
runtime's, and the measurement is the fork's own.

## The close

The close quiesced (`22:06:22Z close used0=43 used1=43`), restored the reference engine through
the host's clean recipe and read one real generation on it. The recipe's
record (`results/2026-12-21-p2-graph-replay/launch1/close/restore.log`): attempt
1, the devices idle before the boot (`dev0=43MiB dev1=43MiB`),
the settle guard at 241 s (the recipe's own class name for a
reset, no boot inside its window), the serve launched at 2026-12-21T22:11:23Z,
health at 2026-12-21T22:15:46Z (263 s
after the launch), a generation (`Helsinki, which is also the country's`, finish length), `RESTORE_FINAL rc=0`.
The recipe's kernel census reads `n=0` — the byte-sized-ring read the
[stock-baseline](../2026-12-20-p0-stock-baseline/VERDICT.md) and
[gemma](../2026-12-21-p0-gemma-reference/VERDICT.md) banks recorded as blind, not as evidence.
The runner's own kernel window is the stamped one: `KERNEL_EVENTS_OK window=0 before=34 after=34 start=1415151546636 end=1415351287147 reboot=0`.
The close's generation on the restored engine: HTTP 200, `Helsinki, which is also the country's most populous city, with a population of` (5 prompt tokens, 16 completion).

## What it means for the plan

- XP-04(b) closes as `returns` on the tag's own torch: the double buffer the
  predecessor shipped is not owed here, and no fork patch follows from
  this row. The ledger is updated with this bank.
- The replay path is cheap and size-flat (8.8–13.6 µs of host time for 1–6000 nodes): the per-step
  overhead the engine pays around a graph is not the replay call. Where it
  is, is P2.2's measurement: the serving-level profiler trace on the stock
  dense graph posture.
- The ladder stands as the P2 reference: any fork change to the capture or
  replay path is compared against these cells, on the same image, with the
  same probe.
- The runner's two full kernel-ring captures are not bankable under the
  hook set: the kernel ring names docker's interfaces by random hex, the
  `typos` hook reads the three-letter runs between the digits as
  misspellings, and the law allows the hook set one entry, the verbatim
  directives. The next runner derive writes the kernel window and its
  stamps only; this leg's rings stay the host's record.
- P0 stays open on P0.0 alone (the GA tag is checked at every pass).

## The twin

Before the leg, the whole-runner twin ran twice over the committed runner
bytes (sha256 `8d27d43d965a`, the file under `--script`, proven equal to
the leg's `runner_sha256.txt` and to the commit's blob by this generator):
the two logs in `twin/`, each `TWIN: 48 ok, 0 failed` in 45 arms, the two
logs identical in their bodies (sha256 `0ecd9302b958` over 95 lines; the
`real`/`user`/`sys`/`rc=` wrapper lines differ by the clock) — the green leg,
the determinism pair, the four classification bands, the preflight refusals,
the probe's reds and four DEFECT arms, every defect arm seen. The logs are
in `twin/`.

## Evidence layout

- `launch1/`: the leg's directory as the host wrote it — `preflight/`
  (the device census, the image, the toolchain, the reference engine's
  identity), `graph-probe/` (`docker_run.txt`, `probe.log`, `rc.txt`,
  `xpu_graph_replay_probe.json`), `quiesce.log`, `reference_stop.log`,
  `runner_sha256.txt`, `timeline.txt`, `close/` (the restore's record, the
  close's generation, the kernel window file), and
  `commit.txt`; the two full kernel-ring captures are not in the bank (the
  leg section says why).
- `launch1.log`: the runner's log, 16 verdict lines.
- `host-manifest.md5`: the host's 25 digests of the tree as it was
  fetched (the three masked files differ in the bank and the two kernel-ring
  captures are not in it; the note beside it says by how much, the leg section
  says why).
- `twin/`: the two twin logs and the runner sha they ran.
- `SHA256SUMS`: every file of the bank, written last, no self-line.
- The masks this bank's bytes passed: `results/REDACTION-2026-12-21-p2-graph-replay.md`.
