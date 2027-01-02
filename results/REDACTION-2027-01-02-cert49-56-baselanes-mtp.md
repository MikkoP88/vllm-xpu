# Redaction: cert49-56 base-lanes + MTP bank (2027-01-02)

The fetched bytes were censused before staging (every IPv4 form,
wholesale over the 10/8, 172.16/12 and 192.168/16 classes, per
file, per class). Four address classes were found across the five
serve logs; two are inherited and two reach the certificate
campaign for the first time, both masked with the banked forms of
the earlier banks, read from their bytes:

- the docker gateway class (the access_log client of every
  host-served request) → `<docker-gw>`, one byte longer per form.
- the EngineCore container-bridge class →
  `<docker-ip>`, one byte longer per form.
- the rig's own LAN address → `<rig-addr>`,
  length-neutral. Seven forms in the prefill_decode bench log
  alone: the bench face ran its client on the rig host, and the
  frontend's access_log lines name the host address as the client.
  The mask is the P4 posture bank's banked rig form
  (`results/REDACTION-2026-12-25-p4-posture-run7n.md`).
- the probing pool client of the 10.100.8 class →
  `10.100.8.<client>`, seven bytes longer per form, the
  first-three-octets-stay convention of the P0 banks
  (`results/REDACTION-2026-12-19-p0-build-spike.md`). Twelve
  forms: six in the boot row's serve log (the pool's identity
  probes reaching port 8001 while the census boot served) and six
  in the bench row's (the same probes between the bench runs).

| File | Rig | Pool | Bridge-ip | Gateway | Delta (bytes) |
| --- | --- | --- | --- | --- | --- |
| p10leg5/cert_49_.../a/serve.log | 0 | 6 | 1 | 2 | +45 |
| p10leg5/cert_52_.../b/serve.log | 7 | 6 | 1 | 71 | +114 |
| p10leg5/cert_54_.../c/serve.log | 0 | 0 | 1 | 5 | +6 |
| p10leg5/cert_55_.../a/serve.log | 0 | 0 | 1 | 28 | +29 |
| p10leg5/cert_56_.../a/serve.log | 0 | 0 | 1 | 28 | +29 |

The replacement was count-asserted and byte-exact: 134 gateway
forms, 5 bridge-ip forms, 7 rig forms and 12 pool forms in total,
total byte delta +223, line counts unchanged, and all native CR
bytes preserved (200 per the boot and mtp logs, 202 the bench,
201 the guided and resource-proof logs). Each file's as-fetched
md5 was asserted equal to the fetch manifest's line before its
pass; the raw pre-redaction digests are retained in the bank's
`raw-serve-log-md5.txt`, and the rig-side fetch manifest remains
the pre-redaction provenance record, so the five masked files
intentionally differ from it. The wholesale census re-run over
the masked tree (500 files) finds zero hits in every class. The
`hf_`-prefixed census finds no token: the thirty-three matches in
the bench row's logs and the preflight help text are the benchmark
client's own flag names (`hf_hub`, `hf_name`, `hf_output`,
`hf_split`, `hf_subset`), never a credential. No other fetched
file was changed.
