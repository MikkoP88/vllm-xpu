# Redaction: cert21-28 qwen3.8 base-lanes + MTP bank (2027-01-02)

The fetched bytes were censused before staging (every IPv4 form,
wholesale over the 10/8, 172.16/12 and 192.168/16 classes, per
file, per class). Four address classes were found across the
five serve logs the runner captures for this leg (the rows whose
faces read the serve log: boot, bench, guided, resource_proof,
mtp), all four masked with the banked forms of the earlier
certificate banks, read from their bytes:

- the docker gateway class (the access_log client of every
  host-served request) → `<docker-gw>`, one byte longer per
  form.
- the EngineCore container-bridge class → `<docker-ip>`, one
  byte longer per form, exactly one per serve log.
- the rig's own LAN address → `<rig-addr>`,
  length-neutral. Fourteen forms: seven in the bench row's
  serve log and seven in the resource-proof row's — the bench
  face ran its client on the rig host and the resource-proof
  face's access_log lines name the host address as the client
  the same way. The mask is the P4 posture bank's banked rig
  form (`results/REDACTION-2026-12-25-p4-posture-run7n.md`).
- the probing pool client of the 10.100.8 class →
  `10.100.8.<client>`, seven bytes longer per form, the
  first-three-octets-stay convention of the P0 banks
  (`results/REDACTION-2026-12-19-p0-build-spike.md`). Six
  forms, all in the bench row's log (the pool's identity probes
  reaching port 8001 between the bench runs).

| File | Rig | Pool | Bridge-ip | Gateway | Delta (bytes) |
| --- | --- | --- | --- | --- | --- |
| p10leg7/cert_21_.../a/serve.log | 0 | 0 | 1 | 2 | +3 |
| p10leg7/cert_24_.../b/serve.log | 7 | 6 | 1 | 71 | +114 |
| p10leg7/cert_26_.../c/serve.log | 0 | 0 | 1 | 5 | +6 |
| p10leg7/cert_27_.../a/serve.log | 7 | 0 | 1 | 29 | +30 |
| p10leg7/cert_28_.../a/serve.log | 0 | 0 | 1 | 28 | +29 |

The replacement was count-asserted and byte-exact: 135 gateway
forms, 5 bridge-ip forms, 14 rig forms and 6 pool forms in
total, total byte delta +182, line counts unchanged, and all
native CR bytes preserved (245, 246, 244, 245 and 247 per log
in the table order). Each file's as-fetched md5 was asserted
equal to the fetch manifest's line before its pass; the raw
pre-redaction digests are retained in the bank's
`raw-serve-log-md5.txt`, and the rig-side fetch manifest remains
the pre-redaction provenance record, so the five masked files
intentionally differ from it. The wholesale census re-run over
the masked tree (499 files) finds zero hits in every class. The
`hf_`-prefixed census finds only the benchmark client's own
flag names (`hf_hub_download`, `hf_name`, `hf_output_len`,
`hf_split`, `hf_subset`), never a credential. No other fetched
file was changed.
