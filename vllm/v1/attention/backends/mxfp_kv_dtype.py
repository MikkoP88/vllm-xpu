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
`vllm.v1.kv_cache_interface` only): the platform imports it at module
level for the routing constant, and importing `vllm.config` through
the platform module body would re-enter platform resolution
mid-import — in the serve CLI that resolution runs from inside
`vllm.config.cache`'s own import, so a module-body
`register_mxfp_kv_dtypes()` call cannot import `vllm.config.cache`
there (the circular-import ImportError drops the XPU platform from
the resolution walk and the CLI dies at device inference). The
names themselves live in the `CacheDType` Literal and the torch-dtype
mapping lives statically in `STR_DTYPE_TO_TORCH_DTYPE`
(torch_utils.py) — the tag's own form for platform-routed in-tree
dtypes (`turboquant_*`, `mxfp4_mla`) — so validation and the
ModelRunner's raw dtype lookup (`GPUModelRunner.__init__`, which
runs before attention selection) never depend on this call; the
platform calls it at attention routing
(`vllm/platforms/xpu.py`, `get_attn_backend_cls`), after imports
complete in every order and before every handler consumer runs.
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
    """Register the MX KV cache dtypes' handlers (idempotent).

    Runs at attention routing — the platform's `get_attn_backend_cls`
    — in every order after imports complete: the names ride the
    `CacheDType` Literal and the torch-dtype mapping rides
    `STR_DTYPE_TO_TORCH_DTYPE` statically (torch_utils.py — the tag's
    own form for in-tree platform dtypes), so `--help`, `CacheConfig`
    validation, and the ModelRunner's raw dtype lookup never depend on
    this call; only the handler semantics (`KVQuantMode.CUSTOM`) do,
    and the decorator's dict injection mirrors the static entry,
    never replaces it. The idempotency key is the handler store, not
    the name list — the Literal already holds the names, so a
    name-list guard would suppress the handlers entirely.
    """
    from vllm.config.cache import get_kv_cache_dtype_handler, register_kv_cache_dtype

    for handler_cls in (Mxfp8KVCacheDType, Mxfp4KVCacheDType):
        if get_kv_cache_dtype_handler(handler_cls.name) is None:
            register_kv_cache_dtype(handler_cls.name)(handler_cls)
