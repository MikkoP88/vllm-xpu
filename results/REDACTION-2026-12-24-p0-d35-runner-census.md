# Redaction: D-35 runner census bank (2026-12-24)

The fetched bytes were censused before staging. No rig-address or pool-address
form was present. In
`results/2026-12-24-p0-d35-runner-census/d35-runner-census-1/qwen3.8-27b-fp8_tp2_target/a/serve.log`,
two Docker gateway forms and one Docker IP form were replaced by the masked
literals `<docker-gw>` and `<docker-ip>`.

The replacement was count-asserted and byte-exact: 50,522 bytes became 50,525
bytes (delta +3), the line count was unchanged, and all 247 native CR bytes
were preserved. No other fetched file was changed. The raw serve-log digest is
retained in the bank's `raw-serve-log-md5.txt`; the host manifest remains the
pre-redaction provenance record. A dotted token in the toolchain listing is a
package version, not a host address, and required no mask.
