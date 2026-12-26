# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""MXFP8/MXFP4 KV-cache slot layout.

Single source of truth for the byte geometry every layer of the MX KV
lane agrees on — the Triton store/decode kernels, the attention
backend's cache-shape integration, and the offline harness. A layout
constant lives here, never duplicated at a call site.

CACHE TENSOR (AoS over the paged layout):

    cache = torch.empty(num_blocks, block_size, Hk, slot_bytes, uint8)

One slot holds ONE (token, head-of-Hk) pair — K block then V block,
each immediately followed by its own E8M0 scale bytes so a block walk
touches contiguous bytes (no separate scale tensor, no gather):

    mxfp8:  [ K e4m3 bytes x D ][ Ks x D/32 ][ V e4m3 bytes x D ][ Vs x D/32 ]
    mxfp4:  [ K e2m1 nibbles D/2 ][ Ks x D/32 ][ V e2m1 nibbles D/2 ][ Vs x D/32 ]

At D=256: mxfp8 = 528 B, mxfp4 = 272 B per (token, head) — vs 1024 B
fp16 KV and 512 B fp8 KV. GQA value heads share nothing here: the
store kernel writes per-Hk-head slots exactly like the kernels
package's sub-byte KV kernels (MQ heads recompute K per group at
decode).

SLOT GEOMETRY:

    slot_bytes(D, fmt)   bytes per (token, head)
"""

from __future__ import annotations

from .quant import GROUP


def slot_bytes(d: int, fmt: str) -> int:
    """Bytes per (token, head) slot; fmt in {"mxfp4", "mxfp8"}.

    Mirrors quant.slot_bytes (kept here so callers can import the
    layout without importing the quant reference).
    """
    n_groups = d // GROUP
    if fmt == "mxfp8":
        return 2 * d + 2 * n_groups
    if fmt == "mxfp4":
        return d + 2 * n_groups
    raise ValueError(f"unknown MX KV format: {fmt}")


def offsets(d: int, fmt: str) -> dict[str, int]:
    """Byte offsets of each block inside one slot."""
    n_groups = d // GROUP
    if fmt == "mxfp8":
        return {"k": 0, "ks": d, "v": d + n_groups, "vs": 2 * d + n_groups}
    if fmt == "mxfp4":
        return {
            "k": 0,
            "ks": d // 2,
            "v": d // 2 + n_groups,
            "vs": d + n_groups,
        }
    raise ValueError(f"unknown MX KV format: {fmt}")
