# Redaction: P4 xp2324 knob-ladder bank (2026-12-25)

The fetched bytes were censused before staging (every IPv4 form, per
file, per class). Three classes were found and each was replaced
byte-exactly with the banked mask set of the posture-ladder bank
(`REDACTION-2026-12-25-p4-posture-run7n.md`): the rig address in the
`RustFrontend` access_log lines — the pool's identity probes reaching
through the host LAN, `GET /v1/models` only, no generations — masked
length-neutrally as `<rig-addr>`; the probe client octet masked as
`10.100.8.<client>` (+7 per form); and the EngineCore's own
container-bridge `mq_connect_ip` form masked as `<docker-ip>` (+1 per
form). The pool-form and rig-form lines sit in the three bench-boot
serve logs alone (seven lines and six lines each, one client); the
bridge-ip line sits in every serve log (one per file).

| File | Rig forms | Pool forms | Docker-ip forms | Delta (bytes) |
| --- | --- | --- | --- | --- |
| xp2324-off/.../a/serve.log | 0 | 0 | 1 | +1 |
| xp2324-off/.../b/serve.log | 7 | 6 | 1 | +43 |
| xp2324-off/.../c/serve.log | 0 | 0 | 1 | +1 |
| xp23-on/.../b/serve.log | 7 | 6 | 1 | +43 |
| xp24-on/.../a/serve.log | 0 | 0 | 1 | +1 |
| xp2324-allon/.../a/serve.log | 0 | 0 | 1 | +1 |
| xp2324-allon/.../b/serve.log | 7 | 6 | 1 | +43 |

The replacement was count-asserted and byte-exact: 21 rig forms, 18
pool forms and 7 bridge-ip forms in total, total byte delta +133
(the rig mask is length-neutral, each pool mask +7, each bridge mask
+1), line counts unchanged, and all native CR bytes preserved (245
per log in the xp2324-off and xp24-on families, 246 in xp23-on and
the allon bench log, 243 in the allon a-boot log). No other fetched
file was changed: the bank's `fetch-manifest-md5.txt` holds the full
pre-redaction census of all 530 leg files, and the seven masked serve
logs intentionally differ from it — their raw digests are retained in
`raw-serve-log-md5.txt`. The loopback (`127.0.0.1`) and bind-all forms
in the serve logs are not host addresses and required no mask. The
HF token never appears in any fetched byte (censused).

## The gateway follow-up (2026-12-26)

The first pass above carried the posture-ladder bank's mask set without
its gateway class, so the Docker bridge gateway form — the pool
client's address as the serve logs see it inside the container —
remained in the seven serve logs when the bank was committed. The
tracked-scope sweep's rfc1918 class caught it at the next gates run (the
class fires on tracked files; the bank's pre-commit gates ran while the
bytes were staged). The follow-up pass, count-asserted and byte-exact on
the same raw-layer form: 306 gateway forms masked as `<docker-gw>` (the
ablation and posture-ladder banks' own token, +1 per form), per file —
71 in each of the three bench boots (off b, xp23-on b, allon b), 32 in
the off a-boot, 28 in each of the xp24-on a-boot and the allon a-boot,
and 5 in the off c-boot — total +306 bytes, line counts unchanged, all
native CR bytes preserved (245/246/243 as censused above), and zero
residual forms in the bank. The raw digests in `raw-serve-log-md5.txt`
remain the pre-first-pass provenance; the seven masked logs differ from
them by both passes. No other bank byte changed.
