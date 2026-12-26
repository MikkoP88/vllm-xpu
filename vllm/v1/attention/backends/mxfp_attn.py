# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""MXFP4/MXFP8 KV-cache attention backend.

`--kv-cache-dtype {mxfp8, mxfp4}` routes here through the XPU
platform's attention-backend selection, which stamps
`MxfpAttentionBackend.active_kv_dtype` at selection time — the one
process-wide format selector (spec customization needs the format
before any spec carries it).

DESIGN: subclass, don't fork. `MxfpAttentionBackend` /
`MxfpAttentionImpl` extend the in-tree TurboQuant pair so the whole
TQ plumbing rides along — uint8 paged allocation via
`customize_spec`'s `state_content_bytes`, page-size unification,
`TurboQuantMetadata` (slot_mapping/block_table/reorder), XPU-graph
capture — with MX kernels at the four override points:

- slot geometry: `MxfpConfig` maps the dtype to the MX byte math
  (mxfp8 528 B, mxfp4 272 B per head-position slot at D=256) — no
  Hadamard, no centroids, no per-row scale+zero: E8M0 group scales at
  1 B / 32 elements.
- store: `mx_store` — fused quantize+pack+scatter.
- decode: `mx_decode` / `mx_decode_rows_dot` — paged flash decode
  with inline MX dequant.
- continuation prefill: `mx_dequant_cache` — bulk dequant of the
  cached prefix, then flash-attn (no inverse rotation: MX quantizes in
  the native space).

FORMAT DISCOVERY LAW: every kernel infers the format from the cache
slot width (the layout module's byte math), so an `MxfpConfig`
mismatch against the actually-allocated cache is impossible by
construction.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, replace
from typing import Any, ClassVar

import torch
import torch.nn.functional as F

from vllm.logger import init_logger
from vllm.v1.attention.backend import AttentionType
from vllm.v1.attention.backends import turboquant_attn as _tq
from vllm.v1.attention.backends.mxfp_kv_dtype import MXFP_KV_DTYPES
from vllm.v1.attention.backends.turboquant_attn import (
    TurboQuantAttentionBackend,
    TurboQuantAttentionImpl,
    TurboQuantMetadata,
    TurboQuantMetadataBuilder,
)
from vllm.v1.attention.ops.mxfp_kv.decode import mx_decode, mx_decode_rows_dot
from vllm.v1.attention.ops.mxfp_kv.dequant import mx_dequant_cache
from vllm.v1.attention.ops.mxfp_kv.layout import slot_bytes
from vllm.v1.attention.ops.mxfp_kv.store import mx_store
from vllm.v1.kv_cache_interface import AttentionSpec
from vllm.v1.worker.workspace import current_workspace_manager

logger = init_logger(__name__)

# Element-class analogue presets used ONLY to run the parent __init__
# (which builds a TurboQuantConfig): same packed-uint8 geometry family,
# never read by an MX code path after the swap in __init__.
MX_TQ_INIT_ALIAS = {
    "mxfp8": "turboquant_k8v4",
    "mxfp4": "turboquant_4bit_nc",
}

# Split-row continuation law: verify rows dispatch as ONE batched
# decode per step (see _split_verify_decode); larger continuation
# chunks take the synthetic-decode or bulk-dequant lanes below.
_SPLIT_MAX_Q = 8
_CONTINUATION_DECODE_THRESHOLD = 128

# Pinned verify-decoder dispatch: mxfp8 rides the row-grouped dot
# kernel; mxfp4 is G-adaptive — the batched per-row kernel grid wins
# below the concurrency knee, the dot kernel at/above it. The knee is
# the split-batch request count at plan-build time (a host-known shape,
# so the plan cache freezes the choice per shape — capture-lawful).
_V5_G_MIN = 8
# Verify row count per group for the row-grouped dot kernel (spec
# decode k=3 -> q_len = k+1 = 4 rows per request).
_R_TILE = 4

# One engagement marker per (fmt, decoder) per process — the serve log
# line an MX lane validation cites.
_DECODER_LOGGED: set[tuple[str, str]] = set()


@dataclass(frozen=True)
class MxfpConfig:
    """Slot geometry for one MX kv-cache dtype — the MX analogue of
    TurboQuantConfig (all byte math delegates to the layout module, the
    single source of truth)."""

    fmt: str
    head_dim: int

    @staticmethod
    def from_cache_dtype(cache_dtype: str, head_dim: int) -> MxfpConfig:
        if cache_dtype not in MXFP_KV_DTYPES:
            raise ValueError(
                f"Unknown MX kv-cache dtype: {cache_dtype!r}. Valid: {MXFP_KV_DTYPES}"
            )
        return MxfpConfig(fmt=cache_dtype, head_dim=head_dim)

    @property
    def slot_size(self) -> int:
        return slot_bytes(self.head_dim, self.fmt)

    @property
    def slot_size_aligned(self) -> int:
        # Even slots keep effective_head_size = slot // 2 integral (the
        # TQ law); both MX formats are even at every legal D.
        s = self.slot_size
        return s + (s % 2)

    # ---- TQ-compat surface (inherited paths may read these; honest MX
    # geometry, never semantically used on an MX code path) ----
    @property
    def key_fp8(self) -> bool:
        return self.fmt == "mxfp8"

    @property
    def key_mse_bits(self) -> int:
        return 8 if self.fmt == "mxfp8" else 4

    @property
    def effective_value_quant_bits(self) -> int:
        return 4 if self.fmt == "mxfp4" else 8

    @property
    def norm_correction(self) -> bool:
        return False

    @property
    def key_packed_size(self) -> int:
        return self.slot_size // 2

    @property
    def value_packed_size(self) -> int:
        return self.slot_size - self.slot_size // 2

    @property
    def n_centroids(self) -> int:
        return 1

    @property
    def centroid_bits(self) -> int:
        return 1


class MxfpAttentionBackend(TurboQuantAttentionBackend):
    """MX KV cache backend: TQ plumbing, MX kernels and slot geometry."""

    # Stamped by the platform's attention-backend selection before
    # routing (process-wide one-format law: the spec layer carries no
    # dtype string, so the resolved backend class is the format
    # authority).
    active_kv_dtype: ClassVar[str | None] = None

    supported_kv_cache_dtypes: ClassVar[list[str]] = [*MXFP_KV_DTYPES]

    @classmethod
    def customize_spec(cls, spec: AttentionSpec) -> AttentionSpec:
        """MX packs K+V (plus E8M0 scale groups) into one slot per head."""
        if spec.state_content_bytes is not None:
            return spec
        if cls.active_kv_dtype is None:
            raise RuntimeError(
                "MxfpAttentionBackend.customize_spec called before the "
                "platform stamped active_kv_dtype at routing time."
            )
        mx = MxfpConfig.from_cache_dtype(cls.active_kv_dtype, spec.head_size)
        return replace(spec, state_content_bytes=mx.slot_size_aligned)

    @staticmethod
    def get_name() -> str:
        return "MXFP_ATTN"

    @staticmethod
    def get_impl_cls() -> type[MxfpAttentionImpl]:
        return MxfpAttentionImpl

    @staticmethod
    def get_builder_cls() -> type[TurboQuantMetadataBuilder]:
        # The parent builder as-is: reorder threshold 1 with
        # spec-as-decode unsupported is in-tree at the base tag, so
        # verify batches stay prefill-shaped — the capture law the
        # split-row path below is built against.
        return TurboQuantMetadataBuilder

    @classmethod
    def supports_kv_cache_dtype(cls, kv_cache_dtype: str | None) -> bool:
        if kv_cache_dtype is None:
            return False
        # Read the ClassVar so this predicate and the declaration above
        # can never diverge.
        return kv_cache_dtype in cls.supported_kv_cache_dtypes


class MxfpAttentionImpl(TurboQuantAttentionImpl):
    """MX attention implementation: TQ dispatch, MX kernels.

    Inherited unchanged: `forward` (the prefill/decode/mixed
    dispatcher), `do_kv_cache_update` (calls `_store_kv`),
    `_flash_attn_varlen`, the FlyDSL-off SoA stubs.
    """

    def __init__(
        self,
        num_heads: int,
        head_size: int,
        scale: float,
        num_kv_heads: int | None = None,
        alibi_slopes: list[float] | None = None,
        sliding_window: int | None = None,
        kv_cache_dtype: str = "auto",
        logits_soft_cap: float | None = None,
        attn_type: str = AttentionType.DECODER,
        kv_sharing_target_layer_name: str | None = None,
        **kwargs,
    ):
        if kv_cache_dtype not in MXFP_KV_DTYPES:
            raise ValueError(
                f"MxfpAttentionImpl requires an MX dtype, got {kv_cache_dtype!r}"
            )
        if sliding_window:
            # The MX decode lanes carry no window surface — a windowed
            # impl would attend the full context at ctx > W. Refuse at
            # init (boot-loud), never at the first decode.
            raise ValueError(
                "MxfpAttentionImpl with sliding_window="
                f"{sliding_window}: the MX decode lanes carry no window "
                "surface and would attend the full context at ctx > W — "
                "refusing rather than serving window-blind"
            )
        # Parent init on the element-class analogue preset builds every
        # piece of inherited plumbing (fa detection, split constants,
        # config caches); the format-bearing state swaps to MxfpConfig
        # right after. The alias never reaches an MX code path.
        super().__init__(
            num_heads=num_heads,
            head_size=head_size,
            scale=scale,
            num_kv_heads=num_kv_heads,
            alibi_slopes=alibi_slopes,
            sliding_window=sliding_window,
            kv_cache_dtype=MX_TQ_INIT_ALIAS[kv_cache_dtype],
            logits_soft_cap=logits_soft_cap,
            attn_type=attn_type,
            kv_sharing_target_layer_name=kv_sharing_target_layer_name,
            **kwargs,
        )
        self.kv_cache_dtype = kv_cache_dtype
        self.mx_config = MxfpConfig.from_cache_dtype(kv_cache_dtype, head_size)
        # Post-swap state: inherited paths that still read tq_config or
        # the packed-size attrs see honest MX geometry via the compat
        # surface.
        self.tq_config = self.mx_config
        self._mse_bytes = self.mx_config.key_packed_size
        self._val_data_bytes = self.mx_config.value_packed_size
        # The compat surface above: a future inherited TQ read of the
        # centroid count must see MX geometry (1), never the parent's
        # TQ value.
        self._n_centroids = 1  # unref: ignore[unused-attribute]
        logger.info(
            "MXFP impl: fmt=%s head=%d slot=%d B (capacity %.2fx fp16 KV)",
            self.mx_config.fmt,
            head_size,
            self.mx_config.slot_size_aligned,
            4 * head_size / self.mx_config.slot_size_aligned,
        )

    # ------------------------------------------------------------------ #
    # Buffers: no rotation, no centroids — sentinels for the inherited   #
    # forward's passthrough reads, pre-allocated BEFORE capture (graph   #
    # law: no lazy allocation can land inside a replay).                 #
    # ------------------------------------------------------------------ #
    def _ensure_on_device(self, layer, device):
        if not hasattr(layer, "_tq_cached"):
            d = self.head_size
            eye = torch.eye(d, device=device, dtype=torch.float32)
            layer._tq_PiT = eye
            layer._tq_Pi = eye
            layer._tq_Pi_half = torch.eye(d, device=device, dtype=torch.float16)
            layer._tq_centroids = torch.zeros(1, d, device=device, dtype=torch.float32)
            layer._tq_midpoints = torch.zeros(1, device=device, dtype=torch.float32)
            layer._tq_cached = True
        max_len = self._max_model_len
        ac = getattr(self, "_arange_cache", None)
        if ac is None or ac.device != torch.device(device) or ac.shape[0] < max_len + 2:
            self._arange_cache = torch.arange(
                0, max_len + 2, device=device, dtype=torch.int32
            )
        cu = getattr(self, "_cu_2", None)
        if cu is None or cu.device != torch.device(device):
            self._cu_2 = torch.zeros(2, device=device, dtype=torch.int32)

    # ------------------------------------------------------------------ #
    # Store: fused quantize+pack+scatter (mx_store)                      #
    # ------------------------------------------------------------------ #
    def _store_kv(
        self,
        key: torch.Tensor,  # (N, Hk, D)
        value: torch.Tensor,  # (N, Hk, D)
        kv_cache: torch.Tensor,  # (num_blocks, block_size, Hk, slot)
        slot_mapping: torch.Tensor,
        layer: Any,
    ):
        # slot_mapping is the linear token position in the paged pool —
        # the same law the TQ store kernel applies (blk = slot //
        # BLOCK_SIZE). Negative slots (warmup dummy batches map every
        # row to -1) are skipped INSIDE the kernel — the upstream store
        # law. Pure device arithmetic: graph-safe.
        block_size = kv_cache.shape[1]
        tok_block = torch.div(slot_mapping, block_size, rounding_mode="floor")
        tok_pos = slot_mapping - tok_block * block_size
        mx_store(
            key, value, kv_cache, tok_block.to(torch.int32), tok_pos.to(torch.int32)
        )

    # ------------------------------------------------------------------ #
    # Decode: paged flash decode with inline MX dequant (mx_decode)      #
    # ------------------------------------------------------------------ #
    def _decode_attention(
        self,
        query: torch.Tensor,  # (B, Hq, D)
        kv_cache: torch.Tensor,  # (num_blocks, block_size, Hk, slot)
        attn_metadata: TurboQuantMetadata,
        Pi: torch.Tensor,
        centroids: torch.Tensor,
        PiT: torch.Tensor | None = None,
        layer: torch.nn.Module | None = None,
    ) -> torch.Tensor:
        # Pi/centroids/PiT are TQ passthroughs — MX quantizes in the
        # native space, nothing to rotate or renormalize. q rides its
        # native dtype (fp16/bf16): the Triton kernel promotes the q*K
        # products to fp32 in-kernel; the .to() below is a dtype guard.
        out = mx_decode(
            query,
            kv_cache,
            attn_metadata.block_table,
            attn_metadata.seq_lens,
            self.scale,
        )
        return out.to(query.dtype)

    # ------------------------------------------------------------------ #
    # Prefill: raw-KV flash for first chunks (inherited), MX decode or   #
    # bulk-dequant for continuations:                                     #
    #   1 < q_len <= 8    split rows -> ONE batched mx_decode per step    #
    #                      (_split_verify_decode, LIMIT-LAW per-row       #
    #                      limits)                                        #
    #   8 < q_len <= 128  multi-row synthetic decode (eager chunked      #
    #                      prefill only — never capture-shaped)          #
    #   q_len > 128       bulk dequant + flash (mx_dequant_cache)        #
    # ------------------------------------------------------------------ #
    def _prefill_attention(
        self,
        query: torch.Tensor,  # (N, Hq, D)
        key: torch.Tensor,  # (N, Hk, D)
        value: torch.Tensor,  # (N, Hk, D)
        kv_cache: torch.Tensor,  # (num_blocks, block_size, Hk, slot)
        attn_metadata: TurboQuantMetadata,
        Pi: torch.Tensor,
        centroids: torch.Tensor,
        PiT: torch.Tensor | None = None,
        layer: Any = None,
    ) -> torch.Tensor:
        n_tok, hq, d = query.shape

        # First-chunk fast path: every request's K/V is in the batch —
        # raw flash-attn, format-free (the MX cache was written by
        # do_kv_cache_update but is not read here).
        if (
            _tq._HAS_FLASH_ATTN
            and attn_metadata.max_query_len == attn_metadata.max_seq_len
        ):
            return self._flash_attn_varlen(
                q=query,
                k=key,
                v=value,
                cu_seqlens_q=attn_metadata.query_start_loc,
                cu_seqlens_k=attn_metadata.query_start_loc,
                max_seqlen_q=attn_metadata.max_query_len,
                max_seqlen_k=attn_metadata.max_query_len,
            )

        hk = key.shape[1]
        use_gqa = hk < hq
        query_start_loc = attn_metadata.query_start_loc
        num_reqs = query_start_loc.shape[0] - 1

        output = torch.zeros(n_tok, hq, d, device=query.device, dtype=query.dtype)

        if attn_metadata.query_start_loc_cpu is not None:
            qsl = attn_metadata.query_start_loc_cpu.tolist()
        else:
            qsl = query_start_loc.tolist()
        if attn_metadata.seq_lens_cpu is not None:
            seq_lens_list = attn_metadata.seq_lens_cpu.tolist()
        else:
            seq_lens_list = attn_metadata.seq_lens.tolist()

        _max_seq = attn_metadata.max_seq_len
        _ac: torch.Tensor = self._arange_cache
        if _ac.shape[0] <= _max_seq:
            self._arange_cache = torch.arange(
                0, _max_seq + 1, device=query.device, dtype=attn_metadata.seq_lens.dtype
            )
            _ac = self._arange_cache

        # Split-branch requests (clean path) — resolved in ONE batched
        # mx_decode after the loop (see _split_verify_decode).
        split_rows: list[tuple[int, int, int]] = []

        for i in range(num_reqs):
            q_start = qsl[i]
            q_end = qsl[i + 1]
            q_len = q_end - q_start
            if q_len <= 0:
                continue

            seq_len = seq_lens_list[i]
            q_seq = query[q_start:q_end]  # (q_len, Hq, D)
            k_seq = key[q_start:q_end]  # (q_len, Hk, D)
            v_seq = value[q_start:q_end]  # (q_len, Hk, D)

            if q_len == seq_len:
                # First-chunk prefill: all K/V in the current batch.
                if _tq._HAS_FLASH_ATTN:
                    self._cu_2[1:2] = q_len
                    out = self._flash_attn_varlen(
                        q=q_seq,
                        k=k_seq,
                        v=v_seq,
                        cu_seqlens_q=self._cu_2,
                        cu_seqlens_k=self._cu_2,
                        max_seqlen_q=q_len,
                        max_seqlen_k=q_len,
                    )
                else:
                    out = F.scaled_dot_product_attention(
                        q_seq.transpose(0, 1).contiguous(),
                        k_seq.transpose(0, 1).contiguous(),
                        v_seq.transpose(0, 1).contiguous(),
                        is_causal=True,
                        scale=self.scale,
                        enable_gqa=use_gqa,
                    ).transpose(0, 1)
                output[q_start:q_end] = out.to(query.dtype)
                continue

            # Continuation chunk: cached prefix lives in the MX cache.
            cached_len = seq_len - q_len
            bt_row = attn_metadata.block_table[i : i + 1]
            if 1 < q_len <= _SPLIT_MAX_Q:
                # Split-row dispatch: the clean path defers to the
                # post-loop _split_verify_decode — ONE mx_decode for ALL
                # split rows in the step (speculative verify is the
                # per-step hot shape: per-row launches cost ~a kernel
                # per row per request per layer).
                #
                # LIMIT LAW: each row's causal limit is derived from ITS
                # OWN slot via the block-table inversion in
                # _split_verify_decode, NOT from seq_lens. Verify batches
                # carry the next-draft row, and the scheduler's
                # seq_lens counts the allocator extent INCLUDING that
                # row, so seq_lens-derived limits would leak the
                # yet-unverified draft token's K/V into every verify
                # row. The engine's slot assignment is the ground
                # truth; slot->position inversion is pure recorded
                # device arithmetic off live buffers (slot_mapping /
                # block_table refresh at replay — the same law as the
                # seq_lens reads the inversion replaces).
                split_rows.append((i, q_start, q_len))
            elif q_len <= _CONTINUATION_DECODE_THRESHOLD:
                # Multi-row synthetic decode (eager chunked prefill:
                # q_len in (8, 128] is never a verify capture shape —
                # those are q_len = k+1 <= 8 and take the split path).
                # Host ints are correct in eager mode. The block-table
                # row rides a stride-0 expand — the Triton lane honors
                # the stride (every row reads the request's row); never
                # hand this view to a lane that indexes rows by a
                # contiguous pitch.
                synth_seq_lens = (
                    attn_metadata.seq_lens[i] - q_len
                ) + _ac[1 : q_len + 1]
                synth_bt = bt_row.expand(q_len, -1)
                out = mx_decode(
                    q_seq,
                    kv_cache,
                    synth_bt,
                    synth_seq_lens.to(attn_metadata.seq_lens.dtype),
                    self.scale,
                )
                output[q_start:q_end] = out.to(query.dtype)
            else:
                # Large continuation: dequant the cached prefix once,
                # flash over cached+chunk (the parent's structure, MX
                # dequant, no inverse rotation).
                out = self._continuation_prefill(
                    layer,
                    q_seq,
                    k_seq,
                    v_seq,
                    kv_cache,
                    bt_row,
                    cached_len,
                    seq_len,
                    Pi,
                    centroids,
                )
                output[q_start:q_end] = out.to(query.dtype)

        if split_rows:
            self._split_verify_decode(
                query, output, kv_cache, attn_metadata, split_rows
            )

        return output

    def _split_verify_decode(
        self,
        query: torch.Tensor,  # (N, Hq, D)
        output: torch.Tensor,  # (N, Hq, D) — split rows written in place
        kv_cache: torch.Tensor,  # (num_blocks, block_size, Hk, slot)
        attn_metadata: TurboQuantMetadata,
        split_rows: list[tuple[int, int, int]],
    ) -> None:
        """ONE mx_decode for every split-row request in the step.

        The speculative-verify hot shape (q_len = k+1 rows per request,
        every decode step) would otherwise run a per-request
        slot-inversion cascade plus one mx_decode per row, per layer —
        a kernel per row per request per layer dominates the decode gap
        at concurrency. Same LIMIT LAW math as the per-row shape: each
        row's causal limit comes from ITS OWN slot via the block-table
        inversion, computed once per step (layer-invariant) and cached
        on self keyed to the metadata's identity + the slot_mapping
        buffer's identity/version + the split shape; the recorded
        device ops re-read the live slot_mapping/block_table at
        XPU-graph replay (the same refresh law as the seq_lens reads
        the inversion replaces).
        """
        plan = None
        smeta = attn_metadata.slot_mapping
        # One-step cache on self (the metadata may be pooled/reused, so
        # attaching to it could serve a STALE plan — that would poison
        # every limit in the step). Key on metadata identity plus the
        # slot_mapping buffer identity/version plus the split shape (a
        # pooled-metadata re-capture with the same buffer and unbumped
        # version must not reuse a differently-shaped plan), and hold
        # the metadata reference so its id cannot recycle under the
        # cache.
        key = (
            id(attn_metadata),
            smeta.data_ptr(),
            smeta._version,
            tuple(split_rows),
        )
        cached = getattr(self, "_mx_split_cache", None)
        if cached is not None and cached[0] == key:
            plan = cached[1]
        if plan is None:
            bt = attn_metadata.block_table
            stride = kv_cache.shape[1]
            # CAPTURE LAW: this runs inside XPU-graph capture (the
            # plan-build kernels are what replay refreshes the limits
            # with). Every op here must be a device op —
            # torch.tensor(<py list>) is a pageable H2D memcpy whose
            # event wait is illegal under capture. Build the indices the
            # same way as idx: device fills whose scalars ride as kernel
            # args, no memcpy.
            idx_parts = []
            req_parts = []
            for i, qs, ql in split_rows:
                idx_parts.append(torch.arange(qs, qs + ql, device=bt.device))
                req_parts.append(
                    torch.full((ql,), i, device=bt.device, dtype=torch.long)
                )
            idx = torch.cat(idx_parts)
            req_idx = torch.cat(req_parts)
            sm = smeta.index_select(0, idx)
            bt_rows = bt.index_select(0, req_idx)
            sm_blk = torch.div(sm, stride, rounding_mode="floor")
            sm_pos = sm - sm_blk * stride
            # bt walk inversion (each row against its OWN request's
            # blocks): the slot's block index in bt = position //
            # block_size (blocks appear once per row).
            blk_idx = (
                (bt_rows == sm_blk.unsqueeze(1))
                .to(torch.int32)
                .argmax(dim=1)
                .to(sm.dtype)
            )
            sl_rows = blk_idx * stride + sm_pos + 1
            # Pinned decoder dispatch (no environment posture): mxfp8
            # rides the row-grouped dot kernel; mxfp4 is G-adaptive.
            # The request count is a host-known shape at plan-build time
            # and the plan cache freezes the choice per shape.
            decoder = "v5" if (
                self.mx_config.fmt == "mxfp8"
                or len(split_rows) >= _V5_G_MIN
            ) else "v2"
            # When every split request carries the same verify row
            # count, ONE block-table row per request can serve all its
            # rows — group block-table rows, same per-row limits.
            # Device ops only (capture law above).
            bt_groups = None
            if decoder == "v5" and all(ql == _R_TILE for _, _, ql in split_rows):
                bt_groups = bt.index_select(
                    0,
                    torch.arange(
                        len(split_rows), device=bt.device, dtype=torch.long
                    ),
                )
            plan = (idx, bt_rows, sl_rows, bt_groups, decoder)
            self._mx_split_cache = (key, plan, attn_metadata)
            _dkey = (self.mx_config.fmt, decoder)
            if _dkey not in _DECODER_LOGGED:
                _DECODER_LOGGED.add(_dkey)
                logger.info(
                    "MXFP verify decoder=%s fmt=%s rows=%d",
                    decoder,
                    self.mx_config.fmt,
                    idx.shape[0],
                )
        idx, bt_rows, sl_rows, bt_groups, decoder = plan
        q_rows = query.index_select(0, idx)
        if bt_groups is not None:
            out = mx_decode_rows_dot(
                q_rows,
                kv_cache,
                bt_groups,
                sl_rows,
                self.scale,
                r_tile=_R_TILE,
            )
        else:
            out = mx_decode(
                q_rows,
                kv_cache,
                bt_rows,
                sl_rows,
                self.scale,
            )
        output.index_copy_(0, idx, out.to(query.dtype))

    def _continuation_prefill(
        self,
        layer: Any,
        query: torch.Tensor,  # (q_len, Hq, D)
        key_chunk: torch.Tensor,  # (q_len, Hk, D)
        val_chunk: torch.Tensor,  # (q_len, Hk, D)
        kv_cache: torch.Tensor,  # (num_blocks, block_size, Hk, slot)
        block_table: torch.Tensor,  # (1, max_num_blocks)
        cached_len: int,
        seq_len: int,
        Pi: torch.Tensor,
        centroids: torch.Tensor,
    ) -> torch.Tensor:
        """Dequant the cached MX prefix, concatenate the live chunk, flash."""
        q_len, hq, d = query.shape
        hk = key_chunk.shape[1]
        device = query.device
        block_size = kv_cache.shape[1]

        # Block-padded dequant buffers from the shared workspace (the
        # parent's law: one set across layers, pre-sized for capture).
        alloc_len = math.ceil(cached_len / block_size) * block_size
        buf_shape = (1, hk, alloc_len, d)
        k_buf, v_buf = current_workspace_manager().get_simultaneous(
            (buf_shape, torch.float16),
            (buf_shape, torch.float16),
        )
        mx_dequant_cache(kv_cache, block_table, k_buf, v_buf, cached_len)

        # MX quantizes in the native space — no inverse rotation.
        k_cached_trim = k_buf[0, :, :cached_len, :].transpose(0, 1)
        v_cached_trim = v_buf[0, :, :cached_len, :].transpose(0, 1)

        qdtype = query.dtype
        k_full = torch.empty(seq_len, hk, d, dtype=qdtype, device=device)
        v_full = torch.empty(seq_len, hk, d, dtype=qdtype, device=device)
        k_full[:cached_len] = k_cached_trim.to(qdtype)
        k_full[cached_len:] = key_chunk
        v_full[:cached_len] = v_cached_trim.to(qdtype)
        v_full[cached_len:] = val_chunk

        # q_len queries over seq_len K/V, causal at cached_len offset.
        cu_q = self._cu_2
        cu_q[1:2] = q_len
        if not hasattr(self, "_cu_2_k"):
            self._cu_2_k = torch.zeros(2, device=device, dtype=torch.int32)
        self._cu_2_k[1:2] = seq_len
        out: torch.Tensor
        if _tq._HAS_FLASH_ATTN:
            out = self._flash_attn_varlen(
                q=query,
                k=k_full,
                v=v_full,
                cu_seqlens_q=cu_q,
                cu_seqlens_k=self._cu_2_k,
                max_seqlen_q=q_len,
                max_seqlen_k=seq_len,
            )
        else:
            # SDPA fallback with the causal-at-offset mask (the
            # parent's fallback shape).
            q_pos = torch.arange(q_len, device=device).unsqueeze(1) + cached_len
            k_pos = torch.arange(seq_len, device=device).unsqueeze(0)
            mask = k_pos <= q_pos
            out = F.scaled_dot_product_attention(
                query.transpose(0, 1).unsqueeze(0),
                k_full.transpose(0, 1).unsqueeze(0),
                v_full.transpose(0, 1).unsqueeze(0),
                attn_mask=mask,
                scale=self.scale,
                enable_gqa=(hk < hq),
            )
            out = out[0].transpose(0, 1)
        return out
