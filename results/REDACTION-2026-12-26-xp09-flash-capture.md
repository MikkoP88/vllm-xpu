# Redaction note: 2026-12-26-xp09-flash-capture

The bank `results/2026-12-26-xp09-flash-capture/` carries both lanes'
leg trees (preflight, close, quiesce, the posture a/battery + b/serve
artifacts), the ladder driver log, both leg logs, the provenance
census, and the source set exactly as the host wrote them, except for
the lines censused below. Every mask is byte-exact (a binary
read-modify-write; MSYS `sed` injects CRLF), and the native CR count
of every touched file is preserved. The fetched bundle's md5 was
verified against the rig-side tar before extraction (0cb4877c both
sides).

## The masks

| Mask | Stands for | Why it is masked |
| --- | --- | --- |
| `<rig-addr>` | the hardware host's address | the access-log `client=` forms on the health/model probes carry it; the address never enters a tracked file (7 occurrences per serve log, 14 total; length-neutral 10 bytes -> 10 bytes) |
| `10.100.8.<client>` | the client pool host's address | the access-log `client=` forms on the bench requests carry it (6 occurrences per serve log, 12 total; +7 bytes per hit) |
| `<bridge-addr>` | the docker network's gateway and container addresses | the access-log `client=` forms on the runner client's requests carry them (72 per serve log: 71 gateway + 1 container, 144 total; +3 bytes per hit) — the leak sweep's rfc1918 class |

## The files and their byte deltas

| File | rig | pool | bridge | size before -> after | CR before -> after |
| --- | --- | --- | --- | --- | --- |
| `results/2026-12-26-xp09-flash-capture/m8flash/qwen3.8-27b-fp8_tp2_target_mxfp8kv/b/serve.log` | 7 | 6 | 72 | 96222 -> 96480 | 358 -> 358 |
| `results/2026-12-26-xp09-flash-capture/m4flash/qwen3.8-27b-fp8_tp2_target_mxfp4kv/b/serve.log` | 7 | 6 | 72 | 96993 -> 97251 | 362 -> 362 |

The size deltas decompose exactly: +0 (rig, length-neutral) + 42
(pool, 6 x +7) + 216 (bridge, 72 x +3). The matched lines are the
RustFrontend access-log response forms (the rig form on the
`GET /v1/models` health probes, lines 249-255 of the m8 serve log;
the pool and bridge forms on the bench client's request lines). No
other file in the bank census carries any address form: the
whole-bank re-census after the pass returns nothing, and the leak
sweep runs green over the staged bytes.

## The census-defect record (law 13)

Two census defects were caught before any commit, each root-caused
from the failing bytes and the census command's own logic:

1. **The pool census's exclusion logic.** The first pass masked only
   the rig form: its pool-form census listed files that carried a
   10.x hit but NO rig-form hit — the two serve logs (both
   rig-form carriers) were structurally excluded from the pool
   check, so the pool forms survived the first pass. Caught by the
   whole-bank re-census; fixed at the perl source (the two-rule
   pass).
2. **The 10.x-only census class.** The docker-bridge forms
   (`172.17.0.x`) fall outside the 10.x pattern the first two census
   passes ran; they surfaced only when the leak sweep's rfc1918
   class reded the staged bytes (288 hits). Fixed at the perl source
   (the third rule) and re-proven by the sweep's green.

The lesson carried forward: the address census must enumerate the
rfc1918 classes wholesale (10/8, 172.16/12, 192.168/16), never a
single known form — the sweep's class list is the authority, the
hand-rolled census is the probe.
