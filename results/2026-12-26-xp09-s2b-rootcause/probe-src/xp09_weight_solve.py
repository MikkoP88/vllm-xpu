# The engine's implied attention weights, solved from the caps' own
# bytes (law 13: the S2B residual 0.0647 m8 / 0.1183 m4 derived to its
# cause BEFORE any further reference change, 2026-12-26). Everything
# else is proven: the kernel (S3: v2 exact 5e-06 vs this reference),
# the limits (the census: delta=0 on all 40 captures, both forms
# byte-identical), the population (pop=rt collapsed the dominant term
# 10-19x), the GQA mapping (blocked hk*N_REP+rep == h//n_rep, the
# kernel's own bytes), the metadata (S4). The one unproven link: WHAT
# attention the engine actually computed. This solve reads it:
#   out[r,h] == w @ V_win  for SOME w (V = the proven population).
#   (a) lstsq residual ~0  -> the engine's attention IS over this V:
#       compare w vs my softmax; a scale-grid fit names any scale
#       divergence (self-consistent stages were blind to it).
#   (b) residual large with the lim-basis but ~0 with the EXTENDED
#       basis (lim + the next-draft pre-allocated positions the impl's
#       own comment names) -> the engine's real window is LONGER: the
#       window cause, proven from the bytes.
#   (c) residual large on every basis -> the V population itself is
#       still wrong somewhere: the next census targets V per position.
import sys

sys.path.insert(0, "/opt/xp09probe")

import torch  # noqa: E402

import xp09_probe_compare as cmp  # noqa: E402
from vllm.v1.attention.ops.mxfp_kv import quant as mxq  # noqa: E402

EXT = 4  # basis extension beyond the true extent: the next-draft
# pre-allocated slots (the allocator headroom class) + 1 slack.
FGRID = [0.25, 0.5, 0.75, 0.9, 0.95, 0.99, 1.0, 1.01, 1.05, 1.1,
         1.25, 1.5, 2.0, 4.0]


def _basis_and_scores(c, n_tok_ext: int):
    """The proven V population over 0..n_tok_ext-1 + the raw scores
    per (row, head) under the engine limits."""
    meta = c["meta"]
    bs = int(c["cache_shape"][1])
    seq_len = int(cmp._pair(meta["seq_lens"])[0])
    qsl = cmp._pair(meta["query_start_loc"])
    q_len = int(qsl[1]) - int(qsl[0])
    cached_len = seq_len - q_len
    q = c["query"].double()
    hq, d = int(q.shape[1]), int(q.shape[-1])
    fmt = c["fmt"]
    hk = int(c["cache_shape"][2])
    n_rep = hq // hk
    enc = mxq.encode_mxfp8 if fmt == "mxfp8" else mxq.encode_mxfp4
    kpay, kcode = enc(c["key"][:q_len])
    vpay, vcode = enc(c["value"][:q_len])
    k_fresh, v_fresh = mxq.decode_kv(
        torch.cat([kpay, kcode], dim=-1),
        torch.cat([vpay, vcode], dim=-1), fmt, d)
    # clamp the extended basis to the request's own block-table extent:
    # the next-draft pre-allocated slots may live in blocks beyond the
    # bt row -- positions past the walk are unreachable by construction.
    bt_row = meta["block_table"][0]
    n_tok_ext = min(n_tok_ext, len(cmp._pair(bt_row)) * bs)
    k_all, v_all = cmp._ref_rows(
        c["pool"], fmt, d, hk, n_tok_ext, bs, bt_row)
    k_full = torch.cat([k_all[:cached_len], k_fresh.double(),
                        k_all[cached_len + q_len:]], dim=0)
    v_full = torch.cat([v_all[:cached_len], v_fresh.double(),
                        v_all[cached_len + q_len:]], dim=0)
    scale = float(c["scale"])
    return (k_full, v_full, q, hq, d, hk, n_rep, scale, cached_len,
            q_len, seq_len)


def main() -> int:
    cap_dir = sys.argv[1] if len(sys.argv) > 1 else "/caps"
    _, prefills = cmp._load_caps(cap_dir)
    print(f"WEIGHT_SOLVE captures={len(prefills)}")
    agg = {"res_lim": 0.0, "res_ext": 0.0, "wp": 0.0, "best_f_bad": 0,
           "n": 0, "w_sum_bad": 0}
    for path, c in prefills:
        name = path.rsplit("/", 1)[-1]
        meta = c["meta"]
        seq_len = int(cmp._pair(meta["seq_lens"])[0])
        qsl = cmp._pair(meta["query_start_loc"])
        q_len = int(qsl[1]) - int(qsl[0])
        cached_len = seq_len - q_len
        if cached_len <= 0:
            continue
        sm = cmp._pair(meta["slot_mapping"])[:q_len]
        bt_t = torch.tensor(cmp._pair(meta["block_table"][0]),
                            dtype=torch.int64)
        # the engine limits (proven == mine: delta=0)
        lim = [cached_len + r + 1 for r in range(q_len)]
        k_full, v_full, q, hq, d, hk, n_rep, scale, _, _, _ = \
            _basis_and_scores(c, seq_len + EXT)
        out = c["output"]
        worst = []
        for r in range(q_len):
            for h in range(hq):
                kvh = h // n_rep
                lim_r = lim[r]
                v_win = v_full[:lim_r, kvh]          # [lim, d]
                o = out[r, h].double()
                w_lim, *_ = torch.linalg.lstsq(
                    v_win.T, o.unsqueeze(1))
                w_lim = w_lim.squeeze(1)
                res_lim = float((o - w_lim @ v_win).norm())
                v_ext = v_full[:lim_r + EXT, kvh]
                w_ext, *_ = torch.linalg.lstsq(
                    v_ext.T, o.unsqueeze(1))
                w_ext = w_ext.squeeze(1)
                res_ext = float((o - w_ext @ v_ext).norm())
                # my softmax weights + the scale grid fit
                s = (k_full[:lim_r, kvh] @ q[r, h]) * scale
                p = torch.softmax(s, dim=0)
                wp = float((w_lim - p).norm() / max(1.0, p.norm()))
                onorm = float(o.norm())
                best_f, best_d = 1.0, wp
                for f in FGRID:
                    pf = torch.softmax(s * f, dim=0)
                    df = float((w_lim - pf).norm())
                    if df < best_d:
                        best_f, best_d = f, df
                agg["res_lim"] = max(agg["res_lim"], res_lim / onorm)
                agg["res_ext"] = max(agg["res_ext"], res_ext / onorm)
                agg["wp"] = max(agg["wp"], wp)
                agg["n"] += 1
                if best_f != 1.0:
                    agg["best_f_bad"] += 1
                if abs(float(w_lim.sum()) - 1.0) > 0.05:
                    agg["w_sum_bad"] += 1
                worst.append((res_lim / onorm, r, h, res_ext / onorm,
                              wp, best_f, float(w_lim.sum())))
        worst.sort(reverse=True)
        top = worst[0]
        print(f"WEIGHT_CAP {name} worst_res_lim={top[0]:.4g} r={top[1]} "
              f"h={top[2]} res_ext={top[3]:.4g} wp={top[4]:.4g} "
              f"best_f={top[5]} w_sum={top[6]:.4g}")
    print(f"WEIGHT_SUMMARY pairs={agg['n']} res_lim_max={agg['res_lim']:.4g} "
          f"res_ext_max={agg['res_ext']:.4g} wp_max={agg['wp']:.4g} "
          f"best_f_nonunity={agg['best_f_bad']} w_sum_bad={agg['w_sum_bad']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
