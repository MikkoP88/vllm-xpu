# Redaction note: 2026-12-24-p2-uva-kernel-copy

The bank `results/2026-12-24-p2-uva-kernel-copy/` carries the three legs'
trees and logs on the hardware host exactly as the host wrote them, except
for the lines censused below. Every mask over a fetched file is byte-exact
(a binary read-modify-write; MSYS `sed` injects CRLF), every count is
asserted against the census taken from the fetched bytes before the pass,
the native CR count of every touched file is preserved, and each file's
byte delta is proven from the literal lengths. The raw fetch stays outside
the repository; the host manifests keep the raw digests, so a reader can
see exactly which files differ from what the host produced: the serve logs
of each leg's three boots. `md5sum -c` gives 153 of 158 lines OK per leg:
the three serve logs are masked, and the two whole kernel rings of each leg
are not banked (their digests stay in the manifest; the cause is in the
verdict), so they report as absent rather than as changed.

## The masks

| Mask | Stands for | Occurrences |
| --- | --- | --- |
| `<rig-addr>` | the host's own address, as the bench client's base URL and the API server's bind log print it | off-1 ×7, on-1 ×7, off-2 ×7 (the b boot's serve log of each leg; length-neutral) |
| `<pool-addr>` | the pool clients' addresses (`10.100.8.<n>`) in the API server's access log | off-1 ×6, on-1 ×0, off-2 ×6 (the b boot's serve log) |
| `<docker-gw>` | the docker bridge gateway in the API server's access log (`client=`) | off-1 ×97 (a 21, b 71, c 5), on-1 ×97, off-2 ×97 |
| `<docker-ip>` | the posture container's own bridge address | one per serve log, 9 in all |

## The files and their byte deltas

The pass's own counts (`results/2026-12-24-p2-uva-kernel-copy/compare/raw-serve-log-md5.txt` holds the raw md5 of
each file, read before the pass); each file's native CR count read before
and after:

- `results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/qwen3.8-27b-fp8_tp2_target/a/serve.log`: `<docker-gw>` ×21,
  `<docker-ip>` ×1; 57725 to 57747 bytes (+22); CR 249, preserved.
- `results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/qwen3.8-27b-fp8_tp2_target/b/serve.log`: `<rig-addr>` ×7,
  `<pool-addr>` ×6, `<docker-gw>` ×71, `<docker-ip>` ×1; 87629 to 87707 bytes
  (+78); CR 245, preserved.
- `results/2026-12-24-p2-uva-kernel-copy/xp21-off-1/qwen3.8-27b-fp8_tp2_target/c/serve.log`: `<docker-gw>` ×5,
  `<docker-ip>` ×1; 51963 to 51969 bytes (+6); CR 247, preserved.
- `results/2026-12-24-p2-uva-kernel-copy/xp21-on-1/qwen3.8-27b-fp8_tp2_target/a/serve.log`: `<docker-gw>` ×21,
  `<docker-ip>` ×1; 57343 to 57365 bytes (+22); CR 245, preserved.
- `results/2026-12-24-p2-uva-kernel-copy/xp21-on-1/qwen3.8-27b-fp8_tp2_target/b/serve.log`: `<rig-addr>` ×7,
  `<docker-gw>` ×71, `<docker-ip>` ×1; 86356 to 86428 bytes (+72); CR 247,
  preserved.
- `results/2026-12-24-p2-uva-kernel-copy/xp21-on-1/qwen3.8-27b-fp8_tp2_target/c/serve.log`: `<docker-gw>` ×5,
  `<docker-ip>` ×1; 51873 to 51879 bytes (+6); CR 246, preserved.
- `results/2026-12-24-p2-uva-kernel-copy/xp21-off-2/qwen3.8-27b-fp8_tp2_target/a/serve.log`: `<docker-gw>` ×21,
  `<docker-ip>` ×1; 57439 to 57461 bytes (+22); CR 246, preserved.
- `results/2026-12-24-p2-uva-kernel-copy/xp21-off-2/qwen3.8-27b-fp8_tp2_target/b/serve.log`: `<rig-addr>` ×7,
  `<pool-addr>` ×6, `<docker-gw>` ×71, `<docker-ip>` ×1; 88583 to 88661 bytes
  (+78); CR 247, preserved.
- `results/2026-12-24-p2-uva-kernel-copy/xp21-off-2/qwen3.8-27b-fp8_tp2_target/c/serve.log`: `<docker-gw>` ×5,
  `<docker-ip>` ×1; 51865 to 51871 bytes (+6); CR 246, preserved.

The loopback and anycast entries of the access log (`127.0.0.1`, `0.0.0.0`)
and the version-like dotted strings are not addresses of this host or its
clients and stay. The three leg logs, the three manifests and every other
file of the bank were censused and carry no address of any class; the
leak sweep over the staged set is the gate.
