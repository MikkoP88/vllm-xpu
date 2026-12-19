# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Measure the two-card allreduce of the image under test.

Run inside the image with `torchrun --nproc-per-node 2`; the build
spike's runner (`tools/vllm-xpu/run_boot_generate.sh`) does. Every rank
fills a bf16 tensor at each size of the ladder, allreduces it through the
xccl process group the way the engine does, and checks the sum against the
exact answer. Rank 0 prints one line per size:

    ALLREDUCE mib=<MiB> sec_per_iter=<seconds> correct=<0 or 1>

No `CCL_*` environment variable is set: upstream's XPU communicator sets
none, and the probe measures the posture the engine runs. A size that
never returns is the runner's bounded-timeout verdict, not a probe exit.

Usage:
    torchrun --nproc-per-node 2 tools/vllm-xpu/allreduce_probe.py

Args:
    --sizes-mib: the ladder, in MiB (default 1 4 16 20 24 32 64 128).
    --iters: timed allreduces per size, after five warmup allreduces.

"""

from __future__ import annotations

import argparse
import importlib.metadata
import os
import time

import torch
import torch.distributed as dist

WARMUP_ITERS = 5
DEFAULT_SIZES_MIB = (1, 4, 16, 20, 24, 32, 64, 128)
BYTES_PER_MIB = 1024 * 1024


def parse_args() -> argparse.Namespace:
    """Parse the ladder and the iteration count."""
    parser = argparse.ArgumentParser(description="Two-card allreduce probe.")
    parser.add_argument(
        "--sizes-mib", type=int, nargs="+", default=list(DEFAULT_SIZES_MIB)
    )
    parser.add_argument("--iters", type=int, default=20)
    return parser.parse_args()


def allreduce_size(
    rank: int, world_size: int, mib: int, iters: int
) -> tuple[float, bool]:
    """Allreduce one bf16 tensor of `mib` MiB and time it.

    Args:
        rank: this process's rank.
        world_size: the process group's size.
        mib: the tensor's size, in MiB.
        iters: timed allreduces after the warmup.

    Returns:
        Seconds per timed allreduce, and whether a fresh allreduce of
        every rank's `rank + 1` summed to the exact expected answer.

    """
    numel = mib * BYTES_PER_MIB // 2
    work = torch.full((numel,), float(rank + 1), dtype=torch.bfloat16, device="xpu")
    for _ in range(WARMUP_ITERS):
        dist.all_reduce(work)
    torch.accelerator.synchronize()
    start = time.perf_counter()
    for _ in range(iters):
        dist.all_reduce(work)
    torch.accelerator.synchronize()
    sec_per_iter = (time.perf_counter() - start) / iters
    work.fill_(float(rank + 1))
    dist.all_reduce(work)
    torch.accelerator.synchronize()
    expected = float(world_size * (world_size + 1) // 2)
    correct = bool(torch.all(work == expected).item())
    return sec_per_iter, correct


def main() -> None:
    """Run the ladder on every rank; rank 0 prints the lines."""
    args = parse_args()
    rank = int(os.environ["RANK"])
    world_size = int(os.environ["WORLD_SIZE"])
    local_rank = os.environ["LOCAL_RANK"]
    accelerator_type = torch.accelerator.current_accelerator().type
    torch.accelerator.set_device_index(torch.device(f"{accelerator_type}:{local_rank}"))
    dist.init_process_group(backend="xccl")
    try:
        oneccl_version = importlib.metadata.version("oneccl")
    except importlib.metadata.PackageNotFoundError:
        oneccl_version = "unknown"
    if rank == 0:
        print(
            f"PROBE torch={torch.__version__} oneccl={oneccl_version} "
            f"world_size={world_size}",
            flush=True,
        )
    for mib in args.sizes_mib:
        sec_per_iter, correct = allreduce_size(rank, world_size, mib, args.iters)
        if rank == 0:
            print(
                f"ALLREDUCE mib={mib} sec_per_iter={sec_per_iter:.6f} "
                f"correct={int(correct)}",
                flush=True,
            )
    dist.barrier()
    dist.destroy_process_group()


if __name__ == "__main__":
    main()
