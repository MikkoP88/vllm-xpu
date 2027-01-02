# Redaction: cert-36 Qwen4 FP8-KV boot bank (2027-01-02)

The fetched bytes were censused before staging (every IPv4 form, per
file, per class). Exactly one fetched file carried address forms —
the green leg's serve log — plus the bank's own first draft of the
verdict, whose census prose had named the two literals (rewritten
before the first commit; the bank was staged, never pushed, so it is
born-redacted, not corrected). Zero rig-form and zero pool-form
literals were found in any fetched byte. The serve-log forms were
masked byte-exactly with the inherited complete banked mask set (the
xp18 bank's set, inherited complete — never piecemeal):

| File | Rig | Pool | Bridge-ip | Gateway | Delta (bytes) |
| --- | --- | --- | --- | --- | --- |
| p10leg2/.../a/serve.log | 0 | 0 | 1 | 28 | +29 |

The classes: the RustFrontend access_log gateway forms (the host-side
curl route as the engine sees it, inside the `client=` field) masked
as `<docker-gw>` (+1 each, 28); the EngineCore container-bridge form
masked as `<docker-ip>` (+1, 1). The pass matched the address classes
directly, never a `client=` prefix — the ANSI-escape authoring fact
inherited from the xp18 pass over the same log family.

The replacement was count-asserted and byte-exact: 29 forms total,
byte delta +29 (each mask +1), line count unchanged (232), and all
201 native CR bytes preserved. The wholesale RFC1918 re-census over
every file in the bank (the 10/8, 172.16/12 and 192.168/16 forms, per
class, per file) is zero-hit after the pass. No other fetched file
was changed: the bank's `fetch-manifest-md5.txt` holds the full
pre-redaction census of all 139 fetched files, and the one masked
serve log intentionally differs from it — its raw pre-redaction
digest is retained in the bank's `raw-serve-log-md5.txt`. The
loopback and bind-all forms in the serve log are not host addresses
and required no mask. The HF token never appears in any fetched byte
(censused).
