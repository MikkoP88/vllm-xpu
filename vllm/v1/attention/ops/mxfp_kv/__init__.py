# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""MX (OCP microscaling) KV-cache kernels for `mxfp8` and
`mxfp4`: fused quantize+pack+scatter store, split-KV paged decode,
and bulk prefix dequant.

The byte geometry lives in `layout`; `quant` is the
bit-exact PyTorch reference every Triton kernel here must round-trip.
"""
