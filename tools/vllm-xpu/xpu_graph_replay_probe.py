# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Measure XPU graph capture and replay of the image's own toolchain.

P2's first measurement: the torch build the image carries and the oneAPI
runtime under it, with no vLLM patch in the way. The probe captures
`torch.xpu.XPUGraph` objects and times what the engine's replay path pays
for them: `XPUGraphImpl::replay()` in PyTorch calls the queue's graph
execution once, with no event and no second executable, so the two costs
that matter are the launch itself and a launch onto an executable that is
still running.

Two groups of cells:

ladder
    For each node count, a graph of that many in-place multiplies on a
    2048 x 2048 half tensor: the capture wall, the first replay's wall
    (any lazy work after the capture), the isolated replay host cost (the
    call alone on an idle device, no synchronization after it), the
    replay wall (host and device), and the eager control (the same
    multiplies enqueued one by one, host cost and wall).

inflight
    A long thin chain, 256 elements and 20000 allocating nodes, whose
    drain is long enough to launch onto: the drain wall, the launch on an
    idle queue, a second replay of the SAME executable while its first is
    in flight, two executables sharing one memory pool alternated, two
    with separate pools alternated, and whether two in-flight replays of
    one executable run in order (an in-place add of one, read back).

The cells and the shapes are the predecessor project's replay benches,
re-cut as one program with named arguments and a JSON record (the
provenance is in the fork's registry). Diagnostic tooling: never ships.

Run inside the image with plain `python3`; the P2 runner
(`tools/vllm-xpu/run_graph_replay_probe.sh`) does, on one card, and reads
the cells two ways: the JSON record and the lines on stdout.

Usage:
    python3 tools/vllm-xpu/xpu_graph_replay_probe.py --out <file.json>

Args:
    --device: the card to measure (default 0).
    --nodes: the ladder's node counts (default 1 10 50 135 400 1000 6000).
    --iters: timed repetitions per ladder cell (default 200).
    --large-above: node counts above this take --large-iters (default 400).
    --large-iters: repetitions for the large cells (default 50).
    --warmup: untimed repetitions before each timed cell (default 3).
    --inflight-nodes: the chain length of the inflight cells (default 20000).
    --trials: timed trials of each inflight cell (default 3).
    --out: the JSON record's path.

"""

from __future__ import annotations

import argparse
import contextlib
import inspect
import json
import statistics
import time
import warnings
from collections.abc import Iterator

import torch

DEFAULT_NODES = (1, 10, 50, 135, 400, 1000, 6000)
LADDER_SHAPE = (2048, 2048)
INFLIGHT_ELEMENTS = 256
FACTOR = 1.0001


def parse_args() -> argparse.Namespace:
    """Parse the ladder, the iteration counts, and the record's path."""
    parser = argparse.ArgumentParser(description="XPU graph replay probe.")
    parser.add_argument("--device", type=int, default=0)
    parser.add_argument("--nodes", type=int, nargs="+", default=list(DEFAULT_NODES))
    parser.add_argument("--iters", type=int, default=200)
    parser.add_argument("--large-above", type=int, default=400)
    parser.add_argument("--large-iters", type=int, default=50)
    parser.add_argument("--warmup", type=int, default=3)
    parser.add_argument("--inflight-nodes", type=int, default=20000)
    parser.add_argument("--trials", type=int, default=3)
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    for name in ("nodes",):
        values = getattr(args, name)
        if any(v < 1 for v in values):
            parser.error(f"--{name} takes positive counts, got {values}")
    if args.iters < 1 or args.large_iters < 1 or args.warmup < 0 or args.trials < 1:
        parser.error("--iters, --large-iters and --trials take positive counts")
    if args.inflight_nodes < 1:
        parser.error("--inflight-nodes takes a positive count")
    return args


def now_us() -> float:
    """The clock the cells time against, in microseconds."""
    return time.perf_counter_ns() / 1000.0


def summarize(samples: list[float]) -> dict[str, float | int]:
    """The median, the minimum, and the ninth decile of timed samples."""
    ordered = sorted(samples)
    ninth = ordered[int(0.9 * (len(ordered) - 1))]
    return {
        "median": round(statistics.median(ordered), 1),
        "min": round(ordered[0], 1),
        "ninth_decile": round(ninth, 1),
        "n": len(ordered),
    }


@contextlib.contextmanager
def capture_warnings(record: list[str]) -> Iterator[None]:
    """Keep every warning message raised inside the block once, in order."""
    with warnings.catch_warnings(record=True) as caught:
        warnings.simplefilter("always")
        yield
    seen = set(record)
    for caught_warning in caught:
        text = str(caught_warning.message)
        if text not in seen:
            seen.add(text)
            record.append(text)


def build_ladder(nodes: int, base: torch.Tensor) -> torch.xpu.XPUGraph:
    """Capture `nodes` in-place multiplies of `base`: one node each."""
    graph = torch.xpu.XPUGraph()
    with torch.xpu.graph(graph):
        for _ in range(nodes):
            base.mul_(FACTOR)
    return graph


def build_chain(
    base: torch.Tensor, nodes: int, pool: object | None = None
) -> torch.xpu.XPUGraph:
    """Capture `nodes` allocating multiplies of `base`, optionally in a pool."""
    graph = torch.xpu.XPUGraph()
    with torch.xpu.graph(graph, pool=pool):
        b = base
        for _ in range(nodes):
            b = b * FACTOR
    return graph


def ladder_cell(
    nodes: int, iters: int, warmup: int, warned: list[str]
) -> dict[str, object]:
    """Time one ladder cell on a fresh tensor; return its record."""
    base = torch.ones(LADDER_SHAPE, device="xpu", dtype=torch.float16)
    torch.xpu.synchronize()
    t0 = now_us()
    with capture_warnings(warned):
        graph = build_ladder(nodes, base)
    capture_us = now_us() - t0
    torch.xpu.synchronize()
    t0 = now_us()
    graph.replay()
    torch.xpu.synchronize()
    first_replay_wall_us = now_us() - t0
    for _ in range(warmup):
        graph.replay()
    torch.xpu.synchronize()
    host: list[float] = []
    wall: list[float] = []
    eager_host: list[float] = []
    eager_wall: list[float] = []
    for _ in range(iters):
        torch.xpu.synchronize()
        base.fill_(1.0)
        torch.xpu.synchronize()
        t0 = now_us()
        graph.replay()
        host.append(now_us() - t0)
        torch.xpu.synchronize()
        wall.append(now_us() - t0)
        torch.xpu.synchronize()
        base.fill_(1.0)
        torch.xpu.synchronize()
        t0 = now_us()
        for _ in range(nodes):
            base.mul_(FACTOR)
        eager_host.append(now_us() - t0)
        torch.xpu.synchronize()
        eager_wall.append(now_us() - t0)
    return {
        "capture_ms": round(capture_us / 1000.0, 1),
        "first_replay_wall_us": round(first_replay_wall_us, 1),
        "replay_host_us": summarize(host),
        "replay_wall_us": summarize(wall),
        "eager_host_us": summarize(eager_host),
        "eager_wall_us": summarize(eager_wall),
        "iters": iters,
    }


def inflight_cell(nodes: int, trials: int) -> dict[str, object]:
    """Time the in-flight cells on one chain shape; return their record."""
    shape = (INFLIGHT_ELEMENTS,)
    base = torch.zeros(shape, device="xpu", dtype=torch.float16)
    graph = build_chain(base, nodes)
    for _ in range(2):
        graph.replay()
    torch.xpu.synchronize()
    t0 = now_us()
    graph.replay()
    torch.xpu.synchronize()
    drain_wall_us = now_us() - t0
    torch.xpu.synchronize()
    t0 = now_us()
    graph.replay()
    empty_launch_us = now_us() - t0
    torch.xpu.synchronize()
    same_inflight: list[float] = []
    same_wall: list[float] = []
    for _ in range(trials):
        torch.xpu.synchronize()
        graph.replay()
        t0 = now_us()
        graph.replay()
        same_inflight.append(now_us() - t0)
        torch.xpu.synchronize()
        same_wall.append(now_us() - t0)
    pool = torch.xpu.graph_pool_handle()
    left = torch.zeros(shape, device="xpu", dtype=torch.float16)
    right = torch.zeros(shape, device="xpu", dtype=torch.float16)
    graph_a = build_chain(left, nodes, pool=pool)
    graph_b = build_chain(right, nodes, pool=pool)
    for _ in range(2):
        graph_a.replay()
        graph_b.replay()
    torch.xpu.synchronize()
    shared: list[float] = []
    for _ in range(trials):
        torch.xpu.synchronize()
        graph_a.replay()
        t0 = now_us()
        graph_b.replay()
        shared.append(now_us() - t0)
        torch.xpu.synchronize()
    far = torch.zeros(shape, device="xpu", dtype=torch.float16)
    wide = torch.zeros(shape, device="xpu", dtype=torch.float16)
    graph_c = build_chain(far, nodes)
    graph_d = build_chain(wide, nodes)
    torch.xpu.synchronize()
    separate: list[float] = []
    for _ in range(trials):
        torch.xpu.synchronize()
        graph_c.replay()
        t0 = now_us()
        graph_d.replay()
        separate.append(now_us() - t0)
        torch.xpu.synchronize()
    counter = torch.zeros(1, device="xpu", dtype=torch.float32)
    adder = torch.xpu.XPUGraph()
    with torch.xpu.graph(adder):
        counter.add_(1.0)
    adder.replay()
    adder.replay()
    torch.xpu.synchronize()
    ordered = bool(counter.item() == 2.0)
    return {
        "nodes": nodes,
        "elements": INFLIGHT_ELEMENTS,
        "drain_wall_us": round(drain_wall_us, 1),
        "empty_launch_us": round(empty_launch_us, 1),
        "samegraph_inflight_us": [round(v, 1) for v in same_inflight],
        "samegraph_inflight_median_us": round(statistics.median(same_inflight), 1),
        "samegraph_inflight_wall_us": [round(v, 1) for v in same_wall],
        "shared_pool_alt_us": [round(v, 1) for v in shared],
        "shared_pool_alt_median_us": round(statistics.median(shared), 1),
        "separate_pool_alt_us": [round(v, 1) for v in separate],
        "separate_pool_alt_median_us": round(statistics.median(separate), 1),
        "samegraph_inflight_ordered": ordered,
    }


def census(warned: list[str]) -> dict[str, object]:
    """The toolchain the cells ran on: the torch build, the card, the class."""
    replay = getattr(torch.xpu.XPUGraph, "replay", None)
    try:
        replay_source = inspect.getsource(replay) if replay is not None else "none"
    except (OSError, TypeError):
        replay_source = "bound"
    try:
        source_file = inspect.getsourcefile(torch.xpu.XPUGraph) or "unknown"
    except TypeError:
        source_file = "unknown"
    return {
        "torch": torch.__version__,
        "git_version": getattr(torch.version, "git_version", "unknown"),
        "build": torch.__config__.show().splitlines(),
        "device_count": torch.xpu.device_count(),
        "device": str(torch.xpu.get_device_properties(0)),
        "xpu_graph_source_file": source_file,
        "xpu_graph_replay_source": replay_source,
        "capture_warnings": warned,
    }


def main() -> None:
    """Run the cells and write the record; print one line per cell."""
    args = parse_args()
    if torch.xpu.device_count() == 0:
        raise SystemExit("no XPU device")
    torch.xpu.set_device(args.device)
    warned: list[str] = []
    ladder: dict[str, object] = {}
    for nodes in args.nodes:
        iters = args.iters if nodes <= args.large_above else args.large_iters
        ladder[str(nodes)] = ladder_cell(nodes, iters, args.warmup, warned)
    inflight = inflight_cell(args.inflight_nodes, args.trials)
    record = {
        "schema": 1,
        "census": census(warned),
        "params": {
            "device": args.device,
            "nodes": list(args.nodes),
            "iters": args.iters,
            "large_above": args.large_above,
            "large_iters": args.large_iters,
            "warmup": args.warmup,
            "ladder_shape": list(LADDER_SHAPE),
            "inflight_nodes": args.inflight_nodes,
            "inflight_elements": INFLIGHT_ELEMENTS,
            "trials": args.trials,
        },
        "ladder": ladder,
        "inflight": inflight,
    }
    with open(args.out, "w", newline="\n") as handle:
        json.dump(record, handle, indent=1, sort_keys=True)
        handle.write("\n")
    info = record["census"]
    git = str(info["git_version"])[:12]
    print(
        f"GRAPH_REPLAY_PROBE torch={info['torch']} git={git} "
        f"devices={info['device_count']}",
        flush=True,
    )
    for nodes in args.nodes:
        cell = ladder[str(nodes)]
        print(
            f"GRAPH_REPLAY_PROBE_LADDER nodes={nodes} "
            f"capture_ms={cell['capture_ms']} "
            f"first_replay_wall_us={cell['first_replay_wall_us']} "
            f"replay_host_us={cell['replay_host_us']['median']} "
            f"replay_wall_us={cell['replay_wall_us']['median']} "
            f"eager_host_us={cell['eager_host_us']['median']} "
            f"eager_wall_us={cell['eager_wall_us']['median']} "
            f"iters={cell['iters']}",
            flush=True,
        )
    print(
        f"GRAPH_REPLAY_PROBE_INFLIGHT nodes={inflight['nodes']} "
        f"drain_wall_us={inflight['drain_wall_us']} "
        f"empty_launch_us={inflight['empty_launch_us']} "
        f"samegraph_inflight_us={inflight['samegraph_inflight_median_us']} "
        f"shared_pool_alt_us={inflight['shared_pool_alt_median_us']} "
        f"separate_pool_alt_us={inflight['separate_pool_alt_median_us']} "
        f"ordered={str(inflight['samegraph_inflight_ordered']).lower()}",
        flush=True,
    )
    print("GRAPH_REPLAY_PROBE_DONE", flush=True)


if __name__ == "__main__":
    main()
