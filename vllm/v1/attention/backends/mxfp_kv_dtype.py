# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Custom `--kv-cache-dtype` handlers for the MX KV cache formats.

`mxfp8` and `mxfp4` register as custom KV cache dtypes: the names
join the validation list (Pydantic + CLI), the pool dtype is `uint8`
(the MX cache is packed bytes, not a per-element dtype), and the
quant mode is `KVQuantMode.CUSTOM` — the MX attention backend fully
self-manages kernel dispatch (quantize/store, dequant/decode), so no
generic quantized-KV kernel path applies.

This module stays import-light on purpose (torch +
`vllm.v1.kv_cache_interface` only): the platform imports it at
activation time, and importing `vllm.config` through the platform
module body would re-enter platform resolution mid-import —
`register_mxfp_kv_dtypes()` pulls `vllm.config.cache` at call
time instead, and the platform places the call after its classes are
defined.
"""

from __future__ import annotations

import torch

from vllm.v1.kv_cache_interface import KVQuantMode

MXFP_KV_DTYPES = ("mxfp8", "mxfp4")


class Mxfp8KVCacheDType:
    """The MXFP8 (e4m3 elements + E8M0 group scales) KV cache dtype."""

    name: str = "mxfp8"

    def torch_dtype(self) -> torch.dtype:
        return torch.uint8

    def quant_mode(self) -> KVQuantMode:
        return KVQuantMode.CUSTOM


class Mxfp4KVCacheDType:
    """The MXFP4 (e2m1 elements + E8M0 group scales) KV cache dtype."""

    name: str = "mxfp4"

    def torch_dtype(self) -> torch.dtype:
        return torch.uint8

    def quant_mode(self) -> KVQuantMode:
        return KVQuantMode.CUSTOM


def register_mxfp_kv_dtypes() -> None:
    """Register the MX KV cache dtypes (idempotent).

    Runs at platform activation — after `--help` exits and before any
    KV cache tensor is allocated — so the names validate end to end.
    """
    from vllm.config.cache import is_known_kv_cache_dtype, register_kv_cache_dtype

    for handler_cls in (Mxfp8KVCacheDType, Mxfp4KVCacheDType):
        if not is_known_kv_cache_dtype(handler_cls.name):
            register_kv_cache_dtype(handler_cls.name)(handler_cls)
