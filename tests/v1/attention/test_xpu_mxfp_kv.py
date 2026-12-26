# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Unit pins for the MXFP8/MXFP4 KV cache lane (XP-09): slot geometry,
the bit-exact quant reference, the dtype-registration and backend
routing contracts (CPU fixtures), and — on an XPU device — the
store/dequant/decode kernels' byte law against that reference.

The lane's end-to-end proof is the image leg battery; these pins hold
the byte math and the registration truth between legs.
"""

from dataclasses import dataclass

import pytest
import torch

from vllm.config.cache import (
    KV_CACHE_DTYPES,
    get_kv_cache_dtype_handler,
    is_known_kv_cache_dtype,
)
from vllm.utils.torch_utils import STR_DTYPE_TO_TORCH_DTYPE
from vllm.v1.attention.backends.mxfp_attn import (
    MxfpAttentionBackend,
    MxfpConfig,
)
from vllm.v1.attention.backends.mxfp_kv_dtype import (
    MXFP_KV_DTYPES,
    register_mxfp_kv_dtypes,
)
from vllm.v1.attention.ops.mxfp_kv import quant as mxq
from vllm.v1.attention.ops.mxfp_kv.layout import offsets, slot_bytes
from vllm.v1.kv_cache_interface import KVQuantMode, get_kv_quant_mode

pytestmark = pytest.mark.skip_global_cleanup

requires_xpu = pytest.mark.skipif(
    not hasattr(torch, "xpu") or not torch.xpu.is_available(),
    reason="the MX kernel oracles need an XPU device",
)


# --------------------------------------------------------------------- #
# Layout byte math (pure python — the single geometry source)          #
# --------------------------------------------------------------------- #
@pytest.mark.parametrize(
    ("d", "fmt", "expected"),
    [
        (256, "mxfp8", 528),
        (256, "mxfp4", 272),
        (128, "mxfp8", 264),
        (128, "mxfp4", 136),
        (32, "mxfp8", 66),
        (32, "mxfp4", 34),
    ],
)
def test_slot_bytes_geometry(d, fmt, expected):
    assert slot_bytes(d, fmt) == expected


def test_slot_bytes_rejects_unknown_format():
    with pytest.raises(ValueError, match="unknown MX KV format"):
        slot_bytes(256, "not-a-format")


@pytest.mark.parametrize("d", [32, 128, 256])
@pytest.mark.parametrize("fmt", ["mxfp8", "mxfp4"])
def test_offsets_partition_the_slot(d, fmt):
    """`[K][Ks][V][Vs]` must tile the slot exactly (contiguous walk law):
    each half is `[payload][scales]`, K first then V, no padding."""
    off = offsets(d, fmt)
    elem = d // (2 if fmt == "mxfp4" else 1)
    scales = d // mxq.GROUP
    assert off["k"] == 0
    assert off["ks"] == elem
    assert off["v"] == elem + scales
    assert off["vs"] == 2 * elem + scales
    assert off["vs"] + scales == slot_bytes(d, fmt)


# --------------------------------------------------------------------- #
# MxfpConfig: the engine-side geometry + the TQ-compat surface          #
# --------------------------------------------------------------------- #
def test_mxfp_config_geometry():
    for fmt, slot in (("mxfp8", 528), ("mxfp4", 272)):
        cfg = MxfpConfig.from_cache_dtype(fmt, 256)
        assert cfg.slot_size == slot
        # Both MX formats are even at every legal D — alignment is a
        # no-op, effective_head_size = slot // 2 stays integral.
        assert cfg.slot_size_aligned == slot
        assert cfg.key_packed_size + cfg.value_packed_size == slot


def test_mxfp_config_rejects_unknown_dtype():
    with pytest.raises(ValueError, match="Unknown MX kv-cache dtype"):
        MxfpConfig.from_cache_dtype("mxk8v4", 256)
    with pytest.raises(ValueError, match="Unknown MX kv-cache dtype"):
        MxfpConfig.from_cache_dtype("fp8", 256)


def test_mxfp_config_tq_compat_surface():
    """Honest MX answers for every name an inherited TQ path may read."""
    fp8 = MxfpConfig.from_cache_dtype("mxfp8", 256)
    assert fp8.key_fp8 is True
    assert fp8.key_mse_bits == 8
    assert fp8.effective_value_quant_bits == 8
    fp4 = MxfpConfig.from_cache_dtype("mxfp4", 256)
    assert fp4.key_fp8 is False
    assert fp4.key_mse_bits == 4
    assert fp4.effective_value_quant_bits == 4
    for cfg in (fp8, fp4):
        assert cfg.norm_correction is False
        assert cfg.n_centroids == 1
        assert cfg.centroid_bits == 1


# --------------------------------------------------------------------- #
# The quant reference: bit-exact pins + the reconstruction-noise law    #
# --------------------------------------------------------------------- #
def _packed(x: torch.Tensor, fmt: str) -> torch.Tensor:
    """One `[payload][scales]` half-slot — decode_kv's input contract
    (each half carries its own E8M0 scale bytes; the reference reads
    them at the payload boundary, quant.py:128/:141)."""
    payload, code = mxq.encode_mxfp8(x) if fmt == "mxfp8" else mxq.encode_mxfp4(x)
    return torch.cat([payload, code], dim=-1)


@pytest.mark.parametrize("fmt", ["mxfp8", "mxfp4"])
def test_quant_reference_exact_round_trip(fmt):
    """Power-of-two-constant rows are exactly representable: the E8M0
    ceil law puts q on the element grid with zero rounding error, and
    the zero row encodes amax==0 as code 0."""
    d = 64
    for const in (1.0, 0.5, 2.0):
        x = torch.full((3, 2, d), const)
        pack = _packed(x, fmt)
        rec_k, rec_v = mxq.decode_kv(pack, pack, fmt, d)
        assert torch.equal(rec_k, x)
        assert torch.equal(rec_v, x)
    zeros = torch.zeros(2, 1, d)
    payload, z_code = (
        mxq.encode_mxfp8(zeros) if fmt == "mxfp8" else mxq.encode_mxfp4(zeros)
    )
    assert (z_code == 0).all()
    pack = torch.cat([payload, z_code], dim=-1)
    rec_k, rec_v = mxq.decode_kv(pack, pack, fmt, d)
    assert torch.equal(rec_k, zeros)
    assert torch.equal(rec_v, zeros)


@pytest.mark.parametrize("fmt", ["mxfp8", "mxfp4"])
def test_quant_reference_noise_bound(fmt):
    """Random rows reconstruct within the element-format's noise budget:
    e4m3 RN <= 2^-4 relative, e2m1 RN <= 20% relative at the grid
    midpoints. A decode that disagrees with its own encoder blows these
    to O(1)."""
    torch.manual_seed(9)
    d = 64
    x = torch.randn(4, 3, d)
    pack = _packed(x, fmt)
    rec_k, _ = mxq.decode_kv(pack, pack, fmt, d)
    rel = (rec_k - x).norm() / x.norm()
    assert rel < (0.1 if fmt == "mxfp8" else 0.35), f"rel L2 = {rel}"


def test_e8m0_scale_codes_clamp():
    """Codes live in [0, 254] — 255 is the E8M0 NaN. An inf row rides
    the top rail for both formats; finite fp32-max never does:
    ceil(log2(fp32max/EMAX)) is 120 at e4m3's EMAX 448 and 126 at
    e2m1's EMAX 6, so the larger EMAX leaves more headroom below
    the rail."""
    torch.manual_seed(11)
    tiny = torch.randn(4, 64) * 10.0 ** torch.arange(-20, -16).reshape(4, 1)
    huge = torch.full((1, 64), torch.finfo(torch.float32).max)
    inf_row = torch.full((1, 64), float("inf"))
    for fmt in ("mxfp8", "mxfp4"):
        code, _ = mxq.e8m0_scales(torch.cat([tiny, huge, inf_row]), fmt)
        assert code.dtype == torch.uint8
        assert int(code[-1].max()) == 254  # the NaN rail, never 255
        assert int(code[:4].max()) < 254
    code8, _ = mxq.e8m0_scales(huge, "mxfp8")
    code4, _ = mxq.e8m0_scales(huge, "mxfp4")
    assert int(code8.max()) == 247  # 127 + 120: e4m3's EMAX 448 leaves headroom
    assert int(code4.max()) == 253  # 127 + 126: e2m1's EMAX 6 leaves one code


# --------------------------------------------------------------------- #
# Registration + backend routing contracts                               #
# --------------------------------------------------------------------- #
def test_register_mxfp_kv_dtypes_contract():
    register_mxfp_kv_dtypes()
    for name in MXFP_KV_DTYPES:
        assert is_known_kv_cache_dtype(name) is True
        assert STR_DTYPE_TO_TORCH_DTYPE[name] == torch.uint8
        handler = get_kv_cache_dtype_handler(name)
        assert handler is not None
        assert handler.torch_dtype() == torch.uint8
        assert handler.quant_mode() == KVQuantMode.CUSTOM
        assert get_kv_quant_mode(name) == KVQuantMode.CUSTOM
    # The is_known guard keeps the registry append idempotent.
    register_mxfp_kv_dtypes()
    for name in MXFP_KV_DTYPES:
        assert KV_CACHE_DTYPES.count(name) == 1


def test_backend_dtype_truth_table():
    assert MxfpAttentionBackend.supported_kv_cache_dtypes == [
        "mxfp8",
        "mxfp4",
    ]
    # The predicate reads the ClassVar — the two can never diverge.
    assert MxfpAttentionBackend.supports_kv_cache_dtype(None) is False
    assert MxfpAttentionBackend.supports_kv_cache_dtype("mxfp8") is True
    assert MxfpAttentionBackend.supports_kv_cache_dtype("mxfp4") is True
    assert MxfpAttentionBackend.supports_kv_cache_dtype("fp8") is False
    assert MxfpAttentionBackend.supports_kv_cache_dtype("turboquant_k8v4") is False


@dataclass
class _SpecStub:
    head_size: int
    state_content_bytes: int | None = None


def test_customize_spec_stamps_slot_geometry():
    """A stamped backend maps the active dtype to its aligned slot bytes."""
    for fmt, slot in (("mxfp8", 528), ("mxfp4", 272)):
        MxfpAttentionBackend.active_kv_dtype = fmt
        try:
            spec = MxfpAttentionBackend.customize_spec(_SpecStub(head_size=256))
            assert spec.state_content_bytes == slot
        finally:
            MxfpAttentionBackend.active_kv_dtype = None
    # Unstamped routing is a hard error — the platform must stamp first.
    with pytest.raises(RuntimeError, match="active_kv_dtype"):
        MxfpAttentionBackend.customize_spec(_SpecStub(head_size=256))


def test_customize_spec_respects_preset_bytes():
    """A spec already carrying state_content_bytes passes through."""
    spec = _SpecStub(head_size=256, state_content_bytes=1234)
    MxfpAttentionBackend.active_kv_dtype = "mxfp8"
    try:
        out = MxfpAttentionBackend.customize_spec(spec)
        assert out is spec and out.state_content_bytes == 1234
    finally:
        MxfpAttentionBackend.active_kv_dtype = None


# --------------------------------------------------------------------- #
# XPU kernel oracles: the kernels must reproduce the reference bytes    #
# --------------------------------------------------------------------- #
@requires_xpu
@pytest.mark.parametrize("fmt", ["mxfp8", "mxfp4"])
def test_store_kernel_bytes_match_reference(fmt):
    """mx_store must write byte-identical slots to the quant reference:
    the bit-exactness law every decode kernel relies on."""
    from vllm.v1.attention.ops.mxfp_kv.store import mx_store

    torch.manual_seed(21)
    dev = torch.device("xpu")
    d, hk, n = 256, 2, 48
    block_size = 64
    k = torch.randn(n, hk, d, device=dev)
    v = torch.randn(n, hk, d, device=dev)
    cache = torch.zeros(
        2, block_size, hk, slot_bytes(d, fmt), dtype=torch.uint8, device=dev
    )
    slots = torch.arange(n, dtype=torch.int32, device=dev)
    tok_block = torch.div(slots, block_size, rounding_mode="floor")
    tok_pos = slots - tok_block * block_size
    stored = mx_store(k, v, cache, tok_block, tok_pos)
    assert stored == fmt  # format discovered from the slot width
    cache_c = cache.cpu()

    k_payload, k_code = (
        mxq.encode_mxfp8(k.cpu()) if fmt == "mxfp8" else mxq.encode_mxfp4(k.cpu())
    )
    v_payload, v_code = (
        mxq.encode_mxfp8(v.cpu()) if fmt == "mxfp8" else mxq.encode_mxfp4(v.cpu())
    )
    off = offsets(d, fmt)
    elem = d // (2 if fmt == "mxfp4" else 1)
    scales = d // mxq.GROUP
    for h in range(hk):
        row = cache_c[0, :n, h, :]
        assert torch.equal(row[:, :elem], k_payload[:n, h])
        assert torch.equal(row[:, off["ks"] : off["ks"] + scales], k_code[:n, h])
        assert torch.equal(row[:, off["v"] : off["v"] + elem], v_payload[:n, h])
        assert torch.equal(row[:, off["vs"] : off["vs"] + scales], v_code[:n, h])


@requires_xpu
@pytest.mark.parametrize("fmt", ["mxfp8", "mxfp4"])
def test_dequant_kernel_matches_reference(fmt):
    """mx_dequant_cache reproduces the reference decode of the same
    bytes on every (token, head) it dequantizes."""
    from vllm.v1.attention.ops.mxfp_kv.dequant import mx_dequant_cache
    from vllm.v1.attention.ops.mxfp_kv.store import mx_store

    torch.manual_seed(23)
    dev = torch.device("xpu")
    d, hk, n = 256, 2, 40
    block_size = 64
    k = torch.randn(n, hk, d, device=dev)
    v = torch.randn(n, hk, d, device=dev)
    cache = torch.zeros(
        1, block_size, hk, slot_bytes(d, fmt), dtype=torch.uint8, device=dev
    )
    slots = torch.arange(n, dtype=torch.int32, device=dev)
    tok_block = torch.div(slots, block_size, rounding_mode="floor")
    tok_pos = slots - tok_block * block_size
    mx_store(k, v, cache, tok_block, tok_pos)

    alloc = (n + block_size - 1) // block_size * block_size
    k_buf = torch.zeros(1, hk, alloc, d, dtype=torch.float16, device=dev)
    v_buf = torch.zeros(1, hk, alloc, d, dtype=torch.float16, device=dev)
    bt = torch.zeros(1, 1, dtype=torch.int32, device=dev)
    deq = mx_dequant_cache(cache, bt, k_buf, v_buf, n)
    assert deq == fmt

    k_pack = _packed(k.cpu(), fmt)
    v_pack = _packed(v.cpu(), fmt)
    ref_k, ref_v = mxq.decode_kv(k_pack, v_pack, fmt, d)
    got_k = k_buf[0, :, :n, :].transpose(0, 1).float().cpu()
    got_v = v_buf[0, :, :n, :].transpose(0, 1).float().cpu()
    # fp16 buffers: the reference is fp32 — tolerance is the fp16 face.
    assert torch.allclose(got_k, ref_k, rtol=2e-3, atol=2e-3)
    assert torch.allclose(got_v, ref_v, rtol=2e-3, atol=2e-3)


@requires_xpu
@pytest.mark.parametrize("fmt", ["mxfp8", "mxfp4"])
def test_decode_kernel_matches_reference(fmt):
    """mx_decode (the v2 split lane) reproduces the float64 reference
    softmax over the same dequantized bytes for every head — GQA via
    the kernel's own consecutive-group law (hq // (Hq // Hk))."""
    from vllm.v1.attention.ops.mxfp_kv.decode import mx_decode
    from vllm.v1.attention.ops.mxfp_kv.store import mx_store

    torch.manual_seed(27)
    dev = torch.device("xpu")
    d, hk, n = 256, 2, 48
    hq = 4
    block_size = 64
    k = torch.randn(n, hk, d, device=dev)
    v = torch.randn(n, hk, d, device=dev)
    q = torch.randn(1, hq, d, device=dev)
    scale = d**-0.5
    cache = torch.zeros(
        1, block_size, hk, slot_bytes(d, fmt), dtype=torch.uint8, device=dev
    )
    slots = torch.arange(n, dtype=torch.int32, device=dev)
    tok_block = torch.div(slots, block_size, rounding_mode="floor")
    tok_pos = slots - tok_block * block_size
    mx_store(k, v, cache, tok_block, tok_pos)

    bt = torch.zeros(1, 1, dtype=torch.int32, device=dev)
    seq_lens = torch.tensor([n], dtype=torch.int32, device=dev)
    out = mx_decode(q, cache, bt, seq_lens, scale).cpu()

    k_pack = _packed(k.cpu(), fmt)
    v_pack = _packed(v.cpu(), fmt)
    ref_k, ref_v = mxq.decode_kv(k_pack, v_pack, fmt, d)
    ref_k, ref_v = ref_k.double(), ref_v.double()
    qd = q.cpu().double()
    for h in range(hq):
        kvh = h // (hq // hk)
        scores = qd[0, h] @ ref_k[:n, kvh].T * scale
        attn = torch.softmax(scores, dim=-1)
        ref = attn @ ref_v[:n, kvh]
        assert torch.allclose(out[0, h].double(), ref, rtol=1e-3, atol=1e-4), (
            f"head {h}: max abs {float((out[0, h].double() - ref).abs().max())}"
        )
