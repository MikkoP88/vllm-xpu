# Redaction: P4 image-B ladder bank (2026-12-26)

The fetched bytes were censused before staging (every IPv4 form,
per file, per class), inheriting the COMPLETE mask set of the
xp2324 bank's post-follow-up state (rig, pool, docker-ip,
docker-gw). Four classes were found and each was replaced
byte-exactly with the banked tokens:

- the rig address, length-neutrally masked as `<rig-addr>` — the
  `RustFrontend` access_log lines in the bench-boot serve log (the
  pool's identity probes reaching through the host LAN,
  `GET /v1/models` only, no generations), and the EngineCore's own
  `mq_connect_ip` lines in the suites log (that run's engine used
  the host network, so the leader line carries the host form);
- the probe client octet masked as `10.100.8.<client>`;
- the EngineCore's own container-bridge `mq_connect_ip` form masked
  as `<docker-ip>` (+1 per form);
- the Docker bridge gateway form — the client's address as the
  serve logs see it inside the container — masked as `<docker-gw>`
  (+1 per form).

| File | Rig | Pool | Docker-ip | Docker-gw | Delta (bytes) |
| --- | --- | --- | --- | --- | --- |
| ib-xp20-on/.../b/serve.log | 7 | 6 | 1 | 71 | +114 |
| ib-xp20-on/.../a/serve.log | 0 | 0 | 1 | 28 | +29 |
| ib-mx8-online/.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| ib-mx4-online/.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| ib_suites_20261225.log | 3 | 0 | 0 | 0 | +0 |

The replacement was count-asserted and byte-exact: 10 rig forms, 6
pool forms, 4 bridge-ip forms and 99 gateway forms in total, total
byte delta +145 (the rig mask is length-neutral, each pool mask +7
— the single-digit client octet — each bridge/gateway mask +1), line
counts unchanged, and all native CR bytes preserved (244/246/243/
243 in the four serve logs, 3676 in the suites log). No other
fetched file was changed: the bank's `fetch-manifest-md5.txt` holds
the full pre-redaction census of all 213 leg files, and the five
masked files intentionally differ from it — their raw digests are
retained in `raw-masked-file-md5.txt`. The loopback (`127.0.0.1`)
and bind-all forms in the serve logs are not host addresses and
required no mask. The HF token never appears in any fetched byte
(censused rig-side before the transfer, mode-600 at
`/root/.config/vllm-xpu/hf_token`).
