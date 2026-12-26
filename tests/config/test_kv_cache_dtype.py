# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Tests for the extensible --kv-cache-dtype registry.

Run `pytest tests/config/test_kv_cache_dtype.py`.
"""

import logging
from pathlib import Path
from typing import get_args

import pytest
import regex as re
import torch

from vllm.config.cache import (
    KV_CACHE_DTYPES,
    CacheConfig,
    CacheDType,
    get_kv_cache_dtype_handler,
    is_known_kv_cache_dtype,
    register_kv_cache_dtype,
)
from vllm.utils.torch_utils import (
    STR_DTYPE_TO_TORCH_DTYPE,
)
from vllm.v1.attention.backends.mxfp_kv_dtype import (
    MXFP_KV_DTYPES,
    register_mxfp_kv_dtypes,
)
from vllm.v1.kv_cache_interface import (
    KVQuantMode,
    get_kv_quant_mode,
    is_quantized_kv_cache,
    kv_cache_uses_per_token_head_scales,
)

pytestmark = pytest.mark.skip_global_cleanup


@register_kv_cache_dtype("test-c8")
class TestC8Handler:
    """Backend-managed custom dtype used by the tests below."""

    name = "test-c8"

    def torch_dtype(self):
        return torch.int8

    def quant_mode(self):
        return KVQuantMode.CUSTOM


@register_kv_cache_dtype("test-ith")
class TestIthHandler:
    """Custom dtype reusing the INT8 per-token-head kernel path."""

    name = "test-ith"

    def torch_dtype(self):
        return torch.int8

    def quant_mode(self):
        return KVQuantMode.INT8_PER_TOKEN_HEAD


def test_register_kv_cache_dtype():
    """Registration appends to the mutable lists and injects the dtype."""
    assert "test-c8" in KV_CACHE_DTYPES
    assert STR_DTYPE_TO_TORCH_DTYPE["test-c8"] == torch.int8

    handler = get_kv_cache_dtype_handler("test-c8")
    assert handler is not None
    assert handler.quant_mode() == KVQuantMode.CUSTOM

    assert is_known_kv_cache_dtype("test-c8") is True
    assert is_known_kv_cache_dtype("auto") is True
    assert is_known_kv_cache_dtype("definitely-not-a-dtype") is False

    # Upstream dtypes have no handler and keep their existing mapping.
    assert get_kv_cache_dtype_handler("fp8") is None
    assert get_kv_quant_mode("fp8") == KVQuantMode.FP8_PER_TENSOR
    assert get_kv_quant_mode("test-c8") == KVQuantMode.CUSTOM


def test_merged_quantized_helpers():
    """The shared helpers answer for custom dtypes via their handlers."""
    assert is_quantized_kv_cache("test-c8") is True
    assert kv_cache_uses_per_token_head_scales("test-c8") is False

    assert is_quantized_kv_cache("test-ith") is True
    assert kv_cache_uses_per_token_head_scales("test-ith") is True

    # String fallback for upstream dtypes is unchanged.
    assert is_quantized_kv_cache("fp8_e4m3") is True
    assert is_quantized_kv_cache("float16") is False
    assert kv_cache_uses_per_token_head_scales("int4_per_token_head") is True


def test_re_register_kv_cache_dtype_warns(caplog_vllm):
    """Re-registering an existing dtype warns and overwrites."""
    with caplog_vllm.at_level(logging.WARNING, logger="vllm"):
        register_kv_cache_dtype("test-c8")(TestC8Handler)

    assert any(
        "The kv-cache-dtype 'test-c8' already exists" in message
        for message in caplog_vllm.messages
    )


def test_cache_config_accepts_custom_dtype():
    """Custom dtypes pass Pydantic validation; unknown names fail fast."""
    cache_config = CacheConfig(cache_dtype="test-c8")
    assert cache_config.cache_dtype == "test-c8"

    with pytest.raises(ValueError, match="Invalid kv_cache_dtype: 'not-a-dtype'"):
        CacheConfig(cache_dtype="not-a-dtype")


@pytest.mark.parametrize(
    ("recipe", "full_attention_dtype"),
    [("nvfp4_swa_fp8", "nvfp4"), ("nvfp4_4over6_swa_fp8", "nvfp4_4over6")],
)
def test_cache_config_expands_kv_cache_dtype_recipe(recipe, full_attention_dtype):
    """A recipe splits into full-attention and sliding-window dtypes, and
    leaves layer-index skip layers alone."""
    cache_config = CacheConfig(cache_dtype=recipe, kv_cache_dtype_skip_layers=["0"])
    assert cache_config.cache_dtype == full_attention_dtype
    assert cache_config.sliding_window_cache_dtype == "fp8"
    assert cache_config.kv_cache_dtype_skip_layers == ["0"]


def test_kv_cache_dtype_recipe_rejects_sliding_window_skip_layers():
    """The recipe already sets the sliding-window dtype."""
    with pytest.raises(ValueError, match="cannot be combined"):
        CacheConfig(
            cache_dtype="nvfp4_swa_fp8",
            kv_cache_dtype_skip_layers=["sliding_window"],
        )


def test_sliding_window_cache_dtype_is_only_set_by_recipes():
    assert CacheConfig(cache_dtype="nvfp4").sliding_window_cache_dtype is None
    with pytest.raises(ValueError, match="sliding_window_cache_dtype"):
        CacheConfig(sliding_window_cache_dtype="fp8")  # type: ignore[call-arg]


def test_backend_sentinel_properties():
    """CUSTOM reads as quantized but matches no generic kernel mode."""
    mode = KVQuantMode.CUSTOM
    assert mode != KVQuantMode.NONE
    assert mode.is_per_token_head is False
    assert mode.is_nvfp4 is False
    assert mode.is_octave is False


def test_no_snapshot_of_shared_dtype_registry():
    """The registration-time-mutable registries must never be snapshotted.

    Snapshots (dict(...), .copy(), list(.keys()), etc.) would silently miss
    dtypes registered later by platform backends.
    """
    vllm_root = Path(__file__).resolve().parents[2] / "vllm"
    patterns = [
        re.compile(r"dict\(\s*STR_DTYPE_TO_TORCH_DTYPE\s*\)"),
        re.compile(r"STR_DTYPE_TO_TORCH_DTYPE\.copy\(\)"),
        re.compile(r"list\(\s*STR_DTYPE_TO_TORCH_DTYPE"),
        re.compile(r"tuple\(\s*STR_DTYPE_TO_TORCH_DTYPE"),
        re.compile(r"STR_DTYPE_TO_TORCH_DTYPE\.keys\(\)"),
        re.compile(r"list\(\s*KV_CACHE_DTYPES"),
        re.compile(r"tuple\(\s*KV_CACHE_DTYPES"),
    ]
    offenders: dict[str, list[str]] = {}
    for path in vllm_root.rglob("*.py"):
        text = path.read_text()
        for pattern in patterns:
            if pattern.search(text):
                offenders.setdefault(pattern.pattern, []).append(str(path))
    assert not offenders, f"Shared dtype registry snapshots found: {offenders}"


def test_mxfp_names_are_literal_entries():
    """The MX names validate with no registration, in any import order.

    The serve CLI resolves the platform from inside vllm.config.cache's
    own import, so a platform-module-body registration cannot reach
    vllm.config there (the circular-import ImportError drops the XPU
    platform from the resolution walk) — the names must ride the
    CacheDType Literal, the tag's own form for platform-routed in-tree
    dtypes. See vllm/platforms/xpu.py for the routing-time handler
    registration.
    """
    literal_args = get_args(CacheDType)
    for name in MXFP_KV_DTYPES:
        assert name in literal_args
        assert is_known_kv_cache_dtype(name) is True
        assert KV_CACHE_DTYPES.count(name) == 1


def test_mxfp_torch_dtypes_are_static_entries():
    """The MX torch-dtype mapping is static, with no registration.

    GPUModelRunner.__init__ reads STR_DTYPE_TO_TORCH_DTYPE raw on the
    quantized-cache branch, before attention selection runs — a boot
    with only the routing-time registration died there (KeyError:
    'mxfp8' in both workers). The tag's own form for in-tree platform
    dtypes is a static entry here (every turboquant_*/octave_* name);
    the decorator's injection mirrors the value, never replaces it.
    """
    for name in MXFP_KV_DTYPES:
        assert STR_DTYPE_TO_TORCH_DTYPE[name] == torch.uint8

    # The handler agrees with the static entry after registration: the
    # decorator's dict injection stays an idempotent mirror.
    register_mxfp_kv_dtypes()
    for name in MXFP_KV_DTYPES:
        handler = get_kv_cache_dtype_handler(name)
        assert handler is not None
        assert handler.torch_dtype() == STR_DTYPE_TO_TORCH_DTYPE[name]


def test_mxfp_kv_dtype_registration():
    """The MX lane registers mxfp8/mxfp4 as uint8 CUSTOM dtypes."""
    register_mxfp_kv_dtypes()
    for name in MXFP_KV_DTYPES:
        assert name in KV_CACHE_DTYPES
        # The Literal holds the name; the decorator warns instead of
        # appending, and the handler-store guard makes re-runs no-ops.
        assert KV_CACHE_DTYPES.count(name) == 1
        assert STR_DTYPE_TO_TORCH_DTYPE[name] == torch.uint8
        handler = get_kv_cache_dtype_handler(name)
        assert handler is not None
        assert handler.torch_dtype() == torch.uint8
        assert handler.quant_mode() == KVQuantMode.CUSTOM
        assert is_known_kv_cache_dtype(name) is True
        assert get_kv_quant_mode(name) == KVQuantMode.CUSTOM


def test_cache_config_accepts_mxfp_kv_dtypes():
    """Both MX names validate end to end as --kv-cache-dtype values."""
    register_mxfp_kv_dtypes()
    for name in MXFP_KV_DTYPES:
        cache_config = CacheConfig(cache_dtype=name)
        assert cache_config.cache_dtype == name
