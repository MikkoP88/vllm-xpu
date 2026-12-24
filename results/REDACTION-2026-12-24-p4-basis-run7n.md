# Redaction: P4 basis bank (2026-12-24)

The fetched bytes were censused before staging. No rig-address or
pool-address form was present. In
`results/2026-12-24-p4-basis-run7n/d35-p4-basis-run7n-1/boot/serve.log`,
12 Docker gateway forms and one Docker IP form were replaced by the masked
literals `<docker-gw>` and `<docker-ip>`.

The replacement was count-asserted and byte-exact: 54,414 bytes became
54,427 bytes (delta +13), the line count was unchanged at 198, and all 244
native CR bytes were preserved. No other fetched file was changed. The raw
serve-log digest is retained in the bank's `raw-serve-log-md5.txt`; the host
manifest remains the pre-redaction provenance record. The loopback and
bind-all forms in the serve log are not host addresses and required no mask.
