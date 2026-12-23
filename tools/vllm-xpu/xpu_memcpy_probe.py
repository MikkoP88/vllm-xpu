# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Measure the host cost of small copies behind in-flight work on this stack.

P2's second measurement. The serving trace (bank 2026-12-22-p2-serving-trace)
shows the first host-to-device copy of every step blocking for the previous
step's work: ~25 ms behind the target forward and ~6.5 ms behind the draft
forward, where the same copy costs tens of microseconds once the queue has
drained. The torch-xpu-ops bytes name the mechanism (issue #5403, PR #6264):
Level Zero serves a `sycl::queue::memcpy` of at most 64 KiB with a host-side
memcpy that first drains the queue, so a small
`copy_(pinned_cpu, non_blocking=True)` blocks its caller. Whether the
image's own stack does so is a measurement, never an assumption: this probe
times, on an idle queue and behind a long chain of in-flight work, every
copy form the engine's step takes and the forms that could replace them.

The holder is the graph-replay probe's chain (20000 allocating multiplies
of a 256-element tensor, a 26 ms drain at the P2.1 leg), replayed without
a wait; each busy cell times an operation's host return against it. One
cell holds an eager chain of matmuls instead, so the finding does not ride
on graph replay alone.

Cells (each on an idle queue and behind the holder, for every size):
    h2d_pinned          dst.copy_(pinned_cpu, non_blocking=True): the
                        engine's async_tensor_h2d form
    h2d_pinned_eager    the same behind the eager matmul chain
    h2d_pageable        a pageable source: the copy's staging branch
    h2d_pinned_sync     non_blocking=False: the waiting form, a control
    h2d_to              pinned_cpu.to("xpu", non_blocking=True): the
                        function's no-out form
    d2d_uva_copy        dst.copy_(uva_view, non_blocking=True): the
                        speculator's _copy_request_inputs form, a
                        same-device copy from a device view of pinned host
                        memory
    d2d_dev_copy        dst.copy_(device_src, non_blocking=True): a control
    kernel_read_uva     torch.mul(uva_view, 2, out=device_dst): a compute
                        kernel reading pinned host memory, no copy command
    kernel_read_dev     the same from device memory: a control
    noncontig_d2d_uva   dst[::2].copy_(uva_view[::2]): a non-contiguous
                        same-device form, which torch-xpu-ops may serve
                        with its copy kernel
    noncontig_h2d       dst[::2].copy_(pinned_cpu[::2]): a non-contiguous
                        host form (temporaries on the host)

Facts, once: whether pinned memory accepts record_stream on this build and
whether a recorded block waits before its reuse; whether the UVA view is
the host pointer itself, reads correctly through a kernel, and what it
costs to make; and whether a pinned source may be overwritten at once
after a non_blocking copy (the #5403 shape).

The record is written two ways: a JSON file and one line per cell on
stdout. The runner (tools/vllm-xpu/run_xpu_memcpy_probe.sh) reads both,
runs the probe once per adapter environment setting, and classifies the
core cells as information: a measurement has no failing value. Diagnostic
tooling; never ships.

Run inside the image with plain `python3`. The UVA view op is registered by
the kernels package (vllm_xpu_kernels._C), imported first.

Usage:
    python3 tools/vllm-xpu/xpu_memcpy_probe.py --out <file.json>

Args:
    --device: the card to measure (default 0).
    --sizes: the byte sizes of the copies (default 64 1024 16384 65536
        65544 131072 1048576: the cliff at 64 KiB, eight bytes above it,
        and the engine's own step tensors' range; multiples of 8).
    --arms: the cells to time (default: every cell above).
    --trials: timed repetitions per cell (default 20).
    --warmup: untimed repetitions before each cell (default 2).
    --holder-nodes: the chain length of the graph holder (default 20000).
    --eager-holder: the matmul count of the eager holder (default 150).
    --out: the JSON record's path.

"""

from __future__ import annotations

import argparse
import importlib.metadata
import json
import os
import statistics
import time

import torch
import vllm_xpu_kernels._C  # noqa: F401  (registers the UVA view op)

DEFAULT_SIZES = (64, 1024, 16384, 65536, 65544, 131072, 1048576)
DEFAULT_ARMS = (
    "h2d_pinned",
    "h2d_pinned_eager",
    "h2d_pageable",
    "h2d_pinned_sync",
    "h2d_to",
    "d2d_uva_copy",
    "d2d_dev_copy",
    "kernel_read_uva",
    "kernel_read_dev",
    "noncontig_d2d_uva",
    "noncontig_h2d",
)
INFLIGHT_ELEMENTS = 256
FACTOR = 1.0001
EAGER_SHAPE = (2048, 2048)
ADAPTER_ENVS = (
    "SYCL_PI_LEVEL_ZERO_USE_IMMEDIATE_COMMANDLISTS",
    "UR_L0_USE_IMMEDIATE_COMMANDLISTS",
    "SYCL_PI_LEVEL_ZERO_USE_COPY_ENGINE",
    "UR_L0_USE_COPY_ENGINE",
    "TORCH_XPU_USE_COPY_ENGINE",
)
FACT_KEYS = (
    "record_stream",
    "reuse_blocked_recorded",
    "reuse_blocked_unrecorded",
    "view_same_ptr",
    "view_correct",
    "overwrite_result",
)


def parse_args() -> argparse.Namespace:
    """Parse the sizes, the cells, the counts, and the record's path."""
    parser = argparse.ArgumentParser(description="Small-copy host-cost probe.")
    parser.add_argument("--device", type=int, default=0)
    parser.add_argument("--sizes", type=int, nargs="+", default=list(DEFAULT_SIZES))
    parser.add_argument("--arms", nargs="+", default=list(DEFAULT_ARMS))
    parser.add_argument("--trials", type=int, default=20)
    parser.add_argument("--warmup", type=int, default=2)
    parser.add_argument("--holder-nodes", type=int, default=20000)
    parser.add_argument("--eager-holder", type=int, default=150)
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    if any(s < 8 or s % 8 for s in args.sizes):
        parser.error(
            f"--sizes takes byte counts that are multiples of 8, got {args.sizes}"
        )
    unknown = [a for a in args.arms if a not in DEFAULT_ARMS]
    if unknown:
        parser.error(f"--arms takes names from {list(DEFAULT_ARMS)}, got {unknown}")
    if (
        args.trials < 1
        or args.warmup < 0
        or args.holder_nodes < 1
        or args.eager_holder < 1
    ):
        parser.error("--trials, --holder-nodes and --eager-holder take positive counts")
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


def graph_holder(nodes: int):
    """A replayable chain whose drain is the busy cells' wait; returns it."""
    base = torch.zeros((INFLIGHT_ELEMENTS,), device="xpu", dtype=torch.float16)
    graph = build_chain(base, nodes)
    for _ in range(2):
        graph.replay()
    torch.xpu.synchronize()
    return graph.replay


def eager_holder(count: int):
    """`count` matmuls enqueued without a wait; returns the enqueue."""

    def hold() -> None:
        left = torch.ones(EAGER_SHAPE, device="xpu", dtype=torch.float16)
        right = torch.ones(EAGER_SHAPE, device="xpu", dtype=torch.float16)
        product = left
        for _ in range(count):
            product = product @ right

    hold()
    torch.xpu.synchronize()
    return hold


def drain_wall_us(hold) -> float:
    """The host wall of one holder launch and the device's drain of it."""
    torch.xpu.synchronize()
    t0 = now_us()
    hold()
    torch.xpu.synchronize()
    return now_us() - t0


def make_ops(size: int, view_op) -> dict[str, object]:
    """The cells' operations over fresh tensors of `size` bytes."""
    n = size // 4  # int32 elements; the strided cells take every second one
    pinned = torch.arange(n, dtype=torch.int32, device="cpu", pin_memory=True)
    pageable = torch.arange(n, dtype=torch.int32, device="cpu")
    dev_src = torch.arange(n, dtype=torch.int32, device="xpu")
    dst = torch.zeros(n, dtype=torch.int32, device="xpu")
    out = torch.zeros(n, dtype=torch.int32, device="xpu")
    view = view_op(pinned)
    ops: dict[str, object] = {
        "h2d_pinned": lambda: dst.copy_(pinned, non_blocking=True),
        "h2d_pageable": lambda: dst.copy_(pageable, non_blocking=True),
        "h2d_pinned_sync": lambda: dst.copy_(pinned),
        "h2d_to": lambda: pinned.to("xpu", non_blocking=True),
        "d2d_uva_copy": lambda: dst.copy_(view, non_blocking=True),
        "d2d_dev_copy": lambda: dst.copy_(dev_src, non_blocking=True),
        "kernel_read_uva": lambda: torch.mul(view, 2, out=out),
        "kernel_read_dev": lambda: torch.mul(dev_src, 2, out=out),
        "noncontig_d2d_uva": lambda: dst[::2].copy_(view[::2]),
        "noncontig_h2d": lambda: dst[::2].copy_(pinned[::2]),
    }
    # the eager cell is the engine's form behind the other holder
    ops["h2d_pinned_eager"] = ops["h2d_pinned"]
    return ops


def time_cell(op, hold, trials: int, warmup: int) -> dict[str, object]:
    """Host return time of `op` on an idle queue and behind `hold`."""
    for _ in range(warmup):
        torch.xpu.synchronize()
        op()
    torch.xpu.synchronize()
    idle: list[float] = []
    busy: list[float] = []
    wall: list[float] = []
    for _ in range(trials):
        torch.xpu.synchronize()
        t0 = now_us()
        op()
        idle.append(now_us() - t0)
        torch.xpu.synchronize()
    for _ in range(trials):
        torch.xpu.synchronize()
        hold()
        t0 = now_us()
        op()
        busy.append(now_us() - t0)
        torch.xpu.synchronize()
        wall.append(now_us() - t0)
    return {
        "idle_us": summarize(idle),
        "busy_us": summarize(busy),
        "busy_wall_us": summarize(wall),
    }


def facts(view_op, hold) -> dict[str, object]:
    """The reuse, view and overwrite facts of this build, each measured."""
    out: dict[str, object] = {}
    stream = torch.xpu.current_stream()
    n = 1 << 18  # 1 MiB of int32
    block = torch.zeros(n, dtype=torch.int32, device="cpu", pin_memory=True)
    can_record = True
    try:
        block.record_stream(stream)
    except (AttributeError, RuntimeError, TypeError):
        can_record = False
    out["record_stream"] = "supported" if can_record else "unsupported"

    # A recorded pinned block must not be handed out again while a kernel
    # enqueued behind the holder still reads its view; an unrecorded one is.
    def reuse_blocked(record: bool) -> bool:
        torch.xpu.synchronize()
        base = torch.zeros(n, dtype=torch.int32, device="cpu", pin_memory=True)
        base_view = view_op(base)
        sink = torch.zeros(n, dtype=torch.int32, device="xpu")
        hold()
        torch.mul(base_view, 2, out=sink)
        if record:
            base.record_stream(stream)
        address = base.data_ptr()
        del base_view, base
        again = torch.zeros(n, dtype=torch.int32, device="cpu", pin_memory=True)
        reused = again.data_ptr() == address
        torch.xpu.synchronize()
        return not reused

    out["reuse_blocked_recorded"] = reuse_blocked(True) if can_record else "unsupported"
    out["reuse_blocked_unrecorded"] = reuse_blocked(False)

    source = torch.arange(1024, dtype=torch.int32, device="cpu", pin_memory=True)
    torch.xpu.synchronize()
    t0 = now_us()
    view = view_op(source)
    out["view_make_us"] = round(now_us() - t0, 1)
    out["view_same_ptr"] = bool(view.data_ptr() == source.data_ptr())
    got = torch.zeros(1024, dtype=torch.int32, device="xpu")
    torch.mul(view, 2, out=got)
    torch.xpu.synchronize()
    out["view_correct"] = bool(torch.equal(got.cpu(), source * 2))

    # The #5403 shape: the source is overwritten at once after the copy; the
    # destination shows which bytes the copy took.
    hold()
    dst = torch.zeros(1024, dtype=torch.int32, device="xpu")
    source.copy_(torch.arange(1024, dtype=torch.int32))
    dst.copy_(source, non_blocking=True)
    source.fill_(7)
    torch.xpu.synchronize()
    out["overwrite_result"] = "original" if int(dst[1].item()) == 1 else "overwritten"
    return out


def census() -> dict[str, object]:
    """The stack the cells ran on: the torch build, the card, the packages."""

    def version(name: str) -> str:
        try:
            return importlib.metadata.version(name)
        except importlib.metadata.PackageNotFoundError:
            return "absent"

    props = torch.xpu.get_device_properties(torch.xpu.current_device())
    return {
        "torch": torch.__version__,
        "git_version": getattr(torch.version, "git_version", "unknown"),
        "driver_version": getattr(props, "driver_version", "unknown"),
        "platform_name": getattr(props, "platform_name", "unknown"),
        "device": str(props),
        "device_count": torch.xpu.device_count(),
        "vllm_xpu_kernels": version("vllm-xpu-kernels"),
        "sycl_rt": version("intel-sycl-rt"),
        "ur_adapter": version("intel-cmplr-lib-ur"),
        "adapter_env": {name: os.environ.get(name, "unset") for name in ADAPTER_ENVS},
    }


def show(value: object) -> str:
    """A fact as the record carries it: a boolean in JSON's spelling."""
    return str(value).lower() if isinstance(value, bool) else str(value)


def main() -> None:
    """Run the cells and the facts; write the record; print one line per cell."""
    args = parse_args()
    if torch.xpu.device_count() == 0:
        raise SystemExit("no XPU device")
    torch.xpu.set_device(args.device)
    view_op = torch.ops._C.get_xpu_view_from_cpu_tensor
    graph_hold = graph_holder(args.holder_nodes)
    eager_hold = eager_holder(args.eager_holder)
    holder = {
        "graph_drain_wall_us": round(drain_wall_us(graph_hold), 1),
        "graph_empty_launch_us": 0.0,
        "eager_drain_wall_us": round(drain_wall_us(eager_hold), 1),
        "eager_empty_launch_us": 0.0,
    }
    for name, hold in (("graph", graph_hold), ("eager", eager_hold)):
        torch.xpu.synchronize()
        t0 = now_us()
        hold()
        holder[f"{name}_empty_launch_us"] = round(now_us() - t0, 1)
        torch.xpu.synchronize()
    cells: dict[str, object] = {}
    for size in args.sizes:
        ops = make_ops(size, view_op)
        for arm in args.arms:
            op = ops[arm]
            hold = eager_hold if arm.endswith("_eager") else graph_hold
            cells.setdefault(arm, {})[str(size)] = time_cell(
                op, hold, args.trials, args.warmup
            )
    record = {
        "schema": 1,
        "census": census(),
        "params": {
            "device": args.device,
            "sizes": list(args.sizes),
            "arms": list(args.arms),
            "trials": args.trials,
            "warmup": args.warmup,
            "holder_nodes": args.holder_nodes,
            "holder_elements": INFLIGHT_ELEMENTS,
            "eager_holder": args.eager_holder,
            "eager_shape": list(EAGER_SHAPE),
        },
        "holder": holder,
        "facts": facts(view_op, graph_hold),
        "cells": cells,
    }
    with open(args.out, "w", newline="\n") as handle:
        json.dump(record, handle, indent=1, sort_keys=True)
        handle.write("\n")
    info = record["census"]
    git = str(info["git_version"])[:12]
    print(
        f"XPU_MEMCPY_PROBE torch={info['torch']} git={git} "
        f"devices={info['device_count']} driver={info['driver_version']}",
        flush=True,
    )
    print(
        f"XPU_MEMCPY_HOLDER graph_drain_us={holder['graph_drain_wall_us']} "
        f"graph_empty_launch_us={holder['graph_empty_launch_us']} "
        f"eager_drain_us={holder['eager_drain_wall_us']}",
        flush=True,
    )
    for arm in args.arms:
        for size in args.sizes:
            cell = cells[arm][str(size)]
            print(
                f"XPU_MEMCPY_PROBE_CELL arm={arm} size={size} "
                f"idle_us={cell['idle_us']['median']} "
                f"busy_us={cell['busy_us']['median']} "
                f"busy_wall_us={cell['busy_wall_us']['median']}",
                flush=True,
            )
    fact = record["facts"]
    fact_line = " ".join(f"{key}={show(fact[key])}" for key in FACT_KEYS)
    print(
        f"XPU_MEMCPY_PROBE_FACT {fact_line} view_make_us={fact['view_make_us']}",
        flush=True,
    )
    print("XPU_MEMCPY_PROBE_DONE", flush=True)


if __name__ == "__main__":
    main()
