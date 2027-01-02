# Redaction: cert01-10 qwen3.8 posture bank (2027-01-02)

The fetched bytes were censused before staging (every IPv4 form,
wholesale over the 10/8, 172.16/12 and 192.168/16 classes, per
file, per class). Exactly the two inherited docker address
classes were found across the ten serve logs, both masked with
the banked forms of the earlier certificate banks, read from
their bytes; no rig-LAN and no pool form appears in this leg
(the bench face never ran — the seven red rows exited at boot,
and the battery rows' clients are container-side), so those two
regexes ran as zero-assert census guards inside the mask pass
and found zero per file:

- the docker gateway class (the access_log client of every
  host-served request) → `<docker-gw>`, one byte longer per
  form. Twenty-eight per battery-served green row (the battery
  face's request lines), zero per container-exited red row.
- the EngineCore container-bridge class → `<docker-ip>`, one
  byte longer per form, exactly one per serve log (the boot-time
  EngineCore init line).

| File | Bridge-ip | Gateway | Delta (bytes) |
| --- | --- | --- | --- |
| p10leg6/cert_01_.../a/serve.log | 1 | 28 | +29 |
| p10leg6/cert_02_.../a/serve.log | 1 | 28 | +29 |
| p10leg6/cert_03_.../a/serve.log | 1 | 0 | +1 |
| p10leg6/cert_04_.../a/serve.log | 1 | 0 | +1 |
| p10leg6/cert_05_.../a/serve.log | 1 | 0 | +1 |
| p10leg6/cert_06_.../a/serve.log | 1 | 0 | +1 |
| p10leg6/cert_07_.../a/serve.log | 1 | 0 | +1 |
| p10leg6/cert_08_.../a/serve.log | 1 | 28 | +29 |
| p10leg6/cert_09_.../a/serve.log | 1 | 0 | +1 |
| p10leg6/cert_10_.../a/serve.log | 1 | 0 | +1 |

The replacement was count-asserted and byte-exact: 84 gateway
forms and 10 bridge-ip forms in total, total byte delta +94,
line counts unchanged, and all native CR bytes preserved (259
and 228 the two fp8 green logs, 244 the founding posture's, 243
per MX-online red log, 165, 164 and 165 the three KV-only red
logs). Each file's as-fetched md5 was asserted equal to the
fetch manifest's line before its pass; the raw pre-redaction
digests are retained in the bank's `raw-serve-log-md5.txt`, and
the rig-side fetch manifest remains the pre-redaction
provenance record, so the ten masked files intentionally differ
from it. The wholesale census re-run over the masked tree (341
files) finds zero hits in every class. The `hf_`-prefixed census
finds one token — `hf_hub_download` in the preflight bench
client's help text, the tool's own symbol name, never a
credential. No other fetched file was changed.
