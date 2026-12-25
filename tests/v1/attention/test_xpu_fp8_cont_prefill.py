# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Unit regression for VLLM_XPU_FP8_CONT_PREFILL (XP-20): the
single-sequence FP8-KV dense-continuation gate and its gather helpers.

The lane's end-to-end proof is the image-B leg pair; these pins hold the
gate's truth table and the prefix-gather math on CPU fixtures.
"""

import pytest
import torch

from vllm.v1.attention.backends.flash_attn import (
    _CONT_MIN_Q_LEN,
    FlashAttentionImpl,
    _descale_for_gather,
    _gather_fp8_prefix,
)
from vllm.v1.kv_cache_interface import KVQuantMode


class _Stub:
    """The impl fields the gate reads."""

    def __init__(self, **kw):
        self.kv_quant_mode = KVQuantMode.FP8_PER_TENSOR
        self.supports_quant_query_input = False
        self.sliding_window = None
        self.sinks = None
        self.alibi_slopes = None
        self.logits_soft_cap = 0.0
        self.dcp_world_size = 1
        self.__dict__.update(kw)


class _Meta:
    """The metadata fields the gate reads."""

    def __init__(self, **kw):
        self.causal = True
        self.mm_prefix_query_range_tensor = None
        self.rswa_prefix_lens = None
        self.query_start_loc = torch.zeros(2, dtype=torch.int32)
        self.max_query_len = _CONT_MIN_Q_LEN
        self.max_seq_len = 2 * _CONT_MIN_Q_LEN
        self.num_actual_tokens = _CONT_MIN_Q_LEN
        self.block_table = torch.zeros(1, 4, dtype=torch.int32)
        self.__dict__.update(kw)


def _patch_capturing(monkeypatch: pytest.MonkeyPatch, capturing: bool) -> None:
    xp = getattr(torch, "xpu", None)
    if xp is None:
        pytest.skip("no torch.xpu frontend on this host")
    monkeypatch.setattr(
        xp, "is_current_stream_capturing", lambda: capturing, raising=False
    )


def test_gate_truth_table(monkeypatch: pytest.MonkeyPatch) -> None:
    _patch_capturing(monkeypatch, False)
    gate = FlashAttentionImpl._is_dense_continuation
    assert gate(_Stub(), _Meta()) is True
    # The first chunk (nothing cached) needs no block table.
    assert gate(_Stub(), _Meta(max_seq_len=_CONT_MIN_Q_LEN, block_table=None)) is True
    # Full-attention windows (-1, -1) stay eligible.
    assert gate(_Stub(sliding_window=(-1, -1)), _Meta()) is True
    exclusions = [
        (_Stub(kv_quant_mode=KVQuantMode.NONE), _Meta()),
        (_Stub(supports_quant_query_input=True), _Meta()),
        (_Stub(), _Meta(causal=False)),
        (_Stub(), _Meta(causal=torch.zeros(1))),
        (_Stub(sliding_window=(128, 0)), _Meta()),
        (_Stub(sinks=torch.zeros(1)), _Meta()),
        (_Stub(alibi_slopes=torch.zeros(1)), _Meta()),
        (_Stub(logits_soft_cap=30.0), _Meta()),
        (_Stub(dcp_world_size=2), _Meta()),
        (_Stub(), _Meta(mm_prefix_query_range_tensor=torch.zeros(1))),
        (_Stub(), _Meta(rswa_prefix_lens=torch.zeros(1))),
        (_Stub(), _Meta(query_start_loc=torch.zeros(3, dtype=torch.int32))),
        # Decode / spec-decode query rows stay on the paged path.
        (_Stub(), _Meta(max_query_len=_CONT_MIN_Q_LEN - 1)),
        # seq_len below q_len is not a continuation.
        (_Stub(), _Meta(max_seq_len=_CONT_MIN_Q_LEN - 1)),
        # Padded batch rows stay on the paged path.
        (_Stub(), _Meta(num_actual_tokens=_CONT_MIN_Q_LEN + 1)),
        # A continuation without a block table falls back.
        (_Stub(), _Meta(block_table=None)),
    ]
    for stub, meta in exclusions:
        assert gate(stub, meta) is False, (stub.__dict__, meta.__dict__)


def test_gate_excluded_under_capture(monkeypatch: pytest.MonkeyPatch) -> None:
    _patch_capturing(monkeypatch, True)
    assert FlashAttentionImpl._is_dense_continuation(_Stub(), _Meta()) is False


def test_descale_rank_law() -> None:
    per_tensor = _descale_for_gather(
        torch.tensor([2.0], dtype=torch.float32), 8, torch.float32
    )
    assert per_tensor.dim() == 0
    buf = torch.ones(5, 8, 4)
    buf.mul_(per_tensor)
    assert torch.all(buf == 2.0)
    per_head = _descale_for_gather(
        torch.tensor([2.0, 3.0], dtype=torch.float32), 2, torch.float32
    )
    assert per_head.shape == (1, 2, 1)
    buf = torch.ones(5, 2, 4)
    buf.mul_(per_head)
    assert torch.all(buf[:, 0, :] == 2.0)
    assert torch.all(buf[:, 1, :] == 3.0)


def test_gather_fp8_prefix_matches_manual_reference() -> None:
    num_pool_rows, hk, block_size, d = 8, 2, 4, 3
    pool = torch.zeros(num_pool_rows, hk, block_size, 2 * d, dtype=torch.uint8)
    vals = torch.arange(1.0, 1.0 + num_pool_rows * hk * block_size * d).reshape(
        num_pool_rows, hk, block_size, d
    )
    k_bytes = vals.to(torch.float8_e4m3fn).view(torch.uint8)
    v_bytes = (vals * 0.5).to(torch.float8_e4m3fn).view(torch.uint8)
    pool[..., :d] = k_bytes
    pool[..., d:] = v_bytes

    block_row = torch.tensor([5, 0, 2], dtype=torch.int32)
    seq_len = 10  # ceil(10 / 4) = 3 blocks
    cached_len = 6
    k_scale = torch.tensor([2.0])
    v_scale = torch.tensor([0.5])

    k_pre, v_pre = _gather_fp8_prefix(
        pool,
        block_row,
        seq_len,
        cached_len,
        hk,
        d,
        k_scale,
        v_scale,
        torch.float32,
    )
    assert k_pre.shape == (cached_len, hk, d)
    assert v_pre.shape == (cached_len, hk, d)

    # The manual reference reads the same stored bytes back: token order
    # is row 5 tokens 0-3, then row 0 tokens 0-3, then row 2 tokens 0-1
    # (cached_len 6 slices the tail). The gather's (flat, hk, d) layout
    # puts heads on dim 1, so each block contributes its (hk, block_size,
    # d) bytes transposed.
    def row_f32(r: int, kind: str) -> torch.Tensor:
        if kind == "k":
            return k_bytes[r].view(torch.float8_e4m3fn).to(torch.float32)
        return v_bytes[r].view(torch.float8_e4m3fn).to(torch.float32)

    exp_k = (
        torch.cat(
            [
                row_f32(5, "k").transpose(0, 1),
                row_f32(0, "k").transpose(0, 1)[:2],
            ]
        )
        * 2.0
    )
    exp_v = (
        torch.cat(
            [
                row_f32(5, "v").transpose(0, 1),
                row_f32(0, "v").transpose(0, 1)[:2],
            ]
        )
        * 0.5
    )
    assert torch.allclose(k_pre, exp_k)
    assert torch.allclose(v_pre, exp_v)
