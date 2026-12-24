# Redaction: P4 ablation bank (2026-12-24)

The fetched bytes were censused before staging. No rig-address or
pool-address form was present. Docker gateway and Docker IP forms were
replaced by the masked literals `<docker-gw>` and `<docker-ip>` in the
eight serve/snap files under
`results/2026-12-24-p4-ablation-run7n/d35-p4-ablation-run7n-1/`:

| File | Gateway forms | IP forms | Delta (bytes) |
| --- | --- | --- | --- |
| cell-k3/serve.log | 32 | 1 | +33 |
| cell-k3/serve_snap_p1.txt | 12 | 1 | +13 |
| cell-k3/serve_snap_p2.txt | 22 | 1 | +23 |
| cell-k3/serve_snap_p3.txt | 32 | 1 | +33 |
| cell-k0/serve.log | 32 | 1 | +33 |
| cell-k0/serve_snap_p1.txt | 12 | 1 | +13 |
| cell-k0/serve_snap_p2.txt | 22 | 1 | +23 |
| cell-k0/serve_snap_p3.txt | 32 | 1 | +33 |

The replacement was count-asserted and byte-exact: 196 gateway forms and
8 IP forms in total, total byte delta +204, line counts unchanged, and
all native CR bytes preserved (247 in cell-k3/serve.log, 105 in
cell-k0/serve.log). No other fetched file was changed. The raw serve-log
digests are retained in the bank's `raw-serve-log-md5.txt`; the host
manifest remains the pre-redaction provenance record, so the eight
masked files intentionally differ from it. The loopback and bind-all
forms in the serve logs are not host addresses and required no mask.
