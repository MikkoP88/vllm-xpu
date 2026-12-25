# Redaction: P4 posture bank (2026-12-25)

The fetched bytes were censused before staging (every IPv4 form, per
file, per class). Docker gateway and Docker IP forms were replaced by
the masked literals `<docker-gw>` and `<docker-ip>`, and one NEW
address class this leg surfaced was masked with `<rig-addr>`: the rig
address itself, present in the probdraft cell alone -- seven
`RustFrontend` access_log lines at 03:53:40 plus their snapshot
copies, every one a `GET /v1/models` identity probe from the pool's
reach through the host LAN address, no generations, a benign external
load the ablation logs never carried. The three masks were applied
byte-exactly to the twenty serve/snap files under
`results/2026-12-25-p4-posture-run7n/d35-p4-posture-run7n-1/`:

| File | Gateway forms | IP forms | Rig forms | Delta (bytes) |
| --- | --- | --- | --- | --- |
| cell-allon/serve.log | 34 | 1 | 0 | +35 |
| cell-allon/serve_snap_p1.txt | 13 | 1 | 0 | +14 |
| cell-allon/serve_snap_p2.txt | 24 | 1 | 0 | +25 |
| cell-allon/serve_snap_p3.txt | 34 | 1 | 0 | +35 |
| cell-block64/serve.log | 32 | 1 | 0 | +33 |
| cell-block64/serve_snap_p1.txt | 12 | 1 | 0 | +13 |
| cell-block64/serve_snap_p2.txt | 22 | 1 | 0 | +23 |
| cell-block64/serve_snap_p3.txt | 32 | 1 | 0 | +33 |
| cell-capture320/serve.log | 32 | 1 | 0 | +33 |
| cell-capture320/serve_snap_p1.txt | 12 | 1 | 0 | +13 |
| cell-capture320/serve_snap_p2.txt | 22 | 1 | 0 | +23 |
| cell-capture320/serve_snap_p3.txt | 32 | 1 | 0 | +33 |
| cell-probdraft/serve.log | 33 | 1 | 7 | +34 |
| cell-probdraft/serve_snap_p1.txt | 12 | 1 | 0 | +13 |
| cell-probdraft/serve_snap_p2.txt | 22 | 1 | 0 | +23 |
| cell-probdraft/serve_snap_p3.txt | 33 | 1 | 7 | +34 |
| cell-ssmfp16/serve.log | 32 | 1 | 0 | +33 |
| cell-ssmfp16/serve_snap_p1.txt | 12 | 1 | 0 | +13 |
| cell-ssmfp16/serve_snap_p2.txt | 22 | 1 | 0 | +23 |
| cell-ssmfp16/serve_snap_p3.txt | 32 | 1 | 0 | +33 |

The replacement was count-asserted and byte-exact: 499 gateway
forms, 20 IP forms and 14 rig forms in total, total
byte delta +519 (each Docker mask literal is one byte longer
than the form it replaces; the rig mask is length-neutral), line
counts unchanged, and all native CR bytes preserved (151
per file in the capture320 family, 246 in probdraft,
244 in block64, 244 in ssmfp16,
150 in allon). No other fetched file was changed: the
bank-time manifest proof holds exactly 99 of the host manifest's 119
lines digesting true, the 20 mismatches being precisely the masked
set. The raw serve-log digests are retained in the bank's
`raw-serve-log-md5.txt`; the host manifest remains the pre-redaction
provenance record, so the twenty masked files intentionally differ
from it. The loopback and bind-all forms in the serve logs are not
host addresses and required no mask.
