# Redaction: cert29-38 Qwen4 nine-posture matrix bank (2027-01-02)

The fetched bytes were censused before staging (every IPv4 form,
per file, per class — the wholesale 10/8, 172.16/12 and 192.168/16
enumeration). Nine of the 245 fetched files carried address forms —
exactly the two inherited Docker-bridge classes, in every case
inside a serve log. The driver leg log and all 236 other fetched
files are clean. Zero rig-form and zero pool-form literals were
found in any fetched byte. The forms were masked byte-exactly with
the inherited complete banked mask set (the cert-36 bank's forms,
read from its bytes — never piecemeal, never re-derived):

| File | Rig | Pool | Bridge-ip | Gateway | Delta (bytes) |
| --- | --- | --- | --- | --- | --- |
| p10leg3/cert_29_.../a/serve.log | 0 | 0 | 1 | 28 | +29 |
| p10leg3/cert_30_.../a/serve.log | 0 | 0 | 1 | 28 | +29 |
| p10leg3/cert_31_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg3/cert_32_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg3/cert_33_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg3/cert_34_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg3/cert_35_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg3/cert_37_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |
| p10leg3/cert_38_.../a/serve.log | 0 | 0 | 1 | 0 | +1 |

The classes: the RustFrontend access_log gateway forms (the
host-side curl route as the engine sees it, inside the `client=`
field) masked as `<docker-gw>`; the EngineCore container-bridge
form masked as `<docker-ip>` — one form in every serve log, the
seven boot-only red logs included, because the EngineCore logs its
bridge address at startup before the failing raise. The gateway
forms exist only in the two green battery-served logs (28 each).

The replacement was count-asserted and byte-exact: 65 forms total
(56 gateway + 9 bridge-ip), byte delta +65 (each mask is one byte
longer than the form it replaces), line counts and all native CR
bytes preserved per file, and the as-fetched digest of every
masked file asserted equal to its fetch-manifest line before the
pass. The wholesale RFC1918 re-census over every file in the bank
is zero-hit after the pass. The one masked-file class (serve logs)
intentionally differs from the pre-redaction manifest — the raw
pre-redaction digests of all nine are retained in the bank's
raw-serve-log-md5.txt. The loopback and bind-all forms are not
host addresses and required no mask. The HF token never appears
in any fetched byte (censused over the whole tree and the driver
log).
