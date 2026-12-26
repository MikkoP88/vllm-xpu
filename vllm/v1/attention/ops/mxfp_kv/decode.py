# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""MXFP4/MXFP8 paged attention decode kernels.

Single-query-token flash decode from the paged uint8 MX KV cache on
the AoS slot geometry of the layout module. Two lanes, both
split-KV:

- v2 (`mx_decode`): per (batch, q-head, split) stage 1
  (`_mx_decode_split`) walks ONE contiguous split of the block table
  in BLOCK_N token tiles, dequantizes K inline (E8M0 group scales +
  e4m3/e2m1 elements), scores q.k, runs the online-softmax
  accumulator, dequantizes V the same way, and parks the partial row
  into a mid buffer; stage 2 (`_mx_decode_combine`) is the
  log-sum-exp weighted reduce. The per-batch EFFECTIVE split count
  s_eff is derived IN-KERNEL from the device-resident seq_len —
  short sequences collapse to few splits without any host read, and
  surplus programs park an explicit empty marker (lse=-inf) so stale
  mid bytes can never reach the combine.
- v5 (`mx_decode_rows_dot`): the verify-row lane — one program per
  (row-group, kv-head, split) walks the request once and serves all
  verify rows x N_REP q-heads of the group with the score path in
  tl.dot ((M_PAD, D) @ (D, BLOCK_N) fp16 operands, f32 accumulate),
  the same counter-operand economy the in-tree fp8 decode path uses
  (dequant -> fp16 feeding the XMX MMA pipe). Deep-split cap 256
  with the adaptive >= TILE_FLOOR serial-tile rule in-kernel; the
  combine runs chunked over 32-split chunks so deep splits never
  blow SLM.

DEQUANT PATHS (bit-law: element math mirrors the quant reference):
  mxfp8: bytes bitcast e4nv->f32, x scale where scale =
         exp2(code - 127) broadcast 1-per-32-lanes.
  mxfp4: byte -> (lo, hi) nibbles (even element low); idx = nib & 7,
         e = (nib & 6) >> 1, m = nib & 1,
         mag = (e == 0) ? m * 0.5 : 2^(e-1) * (1 + 0.5 * m);
         sign = nib >= 8; lanes interleaved via tl.join + reshape.
  The interleave matches the store pack (even element low nibble).

PACKED LANES (both ON by default; exact-value laws, not
approximations):
  K2 (e4m3 payloads): dequant in the packed-fp16 domain — e4m3 ->
  fp16 is EXACT, the e8m0 group scale is a power of two (exact in
  fp16 once clamped to the normal range), so the product's single
  rounding point is unchanged while the multiply runs packed.
  K3 (e2m1 payloads): map each nibble to its e4m3 BYTE (~10 integer
  ops; the map is exact — every e2m1 value is representable in
  e4m3) and ride the same hardware cvt -> packed-fp16 multiply.

TUNING LAW: every tuning surface is a baked constant — the
per-format (BLOCK_N, num_warps, num_stages, unpack flavor) tables
measured at the target geometry. No environment reads.

GRAPH SAFETY: seq lens and block tables are read from device buffers
inside the kernel — no host reads, no data-dependent host control
flow; XPU-graph safe. The mid buffer is allocated once per shape on
the eager warmup and reused (allocation can never land inside a
capture).
"""

from __future__ import annotations

import torch

from vllm.triton_utils import tl, triton

from .layout import slot_bytes

# e2m1 unpack-flavor override face ("join" = the interleave matching
# the store pack; "shift" = duplicated-load + dynamic nibble shift).
# None -> the per-format tune table; the offline A/B harness flips this
# module attribute per variant (call-time read propagates to every
# launcher).
_SHIFT: bool | None = None


@triton.jit
def _mx_dequant_e2m1(nib):
    # nib uint8 -> f32 value on the e2m1 grid (quant._decode_e2m1 mirror).
    e = (nib & 0x6).to(tl.float32) / 2.0
    m = (nib & 0x1).to(tl.float32)
    mag = tl.where(e == 0.0, m * 0.5, tl.exp2(e - 1.0) * (1.0 + 0.5 * m))
    sgn = 1.0 - 2.0 * (nib >= 8).to(tl.float32)
    return mag * sgn


@triton.jit
def _f16_scale(s):
    # K2 lane: e8m0 scales are powers of two — exact in fp16 within the
    # normal range. Clamp first so an out-of-range group code degrades
    # gracefully instead of inf/0 in the packed multiply (normalizing
    # quantizer keeps real scales near 1.0; the clamp is 2 ops per 32
    # elements — noise).
    sc = tl.minimum(tl.maximum(s, 1.0 / 16384.0), 32768.0)
    return sc.to(tl.float16)


@triton.jit
def _e2m1_byte(nib):
    # K3 lane: e2m1 nibble -> e4m3 byte, the exact map (every e2m1 value
    # is representable in e4m3). Replaces the f32 where/exp2 decode chain
    # (~18 f32-class ops/elem incl. an SFU exp2) with ~10 integer ops so
    # sub-byte payloads ride the hardware cvt -> packed-fp16 multiply the
    # e4m3 lane uses. base(n') = (n'<<2) + 0x30 holds for n' >= 2 (e > 0);
    # the e == 0 exceptions are 0x00 (n'=0, value 0) and 0x30 (n'=1, 0.5).
    n = nib & 7
    base = (n << 2) + 48
    cor = tl.where(n < 2, tl.where(n == 0, 48, 4), 0)
    return (((nib & 8) << 4) | (base - cor)).to(tl.uint8)


@triton.jit
def _mx_dequant_block(
    cache_ptr,
    slot,
    payload_off,  # 0 for K, v_off for V
    mask,
    BLOCK_N: tl.constexpr,
    D: tl.constexpr,
    N_GROUPS: tl.constexpr,
    SUB4: tl.constexpr,  # payload is e2m1 nibbles (else e4m3 bytes)
    SHIFT: tl.constexpr = 0,  # 1 = shift-unpack e2m1 flavor
    F16OUT: tl.constexpr = 0,  # 1 = e4m3 payloads return packed-fp16 (K2)
    E2M1FAST: tl.constexpr = 0,  # 1 = e2m1 payloads via e4m3-byte map (K3)
):
    # slot: [BLOCK_N] int64 slot byte bases; mask: [BLOCK_N] valid lanes.
    # Returns f32 [BLOCK_N, D] dequantized K-or-V rows (fp16 when F16OUT
    # and the payload is e4m3 — the K2 packed lane; fp16 when E2M1FAST
    # and the payload is e2m1 — the K3 lane; see module header).
    g = tl.arange(0, N_GROUPS)
    gmask = mask[:, None]
    if SUB4:
        codes = tl.load(
            cache_ptr + slot[:, None] + payload_off + D // 2 + g[None, :],
            mask=gmask,
            other=0,
        )
        scale = tl.exp2(codes.to(tl.float32) - 127.0)
        if E2M1FAST:
            # K3 lane: nibble -> e4m3 byte (exact) -> fp16, pow2 scale
            # exact in fp16 — same single-rounding law as K2. Nibble
            # extraction (join/shift flavor) unchanged, byte domain.
            sc16 = tl.reshape(
                tl.broadcast_to(_f16_scale(scale)[:, :, None],
                                (BLOCK_N, N_GROUPS, 32)),
                (BLOCK_N, D),
            )
            if SHIFT:
                dd = tl.arange(0, D)
                raw = tl.load(
                    cache_ptr + slot[:, None] + payload_off + (dd // 2)[None, :],
                    mask=gmask,
                    other=0,
                ).to(tl.int32)
                nib = (raw >> ((dd % 2) * 4)[None, :]) & 0xF
                b = _e2m1_byte(nib)
                return b.to(tl.float8e4nv, bitcast=True).to(tl.float16) * sc16
            else:
                raw = tl.load(
                    cache_ptr
                    + slot[:, None]
                    + payload_off
                    + tl.arange(0, D // 2)[None, :],
                    mask=gmask,
                    other=0,
                )
                lo = _e2m1_byte(raw & 0xF)
                hi = _e2m1_byte(raw >> 4)
                b8 = tl.reshape(tl.join(lo, hi), (BLOCK_N, D))
                return b8.to(tl.float8e4nv, bitcast=True).to(tl.float16) * sc16
        else:
            if SHIFT:
                # duplicated-load interleave: element d's byte is d//2, its
                # nibble shift is (d%2)*4 — pure vector ALU, no join/reshape
                # cross-lane op (semantics identical to the join path).
                dd = tl.arange(0, D)
                raw = tl.load(
                    cache_ptr + slot[:, None] + payload_off + (dd // 2)[None, :],
                    mask=gmask,
                    other=0,
                ).to(tl.int32)
                nib = (raw >> ((dd % 2) * 4)[None, :]) & 0xF
                elems = _mx_dequant_e2m1(nib)
            else:
                raw = tl.load(
                    cache_ptr
                    + slot[:, None]
                    + payload_off
                    + tl.arange(0, D // 2)[None, :],
                    mask=gmask,
                    other=0,
                )
                lo = _mx_dequant_e2m1(raw & 0xF)
                hi = _mx_dequant_e2m1(raw >> 4)
                elems = tl.reshape(tl.join(lo, hi), (BLOCK_N, D))
            sc = tl.reshape(
                tl.broadcast_to(scale[:, :, None], (BLOCK_N, N_GROUPS, 32)),
                (BLOCK_N, D),
            )
            return elems * sc
    else:
        codes = tl.load(
            cache_ptr + slot[:, None] + payload_off + D + g[None, :],
            mask=gmask,
            other=0,
        )
        scale = tl.exp2(codes.to(tl.float32) - 127.0)
        raw = tl.load(
            cache_ptr + slot[:, None] + payload_off + tl.arange(0, D)[None, :],
            mask=gmask,
            other=0,
        )
        if F16OUT:
            # K2 packed lane: e4m3->fp16 exact, pow2 scale exact in fp16
            # — single rounding point unchanged (bit-identical to the
            # f32 path), the multiply runs packed-fp16. (Explicit else:
            # a constexpr-if return does not dead-stop the tracer —
            # trailing returns would merge types.)
            sc16 = tl.reshape(
                tl.broadcast_to(_f16_scale(scale)[:, :, None],
                                (BLOCK_N, N_GROUPS, 32)),
                (BLOCK_N, D),
            )
            return raw.to(tl.float8e4nv, bitcast=True).to(tl.float16) * sc16
        else:
            kf = raw.to(tl.float8e4nv, bitcast=True).to(tl.float32)
            sc = tl.reshape(
                tl.broadcast_to(scale[:, :, None], (BLOCK_N, N_GROUPS, 32)),
                (BLOCK_N, D),
            )
            return kf * sc


@triton.jit
def _mx_decode_split(
    q_ptr,
    cache_ptr,
    block_tables_ptr,
    seq_lens_ptr,
    mid_ptr,  # [B, Hq, NUM_SPLITS, D+1] f32: rows [:D]=acc/l, [D]=lse
    sm_scale,
    stride_q_b,
    stride_q_h,
    stride_mid_b,
    stride_mid_h,
    stride_mid_s,
    stride_bt_b,
    stride_c_b,
    stride_c_t,
    stride_c_h,
    D: tl.constexpr,
    N_GROUPS: tl.constexpr,
    K4: tl.constexpr,
    V4: tl.constexpr,
    N_REP: tl.constexpr,  # GQA: Hq // Hk
    BLOCK_SIZE: tl.constexpr,  # cache block (tokens per block)
    BLOCK_N: tl.constexpr,  # decode tile
    NUM_SPLITS: tl.constexpr,  # grid z; effective count adapts per batch
    SHIFT: tl.constexpr,  # e2m1 unpack flavor
    WINDOW: tl.constexpr,  # sliding window width; 0 = off
):
    # Stage 1 of the split-KV decode: one program per (batch, q-head,
    # split), the per-row math verbatim inside the split range. Programs
    # beyond the batch's effective split count park the empty marker —
    # mid ALWAYS gets a written row, so stale bytes can never reach the
    # combine.
    b = tl.program_id(0)
    hq = tl.program_id(1)
    sid = tl.program_id(2)
    hk = hq // N_REP

    seq_len = tl.load(seq_lens_ptr + b)
    # Per-batch effective splits from the DEVICE seq_len (no host read):
    # aim for >= 2 tiles of serial work per split (splitLen >= BLOCK_N is
    # not required — masked lanes handle the tail), bounded by the grid.
    # 1K ctx -> 4 splits, 8K+ -> 32.
    n_tiles = (seq_len + BLOCK_N - 1) // BLOCK_N
    s_eff = tl.minimum(NUM_SPLITS, tl.maximum(1, (n_tiles + 1) // 2))
    split_len = (seq_len + s_eff - 1) // s_eff
    split_start = split_len * sid
    split_end = tl.minimum(split_start + split_len, seq_len)
    if WINDOW > 0:
        # Window floor: keys [seq_len-W, seq_len) attend (flash's
        # window_size=(W-1,0) law). Clamping each split's start parks
        # below-floor splits empty via the guard below and starts the
        # straddling split AT the floor — ranges stay disjoint and
        # cover [floor, seq_len). W >= seq_len -> clamp no-op.
        split_start = tl.maximum(split_start, seq_len - WINDOW)

    offs_d = tl.arange(0, D)
    m_i = -float("inf")
    l_i = 0.0
    acc = tl.zeros((D,), dtype=tl.float32)

    if split_start < split_end:
        q = tl.load(q_ptr + b * stride_q_b + hq * stride_q_h + offs_d)
        # K block size decides V's offset (layout law).
        v_off = (D // 2 if K4 else D) + N_GROUPS
        for start_n in range(split_start, split_end, BLOCK_N):
            offs_n = start_n + tl.arange(0, BLOCK_N)
            nmask = offs_n < split_end
            blk = tl.load(
                block_tables_ptr + b * stride_bt_b + offs_n // BLOCK_SIZE,
                mask=nmask,
                other=0,
            )
            slot = (
                blk.to(tl.int64) * stride_c_b
                + (offs_n % BLOCK_SIZE).to(tl.int64) * stride_c_t
                + hk.to(tl.int64) * stride_c_h
            )
            k = _mx_dequant_block(
                cache_ptr, slot, 0, nmask, BLOCK_N, D, N_GROUPS, K4, SHIFT
            )
            scores = tl.sum(q[None, :] * k, axis=1) * sm_scale
            scores = tl.where(nmask, scores, -float("inf"))
            m_new = tl.maximum(m_i, tl.max(scores, 0))
            p = tl.exp(scores - m_new)
            alpha = tl.exp(m_i - m_new)
            l_i = l_i * alpha + tl.sum(p, 0)
            v = _mx_dequant_block(
                cache_ptr, slot, v_off, nmask, BLOCK_N, D, N_GROUPS, V4, SHIFT
            )
            acc = acc * alpha + tl.sum(p[:, None] * v, axis=0)
            m_i = m_new

    base = b * stride_mid_b + hq * stride_mid_h + sid * stride_mid_s
    safe_l = tl.where(l_i > 0.0, l_i, 1.0)
    tl.store(mid_ptr + base + offs_d, acc / safe_l)
    lse = tl.where(l_i > 0.0, m_i + tl.log(safe_l), -float("inf"))
    tl.store(mid_ptr + base + D, lse)


@triton.jit
def _mx_decode_split_dot(
    q_ptr,
    cache_ptr,
    block_tables_ptr,
    limits_ptr,  # [R] per-row causal limits (rows grouped: g*R_TILE..+R_TILE-1)
    mid_ptr,  # [R, Hq, NUM_SPLITS, D+1] f32 — same layout v2/v3/v4 write
    sm_scale,
    stride_q_b,
    stride_q_h,
    stride_mid_b,
    stride_mid_h,
    stride_mid_s,
    stride_bt_b,
    stride_c_b,
    stride_c_t,
    stride_c_h,
    D: tl.constexpr,
    N_GROUPS: tl.constexpr,
    K4: tl.constexpr,
    V4: tl.constexpr,
    R_TILE: tl.constexpr,  # verify rows per group (MTP k4 -> 4)
    N_REP: tl.constexpr,  # GQA: Hq // Hk
    M_LANES: tl.constexpr,  # R_TILE * N_REP real score lanes (24)
    M_PAD: tl.constexpr,  # next_pow2(M_LANES) — tl.arange/power-of-2 law
    BLOCK_SIZE: tl.constexpr,  # cache block (tokens per block)
    BLOCK_N: tl.constexpr,  # decode tile
    NUM_SPLITS: tl.constexpr,  # grid z; effective count adapts per group
    SHIFT: tl.constexpr,  # e2m1 unpack flavor
    TILE_FLOOR: tl.constexpr = 4,  # deep-split floor: >= this many
    # serial tiles per CTA. The kernel constexpr stays 4; the launcher
    # passes the measured winner 2 — the K2/K3 packed lanes cut the
    # per-tile ALU cost, and deep splits REMOVE serial chain tiles
    # instead of pipelining them (no in-language prefetch on this
    # lane).
    K2: tl.constexpr = 0,  # 1 = packed-fp16 dequant on e4m3 payloads
    K3: tl.constexpr = 0,  # 1 = e2m1 payloads via e4m3-byte map (packed)
):
    # v5 stage 1: the score path as MMA. ONE program per (row-GROUP,
    # KV-HEAD, split) walks the request once AND runs the hot
    # multiply-reduce through tl.dot — (M_PAD, D) @ (D, BLOCK_N) fp16
    # operands, f32 accumulate — the counter-operand economy the
    # in-tree fp8 decode path uses (fp8->fp16 convert feeding the XMX
    # pipe; the alternative is scalar-ALU dequant+FMA per element). M
    # dimension packs the verify rows x N_REP q-heads of one kv-head =
    # MMA-shaped by construction (real lanes padded to the next power
    # of two; pad lanes load zeros, mask to -inf, store nothing).
    # m/l/acc are (M_PAD,) / (M_PAD, D) vectors — no tuple unroll, no
    # spill ladder. Numerics: fp16 operand products with f32
    # accumulation; group-scale magnitudes are the original tensor
    # values (normalizing quantizer), so fp16 cast cannot overflow on
    # real KV. Gate d <= 2e-3 vs per-row v2.
    g = tl.program_id(0)
    hk = tl.program_id(1)
    sid = tl.program_id(2)

    offs_m = tl.arange(0, M_PAD)
    lane_ok = offs_m < M_LANES
    row_b = offs_m // N_REP  # verify row of each score lane
    rep = offs_m % N_REP  # q-head within the kv-head
    # per-lane causal limit (a (M_PAD,) gather over the group's rows)
    ends = tl.load(limits_ptr + g * R_TILE + row_b, mask=lane_ok, other=0)
    walk_end = tl.max(ends, 0)

    n_tiles = (walk_end + BLOCK_N - 1) // BLOCK_N
    # Deep-split rule: target >= TILE_FLOOR serial tiles per CTA (the
    # old (n_tiles+1)//2 cap of 32 starved the grid at long ctx — each
    # tile is a serial bt->slot->gather latency chain). Grid z still
    # bounds s_eff; splits beyond the walk keep the exact v2
    # empty-marker semantics via the guard below, so the only numeric
    # difference vs the old rule is the split regrouping (2-3e-8
    # class).
    s_eff = tl.minimum(NUM_SPLITS, tl.maximum(1, n_tiles // TILE_FLOOR))
    split_len = (walk_end + s_eff - 1) // s_eff
    split_start = split_len * sid
    split_end = tl.minimum(split_start + split_len, walk_end)

    offs_d = tl.arange(0, D)
    # q tile (M_PAD, D) fp16: lane m reads row g*R_TILE+row_b[m] at head
    # hk*N_REP+rep[m]; pad lanes read zeros.
    q16 = tl.load(
        q_ptr
        + (g * R_TILE + row_b)[:, None] * stride_q_b
        + (hk * N_REP + rep)[:, None] * stride_q_h
        + offs_d[None, :],
        mask=lane_ok[:, None],
        other=0.0,
    ).to(tl.float16)

    m = tl.full((M_PAD,), -float("inf"), dtype=tl.float32)
    lrow = tl.zeros((M_PAD,), dtype=tl.float32)
    acc = tl.zeros((M_PAD, D), dtype=tl.float32)

    if split_start < split_end:
        v_off = (D // 2 if K4 else D) + N_GROUPS
        for start_n in range(split_start, split_end, BLOCK_N):
            offs_n = start_n + tl.arange(0, BLOCK_N)
            nmask = offs_n < split_end
            blk = tl.load(
                block_tables_ptr + g * stride_bt_b + offs_n // BLOCK_SIZE,
                mask=nmask,
                other=0,
            )
            slot = (
                blk.to(tl.int64) * stride_c_b
                + (offs_n % BLOCK_SIZE).to(tl.int64) * stride_c_t
                + hk.to(tl.int64) * stride_c_h
            )
            k = _mx_dequant_block(
                cache_ptr, slot, 0, nmask, BLOCK_N, D, N_GROUPS, K4, SHIFT,
                F16OUT=K2 and not K4, E2M1FAST=K3 and K4,
            )
            v = _mx_dequant_block(
                cache_ptr, slot, v_off, nmask, BLOCK_N, D, N_GROUPS, V4, SHIFT,
                F16OUT=K2 and not V4, E2M1FAST=K3 and V4,
            )
            if (K2 and not K4) or (K3 and K4):
                # K2/K3 packed lanes: k is already fp16 — no convert, the
                # packed multiply already happened at dequant
                scores = tl.dot(q16, tl.trans(k)) * sm_scale
            else:
                scores = tl.dot(q16, tl.trans(k).to(tl.float16)) * sm_scale
            # per-lane causal + tile + pad-lane mask, v2's -inf semantics
            rmask = (offs_n[None, :] < tl.minimum(ends[:, None], split_end)) & (
                lane_ok[:, None] & nmask[None, :]
            )
            scores = tl.where(rmask, scores, -float("inf"))
            m_new = tl.maximum(m, tl.max(scores, 1))
            m_safe = tl.where(m_new == -float("inf"), 0.0, m_new)
            p = tl.exp(scores - m_safe[:, None])
            alpha = tl.exp(m - m_safe)
            lrow = lrow * alpha + tl.sum(p, 1)
            if (K2 and not V4) or (K3 and V4):
                acc = acc * alpha[:, None] + tl.dot(p.to(tl.float16), v)
            else:
                acc = acc * alpha[:, None] + tl.dot(p.to(tl.float16), v.to(tl.float16))
            m = m_new

    safe_l = tl.where(lrow > 0.0, lrow, 1.0)
    out = acc / safe_l[:, None]
    lse = tl.where(lrow > 0.0, m + tl.log(safe_l), -float("inf"))
    base = (
        (g * R_TILE + row_b) * stride_mid_b
        + (hk * N_REP + rep) * stride_mid_h
        + sid * stride_mid_s
    )
    tl.store(mid_ptr + base[:, None] + offs_d[None, :], out, mask=lane_ok[:, None])
    tl.store(mid_ptr + base + D, lse, mask=lane_ok)


@triton.jit
def _mx_decode_combine(
    mid_ptr,
    out_ptr,
    stride_mid_b,
    stride_mid_h,
    stride_mid_s,
    stride_o_b,
    stride_o_h,
    D: tl.constexpr,
    NUM_SPLITS: tl.constexpr,
    BLOCK_S: tl.constexpr,  # split-chunk tile (32 — SLM law, NOT pow2(NUM_SPLITS))
):
    # Stage 2: log-sum-exp weighted combine of the split partials.
    # out = sum_s w_s * (acc_s/l_s) / sum_s w_s with w_s = exp(lse_s -
    # max_s lse_s) — the standard flash-decoding split reduction; empty
    # splits carry lse=-inf -> w=0; an all-empty sequence (l_sum=0)
    # reduces to defined zeros (v1 zero-seq semantics).
    #
    # Chunked form: NUM_SPLITS runs to 256 on the dot lane, and a
    # (NUM_SPLITS, D) tile blows SLM past 32 splits — so the reduction
    # runs as a running (m, l, acc) over 32-split chunks. One chunk
    # (the 32-split cap of the v2 lane) is the single-pass math
    # verbatim: init m=-inf/l=0/acc=0 makes the first-chunk update
    # collapse to the direct form.
    b = tl.program_id(0)
    hq = tl.program_id(1)
    offs_d = tl.arange(0, D)
    base = b * stride_mid_b + hq * stride_mid_h
    m_run = -float("inf")
    l_run = 0.0
    acc_run = tl.zeros((D,), dtype=tl.float32)
    for s0 in range(0, NUM_SPLITS, BLOCK_S):
        offs_s = s0 + tl.arange(0, BLOCK_S)
        smask = offs_s < NUM_SPLITS
        m = tl.load(
            mid_ptr + base + offs_s * stride_mid_s + D,
            mask=smask,
            other=-float("inf"),
        )
        m_new = tl.maximum(m_run, tl.max(m, 0))
        # exp(-inf - (-inf)) = nan: clamp the anchor when every split
        # so far is empty.
        safe = tl.where(m_new == -float("inf"), 0.0, m_new)
        w = tl.exp(m - safe)
        w_run = tl.exp(m_run - safe)
        accs = tl.load(
            mid_ptr + base + offs_s[:, None] * stride_mid_s + offs_d[None, :],
            mask=smask[:, None],
            other=0.0,
        )
        acc_run = acc_run * w_run + tl.sum(w[:, None] * accs, axis=0)
        l_run = l_run * w_run + tl.sum(w, 0)
        m_run = m_new
    out = acc_run / tl.where(l_run > 0.0, l_run, 1.0)
    tl.store(out_ptr + b * stride_o_b + hq * stride_o_h + offs_d, out)


_MX_SPLIT_MAX = 32  # parity with max_num_kv_splits
_mid_cache: dict = {}

# Per-format (BLOCK_N, num_warps, num_stages, shift_flavor) measured at
# the target geometry (D=256, HK=4, Hq=24): BLOCK_N=32 wins every serve
# cell and the per-q-head v2 grid beats a GQA-batched walk at B>1 (a
# GQA N_REP unroll spills at BLOCK_N=64/D=256). Flavor law: both
# formats unpack "join" — the interleave matching the store pack.
# Warps: mxfp8 4 (e4m3 K, lighter V leg), mxfp4 8 (double e2m1).
_MX_TUNE = {
    "mxfp8": (32, 4, 2, False),
    "mxfp4": (32, 8, 2, False),
}

# Deep-split tune for the dot lane ONLY: the split cap (256) plus the
# adaptive >= TILE_FLOOR serial-tile rule in-kernel; flavor follows
# _MX_TUNE's per-format law. BLOCK_N=64 is refuted at every cell (the
# double-N tile's extra register pressure re-climbs the spill slope);
# BN=32 with the adaptive cap is the winner. The table mirrors
# _MX_TUNE's BN=32 warps law.
_V5_SPLIT_DEFAULT = 256
_V5_TUNE = {
    "mxfp8": (32, 4, 2, False),
    "mxfp4": (32, 8, 2, False),
}


def _split_launch(
    stage1,
    grid_heads,
    q: torch.Tensor,
    cache: torch.Tensor,
    block_tables: torch.Tensor,
    seq_lens: torch.Tensor,
    sm_scale: float,
    block_size: int,
    block_n: int,
    shift: bool,
    window: int,
    num_warps: int,
    num_stages: int,
) -> torch.Tensor:
    """Shared split-KV launcher (stage 1 + stage 2). The mid buffer is
    cached per (B, Hq, splits, D, device) — allocated once per shape on
    the eager warmup and reused (graph law: no allocation inside a
    capture). Stage 1 runs at (B, grid_heads, _MX_SPLIT_MAX) and the
    combine at (B, Hq); the mid layout is shared."""
    bsz, hq, d = q.shape
    hk = cache.shape[2]
    sb = cache.shape[-1]
    want = {f: slot_bytes(d, f) for f in ("mxfp8", "mxfp4")}
    fmt = next(f for f, w in want.items() if w == sb)
    out = torch.empty_like(q)
    key = (bsz, hq, _MX_SPLIT_MAX, d, str(q.device))
    mid = _mid_cache.get(key)
    if mid is None:
        mid = torch.empty(
            bsz, hq, _MX_SPLIT_MAX, d + 1, dtype=torch.float32, device=q.device
        )
        _mid_cache[key] = mid
    stage1[(bsz, grid_heads, _MX_SPLIT_MAX)](
        q,
        cache,
        block_tables,
        seq_lens,
        mid,
        sm_scale,
        q.stride(0),
        q.stride(1),
        mid.stride(0),
        mid.stride(1),
        mid.stride(2),
        block_tables.stride(0),
        cache.stride(0),
        cache.stride(1),
        cache.stride(2),
        D=d,
        N_GROUPS=d // 32,
        K4=fmt == "mxfp4",
        V4=fmt == "mxfp4",
        N_REP=hq // hk,
        BLOCK_SIZE=block_size,
        BLOCK_N=block_n,
        NUM_SPLITS=_MX_SPLIT_MAX,
        SHIFT=shift,
        WINDOW=window,
        num_warps=num_warps,
        num_stages=num_stages,
    )
    _mx_decode_combine[(bsz, hq)](
        mid,
        out,
        mid.stride(0),
        mid.stride(1),
        mid.stride(2),
        out.stride(0),
        out.stride(1),
        D=d,
        NUM_SPLITS=_MX_SPLIT_MAX,
        BLOCK_S=triton.next_power_of_2(_MX_SPLIT_MAX),
        num_warps=1,
    )
    return out


def _mx_decode_v2(
    q: torch.Tensor,
    cache: torch.Tensor,
    block_tables: torch.Tensor,
    seq_lens: torch.Tensor,
    sm_scale: float,
    block_size: int,
    block_n: int,
    shift: bool,
    window: int = 0,
    num_warps: int = 4,
    num_stages: int = 2,
) -> torch.Tensor:
    """Split-KV decode (per-q-head stage 1). Tuning surface: see the
    module header and _MX_TUNE."""
    hq = q.shape[1]
    return _split_launch(
        _mx_decode_split, hq, q, cache, block_tables, seq_lens, sm_scale,
        block_size, block_n, shift, window, num_warps, num_stages,
    )


def mx_decode_rows_dot(
    q: torch.Tensor,
    cache: torch.Tensor,
    block_tables: torch.Tensor,
    limits: torch.Tensor,
    sm_scale: float,
    block_size: int | None = None,  # None = the cache's own page
    block_n: int | None = None,
    num_warps: int | None = None,
    num_stages: int | None = None,
    r_tile: int = 4,
) -> torch.Tensor:
    """Verify-row decode through tl.dot — (M_PAD, D) @ (D, BLOCK_N) fp16
    operands, f32 accumulate; M packs the r_tile verify rows x N_REP
    q-heads of one kv-head (real lanes padded to the next power of two
    for the tl.arange law; MMA wants >= 16). q [R, Hq, D]; block_tables
    [G, max_blocks] one row per group; limits [R] per-row causal
    limits. Returns [R, Hq, D]. Numerics: fp16 operand products with
    f32 accumulation (gate d <= 2e-3 vs per-row v2)."""
    if block_size is None:
        # The cache's OWN page: a fixed 64 default walked page-128 pools
        # HALF-page at seq_len>64 (block bt[j//64], pos j%64 — wrong
        # rows / off-table walks). Explicit-page callers unchanged.
        block_size = cache.shape[1]
    r, hq, d = q.shape
    if r % r_tile != 0:
        raise ValueError(f"rows ({r}) not a multiple of r_tile ({r_tile})")
    g = r // r_tile
    hk = cache.shape[2]
    if hq % hk != 0:
        raise ValueError(f"Hq ({hq}) not a multiple of Hk ({hk})")
    n_rep = hq // hk
    sb = cache.shape[-1]
    want = {f: slot_bytes(d, f) for f in ("mxfp8", "mxfp4")}
    fmt = next(f for f, w in want.items() if w == sb)
    # The dot lane runs its OWN tune and its OWN split cap (256, the
    # adaptive >= TILE_FLOOR serial-tile rule in-kernel).
    bn_t, nw_t, ns_t, sh_t = _V5_TUNE[fmt]
    block_n = bn_t if block_n is None else block_n
    num_warps = nw_t if num_warps is None else num_warps
    num_stages = ns_t if num_stages is None else num_stages
    shift = sh_t if _SHIFT is None else _SHIFT
    splits = _V5_SPLIT_DEFAULT
    # Deep-split floor, pinned at the measured winner 2: the packed
    # K2/K3 lanes cut the per-tile ALU cost, and deep splits REMOVE
    # serial bt->slot->gather chain tiles instead of pipelining them
    # (no in-language prefetch on this lane). The kernel constexpr
    # signature keeps its own default; this launcher value is the
    # operative one.
    tfl = 2
    # K2 packed-fp16 dequant lane — ON (see the module header).
    k2 = True
    # K3 e2m1 fast-unpack lane — ON, independent of K2 so A/Bs
    # attribute cleanly.
    k3 = True
    out = torch.empty_like(q)
    key = (r, hq, splits, d, str(q.device))
    mid = _mid_cache.get(key)
    if mid is None:
        mid = torch.empty(
            r, hq, splits, d + 1, dtype=torch.float32, device=q.device
        )
        _mid_cache[key] = mid
    m_lanes = r_tile * n_rep
    kernel = _mx_decode_split_dot
    kernel[(g, hk, splits)](
        q,
        cache,
        block_tables,
        limits,
        mid,
        sm_scale,
        q.stride(0),
        q.stride(1),
        mid.stride(0),
        mid.stride(1),
        mid.stride(2),
        block_tables.stride(0),
        cache.stride(0),
        cache.stride(1),
        cache.stride(2),
        D=d,
        N_GROUPS=d // 32,
        K4=fmt == "mxfp4",
        V4=fmt == "mxfp4",
        R_TILE=r_tile,
        N_REP=n_rep,
        M_LANES=m_lanes,
        M_PAD=triton.next_power_of_2(m_lanes),
        BLOCK_SIZE=block_size,
        BLOCK_N=block_n,
        NUM_SPLITS=splits,
        SHIFT=shift,
        TILE_FLOOR=tfl,
        K2=k2,
        K3=k3,
        num_warps=num_warps,
        num_stages=num_stages,
    )
    _mx_decode_combine[(r, hq)](
        mid,
        out,
        mid.stride(0),
        mid.stride(1),
        mid.stride(2),
        out.stride(0),
        out.stride(1),
        D=d,
        NUM_SPLITS=splits,
        BLOCK_S=32,
        num_warps=1,
    )
    return out


def mx_decode(
    q: torch.Tensor,
    cache: torch.Tensor,
    block_tables: torch.Tensor,
    seq_lens: torch.Tensor,
    sm_scale: float,
    block_size: int | None = None,  # None = the cache's own page
    block_n: int | None = None,
    num_warps: int | None = None,
    num_stages: int | None = None,
    sliding_window: int | None = None,  # windowed decode floor (0 = off)
) -> torch.Tensor:
    """Host wrapper. q [B, Hq, D] fp32 device; cache uint8 paged
    [num_blocks, block_size, Hk, slot_bytes(fmt)] (format inferred from
    slot width, layout law); block_tables int32 [B, max_blocks];
    seq_lens int32 [B]. Returns [B, Hq, D] fp32.

    block_n/num_warps/num_stages default to the per-format _MX_TUNE
    winners (None); explicit values override — the tuning face for the
    offline harness. Unpack flavor: the per-format table unless the
    module's _SHIFT attribute is set.
    """
    if block_size is None:
        # The cache's OWN page: a fixed 64 default walked page-128 pools
        # HALF-page at seq_len>64 (block bt[j//64], pos j%64 — wrong
        # rows / off-table walks). Explicit-page callers unchanged.
        block_size = cache.shape[1]
    sb = cache.shape[-1]
    d = q.shape[-1]
    want = {f: slot_bytes(d, f) for f in ("mxfp8", "mxfp4")}
    fmt = next(f for f, w in want.items() if w == sb)
    bn_t, nw_t, ns_t, sh_t = _MX_TUNE[fmt]
    block_n = bn_t if block_n is None else block_n
    num_warps = nw_t if num_warps is None else num_warps
    num_stages = ns_t if num_stages is None else num_stages
    # flavor: per-format table; the module's _SHIFT attribute overrides
    shift = sh_t if _SHIFT is None else _SHIFT
    launch = _mx_decode_v2
    return launch(
        q, cache, block_tables, seq_lens, sm_scale, block_size, block_n,
        shift, int(sliding_window or 0), num_warps, num_stages,
    )

