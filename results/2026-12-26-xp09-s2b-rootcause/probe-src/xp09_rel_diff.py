# The S2B residual's final attribution census (law 13: the cause from
# the caps' own bytes, 2026-12-26). The weight solve proved the engine's
# output = the proven V population with sum-1 weights within ~0.2% of
# my softmax (best_f=1.0, res_ext~=res_lim, w_sum=1 on ALL pairs) --
# the engine's attention is mine. The remaining S2B maxdiff
# (0.0647 m8 / 0.1183 m4, ABS) must then be a small RELATIVE weight
# class amplified by the V magnitude. The candidate: the v5 lane's
# P-cast-to-fp16 (decode.py:466-468, the S3-v5 class 2.343e-03 /
# 2.540e-03) -- which requires BOTH lanes to have ridden v5, i.e. the
# verify steps were BATCHED >= _V5_G_MIN=8 requests (my single-request
# assumption was the authoring defect; the dispatch is
#   v5 iff fmt==mxfp8 or len(split_rows) >= 8   mxfp_attn.py:601-608).
# PRE-DECLARED CRITERIA:
#   (1) batch = len(query_start_loc)-1 == q_rows/4 >= 8 on the captured
#       verify calls -> m4 rode v5 (the dispatch read amended);
#   (2) rel diff ||out-ref||/||out|| lands in the S3-v5 band
#       (~2.3-2.6e-3) on BOTH lanes -> the S2B abs residual fully
#       attributed: the fp16-P class x the V magnitude; the engine is
#       CORRECT to its declared kernel class and the S2B stage's
#       ABSOLUTE atol was the wrong gate (a V-scale-amplified term);
#   (3) rel diff >> 3e-3 -> a further term remains (the next census).
import sys

sys.path.insert(0, "/opt/xp09probe")

import torch  # noqa: E402

import xp09_probe_compare as cmp  # noqa: E402
from vllm.v1.attention.ops.mxfp_kv import quant as mxq  # noqa: E402


def main() -> int:
    cap_dir = sys.argv[1] if len(sys.argv) > 1 else "/caps"
    _, prefills = cmp._load_caps(cap_dir)
    print(f"REL_DIFF captures={len(prefills)}")
    g_abs = 0.0
    g_rel = 0.0
    g_vnorm = 0.0
    batch_min = 10 ** 9
    for path, c in prefills:
        name = path.rsplit("/", 1)[-1]
        meta = c["meta"]
        bs = int(c["cache_shape"][1])
        seq_lens = cmp._pair(meta["seq_lens"])
        qsl = cmp._pair(meta["query_start_loc"])
        q_len = int(qsl[1]) - int(qsl[0])
        cached_len = int(seq_lens[0]) - q_len
        if cached_len <= 0:
            continue
        batch = len(qsl) - 1
        q = c["query"]
        q_rows = int(q.shape[0])
        batch_min = min(batch_min, batch)
        d = int(q.shape[-1])
        fmt = c["fmt"]
        hk = int(c["cache_shape"][2])
        n_rep = int(q.shape[1]) // hk
        scale = float(c["scale"])
        # the pop=rt reference (the fixed S2B population), request 0
        ref_k, ref_v = cmp._ref_rows(
            c["pool"], fmt, d, hk, cached_len, bs, meta["block_table"][0])
        enc = mxq.encode_mxfp8 if fmt == "mxfp8" else mxq.encode_mxfp4
        kpay, kcode = enc(c["key"][:q_len])
        vpay, vcode = enc(c["value"][:q_len])
        k_fresh, v_fresh = mxq.decode_kv(
            torch.cat([kpay, kcode], dim=-1),
            torch.cat([vpay, vcode], dim=-1), fmt, d)
        k_full = torch.cat([ref_k, k_fresh.double()], dim=0)
        v_full = torch.cat([ref_v, v_fresh.double()], dim=0)
        out = c["output"]
        qd = q.double()
        absd = 0.0
        reld = 0.0
        for r in range(min(cmp.S2B_ROWS, q_len)):
            for h in range(int(q.shape[1])):
                kvh = h // n_rep
                lim = cached_len + r + 1
                scores = (k_full[:lim, kvh] @ qd[r, h]) * scale
                ref = torch.softmax(scores, dim=0) @ v_full[:lim, kvh]
                dd = float((out[r, h].double() - ref).norm())
                on = float(out[r, h].double().norm())
                absd = max(absd, dd)
                if on > 0:
                    reld = max(reld, dd / on)
        vnorm = float(v_full.norm(dim=-1).max())
        g_abs = max(g_abs, absd)
        g_rel = max(g_rel, reld)
        g_vnorm = max(g_vnorm, vnorm)
        print(f"REL_CAP {name} batch={batch} q_rows={q_rows} "
              f"abs_max={absd:.6g} rel_max={reld:.6g} "
              f"out_row_norm={float(out[0, 0].double().norm()):.4g} "
              f"v_row_norm_max={vnorm:.4g}")
    print(f"REL_SUMMARY captures={len(prefills)} batch_min={batch_min} "
          f"abs_max={g_abs:.6g} rel_max={g_rel:.6g} "
          f"v_row_norm_max={g_vnorm:.4g}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
