# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""XP-09 probe hook: the in-engine capture instrument for the KV
round-trip probe (the open question's rung).

Installs itself via PYTHONPATH sitecustomize (the exec-hook class —
TEST code, never a runtime-file edit) in EVERY engine process, wraps
`MxfpAttentionImpl._store_kv` and `_prefill_attention` at class
level, and saves the eager calls' real inputs/outputs to .pt files
for the compare phase.

CAPTURE-SAFETY LAW: serving decode/verify steps replay inside XPU
graphs — a wrapper doing .cpu() there would poison the replay (the
pageable-H2D-under-capture class). The hook captures only EAGER
calls: guarded by torch.xpu.is_current_stream_capturing when the
API exists, else only prefill-shaped calls (n_tokens > 16, the
declared fallback). The eager surfaces are the real-data surfaces:
chunked-prefill stores and continuation-prefill calls never replay.

NEVER-RAISE LAW: the original method always runs; every capture path
is try/except'd to a hook.log line — an instrument defect must
never burn a launch. Inert without XP09_PROBE_DIR.
"""

from __future__ import annotations

import importlib.abc
import os
import sys
import time
import traceback

try:
    import torch
except Exception:  # no torch at interpreter start: nothing to wrap yet
    torch = None  # type: ignore[assignment]

_TARGET = "vllm.v1.attention.backends.mxfp_attn"
_DIR = os.environ.get("XP09_PROBE_DIR", "")
_BUDGET = {
    "store": int(os.environ.get("XP09_PROBE_MAX_STORE", "6")),
    "prefill": int(os.environ.get("XP09_PROBE_MAX_PREFILL", "3")),
}
# The flash-population reservation (the capture leg): when set, a call
# must exceed this q_len to spend budget. The verify split rows
# (q_len = k+1 <= 8) and the per-row synth band (q <= 128) are then
# structurally excluded -- a bare prefill budget fills on the battery
# face's verify calls before the bench's multi-k chunks ever run (the
# probe-era lesson, banked with the S2B root-cause).
_MIN_Q = int(os.environ.get("XP09_PROBE_MIN_Q", "0"))
_COUNTS = {"store": 0, "prefill": 0}
_WRAPPED = False
# Per-worker identity for capture file names (TP2: both workers land
# captures in the shared dir — the pid keeps the sets disjoint).
_PID = os.getpid()

# The TQ metadata tensor fields the compare phase cross-checks (S4).
_META_FIELDS = (
    "block_table",
    "seq_lens",
    "query_start_loc",
    "slot_mapping",
    "max_query_len",
    "max_seq_len",
    "query_start_loc_cpu",
    "seq_lens_cpu",
)


def _log(msg: str) -> None:
    if not _DIR:
        return
    try:
        with open(os.path.join(_DIR, "hook.log"), "a", newline="\n") as f:
            f.write(
                f"pid={_PID} t={time.strftime('%H:%M:%SZ', time.gmtime())} {msg}\n"
            )
    except Exception:
        pass


def _eager(n_tok: int) -> bool:
    """True only when capturing inputs here cannot poison a replay."""
    if torch is None:
        return False
    try:
        api = getattr(torch.xpu, "is_current_stream_capturing", None)
        if api is not None:
            return not api()
    except Exception:
        pass
    # API unavailable: the declared fallback — prefill-shaped calls
    # (chunked prefill runs eager; decode/verify shapes replay).
    return n_tok > 16


def _blocks_from_slots(slot_mapping: torch.Tensor, block_size: int) -> list[int]:
    sm = slot_mapping.detach().to("cpu")
    pos = sm[sm >= 0]
    if pos.numel() == 0:
        return []
    return sorted(set((torch.div(pos, block_size, rounding_mode="floor")).tolist()))


def _blocks_from_bt(bt_row: torch.Tensor) -> list[int]:
    ids = bt_row.detach().to("cpu").reshape(-1)
    return sorted(set(ids[ids >= 0].tolist()))


def _snap_blocks(kv_cache: torch.Tensor, blocks: list[int]) -> dict[int, torch.Tensor]:
    out: dict[int, torch.Tensor] = {}
    for b in blocks:
        out[b] = kv_cache[b].detach().to("cpu").clone()
    return out


def _save(idx: int, kind: str, payload: dict) -> None:
    path = os.path.join(_DIR, f"cap_{kind}_{idx:03d}_p{_PID}.pt")
    torch.save(payload, path)
    _log(f"CAPTURE {kind} idx={idx} file={os.path.basename(path)}")


def _begin(kind: str, n_tok: int, slots_all_negative: bool = False) -> int | None:
    """Returns the capture index, or None when this call must not
    capture (inert, budget spent, under capture, a dummy batch, or
    below the min-q gate -- an excluded call never spends budget)."""
    if not _DIR or slots_all_negative or not _eager(n_tok):
        return None
    if n_tok <= _MIN_Q:
        return None
    if _COUNTS[kind] >= _BUDGET[kind]:
        return None
    _COUNTS[kind] += 1
    return _COUNTS[kind]


# ------------------------------------------------------------------ #
# The class-level wrappers                                            #
# ------------------------------------------------------------------ #
def _wrap_store(orig):
    def _store_kv(self, key, value, kv_cache, slot_mapping, layer):
        cap = None
        pre = blocks = sm_cpu = None
        block_size = kv_cache.shape[1]
        try:
            # EAGER GATE FIRST, before ANY device read: a .cpu() inside
            # an XPU-graph replay poisons the capture (the
            # pageable-H2D-under-capture class). _eager() is host-only.
            if _DIR and _eager(key.shape[0]):
                sm_cpu = slot_mapping.detach().to("cpu")
                dummy = bool((sm_cpu < 0).all().item())
                cap = _begin("store", key.shape[0], dummy)
                if cap is not None:
                    blocks = _blocks_from_slots(slot_mapping, block_size)
                    pre = _snap_blocks(kv_cache, blocks)
        except Exception:
            _log(f"ERR store prep: {traceback.format_exc(limit=1)}")
            cap = None
        out = orig(self, key, value, kv_cache, slot_mapping, layer)
        try:
            if cap is not None:
                post = _snap_blocks(kv_cache, blocks)
                _save(
                    cap,
                    "store",
                    {
                        "kind": "store",
                        "fmt": self.mx_config.fmt,
                        "scale": self.scale,
                        "key": key.detach().to("cpu").clone(),
                        "value": value.detach().to("cpu").clone(),
                        "slot_mapping": sm_cpu.clone(),
                        "block_size": block_size,
                        "blocks": blocks,
                        "pool_pre": pre,
                        "pool_post": post,
                        "cache_shape": tuple(kv_cache.shape),
                    },
                )
        except Exception:
            _log(f"ERR store save: {traceback.format_exc(limit=1)}")
        return out

    return _store_kv


def _row0_cont(attn_metadata) -> bool:
    """Row 0's own continuation test (the impl's first-chunk law,
    per-seq): 0 < row-0 q_len < row-0 seq_len. The batch-level
    max_query_len != max_seq_len also matches a FIRST-chunk row 0
    beside another seq's continuation chunk -- the compare is row-0
    analysis, so the gate must be row 0's own chunk. Prefers the cpu
    twins (no device read); falls back to the device tensors (the
    caller's eager gate has already run)."""
    qsl = getattr(attn_metadata, "query_start_loc_cpu", None)
    if qsl is None:
        qsl = getattr(attn_metadata, "query_start_loc", None)
    sl = getattr(attn_metadata, "seq_lens_cpu", None)
    if sl is None:
        sl = getattr(attn_metadata, "seq_lens", None)
    if qsl is None or sl is None:
        return False
    q0 = int(qsl[1]) - int(qsl[0])
    s0 = int(sl[0])
    return 0 < q0 < s0


def _wrap_prefill(orig):
    def _prefill_attention(
        self,
        query,
        key,
        value,
        kv_cache,
        attn_metadata,
        Pi,
        centroids,
        PiT=None,
        layer=None,
    ):
        cap = None
        try:
            # EAGER GATE FIRST, before ANY device read (the
            # capture-safety law); _row0_cont may read device tensors
            # only after it. Prefill chunks > 512 tokens run eager by
            # the engine's own piecewise capture sizes (the banked
            # config's prefill_cudagraph_capture_token_sizes cap).
            if _DIR and _eager(query.shape[0]) and _row0_cont(attn_metadata):
                cap = _begin("prefill", query.shape[0])
        except Exception:
            _log(f"ERR prefill prep: {traceback.format_exc(limit=1)}")
            cap = None
        prep = None
        if cap is not None:
            try:
                bt = attn_metadata.block_table
                # Row 0's blocks ONLY: the compare is row-0 analysis,
                # and the full block table at bench concurrency (64
                # seqs x ~2k blocks) would snapshot gigabytes.
                blocks: list[int] = _blocks_from_bt(bt[0])
                meta = {
                    n: getattr(attn_metadata, n)
                    for n in _META_FIELDS
                    if hasattr(attn_metadata, n)
                }
                prep = {
                    "pool": _snap_blocks(kv_cache, blocks),
                    "blocks": blocks,
                    "meta": meta,
                }
            except Exception:
                _log(f"ERR prefill snap: {traceback.format_exc(limit=1)}")
                cap = None
        out = orig(
            self, query, key, value, kv_cache, attn_metadata, Pi, centroids, PiT, layer
        )
        try:
            if cap is not None:
                prep["query"] = query.detach().to("cpu").clone()
                prep["key"] = key.detach().to("cpu").clone()
                prep["value"] = value.detach().to("cpu").clone()
                prep["output"] = out.detach().to("cpu").clone()
                prep["kind"] = "prefill"
                prep["fmt"] = self.mx_config.fmt
                prep["scale"] = self.scale
                prep["cache_shape"] = tuple(kv_cache.shape)
                for n, t in list(prep["meta"].items()):
                    if torch.is_tensor(t):
                        prep["meta"][n] = t.detach().to("cpu").clone()
                _save(cap, "prefill", prep)
        except Exception:
            _log(f"ERR prefill save: {traceback.format_exc(limit=1)}")
        return out

    return _prefill_attention


def _install(mod) -> None:
    global _WRAPPED
    if _WRAPPED:
        return
    _WRAPPED = True
    try:
        impl = mod.MxfpAttentionImpl
        impl._store_kv = _wrap_store(impl._store_kv)  # type: ignore[method-assign]
        impl._prefill_attention = _wrap_prefill(  # type: ignore[method-assign]
            impl._prefill_attention
        )
        _log("WRAP MxfpAttentionImpl._store_kv+_prefill_attention")
    except Exception:
        _log(f"ERR install: {traceback.format_exc(limit=1)}")


class _Hook(importlib.abc.MetaPathFinder):
    """Prepended so the machinery asks here first; wraps the target
    module's exec_module and installs the capture wrappers after the
    real module body runs. Claims nothing else."""

    def find_spec(self, fullname, path=None, target=None):
        if fullname != _TARGET or not _DIR:
            return None
        spec = None
        for finder in sys.meta_path:
            if finder is self:
                continue
            try:
                found = finder.find_spec(fullname, path)
            except Exception:
                found = None
            if found is not None:
                spec = found
                break
        if spec is None or spec.loader is None:
            return None
        real_exec = spec.loader.exec_module

        def _exec(module):
            real_exec(module)
            _install(module)

        try:
            spec.loader.exec_module = _exec  # type: ignore[method-assign]
        except Exception:
            return spec
        return spec


def _boot() -> None:
    if not _DIR:
        return
    _log(f"INSTALL dir={_DIR} torch={getattr(torch, '__version__', 'absent')}")
    if _TARGET in sys.modules:
        _install(sys.modules[_TARGET])
        return
    sys.meta_path.insert(0, _Hook())


_boot()
