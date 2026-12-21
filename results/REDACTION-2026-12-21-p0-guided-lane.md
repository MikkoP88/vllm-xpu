# Redaction note: 2026-12-21-p0-guided-lane

The bank `results/2026-12-21-p0-guided-lane/` carries the log and the tree
of one battery leg on the hardware host exactly as the host wrote them, the
whole-runner twin's two logs as this machine wrote them, and the offline
reproduction's script and log as this machine wrote them, except for the
lines censused below. Every mask is byte-exact (`perl -pi`; MSYS `sed`
injects CRLF), the native CR count of every touched file is preserved, and
each delta is proven against the bytes the host produced while the pass ran:
the fetched tree holds the original file, the host manifest its digest, and
the staged copy differs by exactly the mask's byte count.

## The masks

| Mask | Stands for | Why it is masked |
| --- | --- | --- |
| `<rig-addr>` | the hardware host's own address | the client address of the pool's identity probes as the engine's access log names them (`GET /v1/models` on the published port); a real host address, the first class the leak sweep reads; ten bytes, so the mask is length-neutral (42 occurrences in 6 files) |
| `<legcode>` | the reference recipe's three-digit leg code in the restore recipe's path | a legacy name of the predecessor project |
| `<reference-image>` | the reference engine's image name | a donor image name |
| `<reference-container>` | the reference engine's container name | a legacy name |
| `10.100.8.<client>` | the last octet of a probing pool client's address | the access log names the client of every request; the class's first three octets stay (the sweep's four-octet pattern does not match them), the last octet never enters a tracked file (63 occurrences) |
| `RESTORE_`, `restore_` | the reference recipe's marker prefix | a legacy name; the markers keep their suffix (`RESTORE_FINAL`, `restore_serve_only`) |
| `<bridge-ip>`, `<bridge-gw>` | the Docker default bridge's container address and gateway | not a host or a client address (every Docker host defaults to the same bridge), but the leak sweep reads them as RFC1918, and an allow entry would hide a real address under the same pattern; masked instead (602 occurrences) |
| `<scratch>/` | the local scratch directory | the reproduction's log names the environment it imported xgrammar from, in the path's Windows form, and the path holds the local user's name (the leak sweep's local class); never the host's bytes (1 occurrence in 1 file; the twin logs of this bank carried none) |

## The files and their byte deltas

The three reference files of the leg (close/restore.log,
preflight/reference.txt, reference_stop.log), the pass's own counts before
the mask (9 + 2 + 1 marker literals, 1 leg code, 1 image name, 1 container name) and its byte-delta proof:

| Leg | restore.log | reference.txt | reference_stop.log | CR count |
| --- | --- | --- | --- | --- |
| 5 | 632 to 669 (+37) | 67 to 65 (-2) | 14 to 22 (+8) | 0 before and after, every file |

The files that carried the host's address (each mask is length-neutral, so
the size is the proof and the count is the pass's own):

| Leg | File | Occurrences | Size | CR count |
| --- | --- | --- | --- | --- |
| leg5 | leg5/gemma-4-31b_tp2_published/a/serve.log | 7 | 29907 (unchanged) | 13 |
| leg5 | leg5/gemma-4-31b_tp2_published/b/serve.log | 7 | 34666 (unchanged) | 13 |
| leg5 | leg5/gemma-4-31b_tp2_target/b/serve.log | 7 | 38268 (unchanged) | 13 |
| leg5 | leg5/qwen3.8-27b-fp8_tp2_published/b/serve.log | 7 | 69481 (unchanged) | 52 |
| leg5 | leg5/qwen3.8-27b-fp8_tp2_target/b/serve.log | 7 | 88153 (unchanged) | 247 |
| leg5 | leg5/qwen4-35b-a3b-fp8_tp2_published/b/serve.log | 7 | 77475 (unchanged) | 192 |

The files with the bridge and client literals (each bridge mask is one byte
longer than the literal, each client mask seven):

| Leg | File | Occurrences | Size | CR count |
| --- | --- | --- | --- | --- |
| leg5 | leg5/gemma-4-31b_tp2_published/a/serve.log | 22 bridge, 7 client | 29907 to 29978 (+22 bridge, +49 client) | 13 |
| leg5 | leg5/gemma-4-31b_tp2_published/b/serve.log | 76 bridge, 7 client | 34666 to 34791 (+76 bridge, +49 client) | 13 |
| leg5 | leg5/gemma-4-31b_tp2_published/c/serve.log | 6 bridge | 22979 to 22985 (+6 bridge) | 13 |
| leg5 | leg5/gemma-4-31b_tp2_target/a/serve.log | 21 bridge, 7 client | 30058 to 30128 (+21 bridge, +49 client) | 13 |
| leg5 | leg5/gemma-4-31b_tp2_target/b/serve.log | 72 bridge, 7 client | 38268 to 38389 (+72 bridge, +49 client) | 13 |
| leg5 | leg5/gemma-4-31b_tp2_target/c/serve.log | 6 bridge | 23415 to 23421 (+6 bridge) | 13 |
| leg5 | leg5/qwen3.8-27b-fp8_tp2_published/a/serve.log | 22 bridge | 38013 to 38035 (+22 bridge) | 68 |
| leg5 | leg5/qwen3.8-27b-fp8_tp2_published/b/serve.log | 72 bridge, 7 client | 69481 to 69602 (+72 bridge, +49 client) | 52 |
| leg5 | leg5/qwen3.8-27b-fp8_tp2_published/c/serve.log | 6 bridge | 29510 to 29516 (+6 bridge) | 52 |
| leg5 | leg5/qwen3.8-27b-fp8_tp2_target/a/serve.log | 22 bridge, 7 client | 59403 to 59474 (+22 bridge, +49 client) | 244 |
| leg5 | leg5/qwen3.8-27b-fp8_tp2_target/b/serve.log | 72 bridge, 7 client | 88153 to 88274 (+72 bridge, +49 client) | 247 |
| leg5 | leg5/qwen3.8-27b-fp8_tp2_target/c/serve.log | 6 bridge | 51683 to 51689 (+6 bridge) | 244 |
| leg5 | leg5/qwen4-35b-a3b-fp8_tp2_published/a/serve.log | 22 bridge | 52650 to 52672 (+22 bridge) | 192 |
| leg5 | leg5/qwen4-35b-a3b-fp8_tp2_published/b/serve.log | 72 bridge, 7 client | 77475 to 77596 (+72 bridge, +49 client) | 192 |
| leg5 | leg5/qwen4-35b-a3b-fp8_tp2_published/c/serve.log | 6 bridge | 47443 to 47449 (+6 bridge) | 192 |
| leg5 | leg5/qwen4-35b-a3b-fp8_tp2_target/a/serve.log | 22 bridge | 59936 to 59958 (+22 bridge) | 203 |
| leg5 | leg5/qwen4-35b-a3b-fp8_tp2_target/b/serve.log | 71 bridge, 7 client | 86337 to 86457 (+71 bridge, +49 client) | 200 |
| leg5 | leg5/qwen4-35b-a3b-fp8_tp2_target/c/serve.log | 6 bridge | 54407 to 54413 (+6 bridge) | 201 |

The logs that carried the local scratch path (each mask is 29 bytes shorter
than the Windows-form literal; the POSIX form, 30 bytes shorter, is the
twin's class and was not needed here):

| File | Occurrences | Size | CR count |
| --- | --- | --- | --- |
| reproduction/xgr_repro.log | 1 | 715 to 686 (-29) | 0 |

## The census

The residue census over the assembled bank after the passes: the host's
address in 0 files; the dotted quads that remain are the
bind addresses the engines print (18 times `0.0.0.0`, 162 times `127.0.0.1`)
and 3 version strings of the image's toolchain listing
(`0.2.1.1`, `2.33.0.202`, `5.0.0.93`), none an address; the legacy
name is the device's registered-mark name in the preflight device list
(2 occurrences, the file preflight/gpus.csv), the legacy sweep's own
allowance. The leak sweep's patterns (the RFC1918 ranges, a `root@` host
form, private keys, passwords, tokens, the local class) and the legacy
sweep's tokens, compounds and leg-code shapes run over the staged bank
before the commit, in the staged mode, and exit 0. The native CR counts are
the host's own for the host's files; the passes preserve them file for
file, as the tables carry.
