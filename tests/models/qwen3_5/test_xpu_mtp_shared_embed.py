# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""The VLLM_XPU_MTP_SHARED_EMBED loader filter.

With the knob on, the drafter's own embed_tokens/lm_head checkpoint weights
are unused like every other non-mtp weight: the generic share in
load_eagle_model installs the target's modules (the Qwen4ExpMTP form), so the
own copies are never read. With the knob off, the stock loader keeps them --
the drafter constructs its own byte-copies of the target's embedding and head.
"""

from vllm.models.qwen3_5.xpu.mtp import Qwen3_5MTP


def _drafter() -> Qwen3_5MTP:
    # The filter reads no instance state.
    return object.__new__(Qwen3_5MTP)


def test_filter_off_keeps_own_copy_weights(monkeypatch):
    monkeypatch.delenv("VLLM_XPU_MTP_SHARED_EMBED", raising=False)
    drafter = _drafter()
    # The drafter's own modules load from their mtp.* checkpoint names.
    assert not drafter.is_unused_checkpoint_weight("mtp.fc.weight")
    assert not drafter.is_unused_checkpoint_weight(
        "mtp.layers.0.block_sparse_moe.gate.weight"
    )
    # The own-copy byte-copies arrive under the target-side names.
    assert not drafter.is_unused_checkpoint_weight("language_model.embed_tokens.weight")
    assert not drafter.is_unused_checkpoint_weight("lm_head.weight")


def test_filter_on_drops_own_copy_weights(monkeypatch):
    monkeypatch.setenv("VLLM_XPU_MTP_SHARED_EMBED", "1")
    drafter = _drafter()
    # The drafter's own modules still load.
    assert not drafter.is_unused_checkpoint_weight("mtp.fc.weight")
    assert not drafter.is_unused_checkpoint_weight(
        "mtp.layers.0.block_sparse_moe.gate.weight"
    )
    # The shared-in modules' weights are dropped, as is every other
    # non-mtp weight (the target's layers included).
    assert drafter.is_unused_checkpoint_weight("language_model.embed_tokens.weight")
    assert drafter.is_unused_checkpoint_weight("lm_head.weight")
    assert drafter.is_unused_checkpoint_weight("model.embed_tokens.weight")
    assert drafter.is_unused_checkpoint_weight(
        "model.layers.0.self_attn.qkv_proj.weight"
    )
