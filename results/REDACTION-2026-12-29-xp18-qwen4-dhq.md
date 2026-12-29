# Redaction: XP-18 draft-head-quantization bank (2026-12-29)

The fetched bytes were censused before staging (every IPv4 form, per
file, per class). Exactly one file carried address forms — the dhq
leg's bench-boot serve log (`2026-12-29-xp18-qwen4-dhq/dhqleg/
qwen4-35b-a3b-fp8_tp2_target_dhq/b/serve.log`, the b-engine's close
capture; the battery-only bar leg banks no serve log at all, and every
other fetched file was clean). Four classes were found and each was
replaced byte-exactly with the COMPLETE banked mask set — the
posture-ladder bank's set including its gateway class from the start
(the xp2324 bank's own follow-up lesson: the first pass there missed
the gateway forms and the tracked-scope sweep caught them after the
commit; inherited complete here, never piecemeal):

| File | Rig | Pool | Bridge-ip | Gateway | Delta (bytes) |
| --- | --- | --- | --- | --- | --- |
| dhqleg/.../b/serve.log | 7 | 6 | 1 | 71 | +114 |

The classes: the rig address in the `RustFrontend` access_log lines —
the pool's identity probes reaching through the host LAN,
`GET /v1/models` only, no generations — masked length-neutrally as
`<rig-addr>`; the probe client octet masked as `10.100.8.<client>`
(+7 per form); the EngineCore's own container-bridge `mq_connect_ip`
form masked as `<docker-ip>` (+1); and the Docker bridge gateway
forms masked as `<docker-gw>` (+1 each, 71). The gateway forms sit
inside the access_log `client=` field, which carries ANSI color
escapes between the key and the address — so the pass matched the
address classes directly, never a `client=` prefix (an authoring
fact for every future pass over these logs).

The replacement was count-asserted and byte-exact: 85 forms total
(7 + 6 + 1 + 71), byte delta +114 (the rig mask is length-neutral,
each pool mask +7, the bridge mask +1, each gateway mask +1), line
counts unchanged, and all 201 native CR bytes preserved. The
wholesale RFC1918 re-census over every file in the bank (the 10/8,
172.16/12 and 192.168/16 forms, per class, per file) is zero-hit
after the pass. No other fetched file was changed: the bank's
`fetch-manifest-md5.txt` holds the full pre-redaction census of all
269 fetched files, and the one masked serve log intentionally
differs from it — its raw pre-redaction digest is retained in the
bank's `raw-serve-log-md5.txt`. The loopback (`127.0.0.1`) and
bind-all forms in the serve log are not host addresses and required
no mask. The HF token never appears in any fetched byte (censused).
