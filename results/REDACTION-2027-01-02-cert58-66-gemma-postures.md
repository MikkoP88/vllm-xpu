# Redaction: cert58-66 gemma posture bank (2027-01-02)

The fetched bytes were censused before staging (every IPv4 form,
wholesale over the 10/8, 172.16/12 and 192.168/16 classes, per
file, per class). Four address classes were found across the
eight serve logs the runner captures for this leg (the three
green battery rows plus the five failed-boot red rows, whose
serve logs carry the boot-death bytes), all four masked with the
banked forms of the earlier certificate banks, read from their
bytes:

- the docker gateway class (the access_log client of every
  host-served request) → `<docker-gw>`, one byte longer per
  form. Twenty-seven forms per green row; zero per red row —
  no battery client ever ran against a boot that died.
- the EngineCore container-bridge class → `<docker-ip>`, one
  byte longer per form, exactly one per serve log (the failed
  boots print it before their death too).
- the rig's own LAN address → `<rig-addr>`,
  length-neutral. Twenty-one forms, seven per green row — the
  battery face ran its client on the rig host and its
  access_log lines name the host address as the client. The
  mask is the P4 posture bank's banked rig form
  (`results/REDACTION-2026-12-25-p4-posture-run7n.md`).
- the probing pool client of the 10.100.8 class →
  `10.100.8.<client>`, seven bytes longer per form, the
  first-three-octets-stay convention of the P0 banks
  (`results/REDACTION-2026-12-19-p0-build-spike.md`). Eighteen
  forms, six per green row (the pool's identity probes reaching
  port 8001 between the battery runs).

| File | Rig | Pool | Bridge-ip | Gateway | Delta (bytes) |
| --- | --- | --- | --- | --- | --- |
| p10leg8/cert_58_.../a/serve.log | 7 | 6 | 1 | 27 | +70 |
| p10leg8/cert_59_.../a/serve.log | 7 | 6 | 1 | 27 | +70 |
| p10leg8/cert_60_.../a/serve.log | 7 | 6 | 1 | 27 | +70 |
| p10leg8/cert_61_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg8/cert_62_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg8/cert_63_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg8/cert_65_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg8/cert_66_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |

The replacement was count-asserted and byte-exact: 81 gateway
forms, 8 bridge-ip forms, 21 rig forms and 18 pool forms in
total, total byte delta +215, line counts unchanged, and all
native CR bytes preserved (13, 13 and 13 for the green rows,
then 53 and 321 ×4 for the failed boots, in the table order).
Each file's as-fetched md5 was asserted equal to the fetch
manifest's line before its pass; the raw pre-redaction digests
are retained in the bank's `raw-serve-log-md5.txt`, and the
rig-side fetch manifest remains the pre-redaction provenance
record, so the eight masked files intentionally differ from it.
The wholesale census re-run over the masked tree (313 files)
finds zero hits in every class. The `hf_`-prefixed census finds
one hit, the benchmark client's own help text naming its
`hf_hub_download` flag (the preflight artifact, the known
flag-name class), never a credential. No other fetched file was
changed.
