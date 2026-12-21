# Redaction note: 2026-12-20-p0-stock-baseline

The bank `results/2026-12-20-p0-stock-baseline/` carries the logs of four
battery legs on the hardware host exactly as the host wrote them, and the
whole-runner twin's logs as this machine wrote them, except for the lines
censused below. Every mask is byte-exact (`perl -pi`; MSYS `sed`
injects CRLF), the native CR count of every touched file is preserved, and
each delta is proven against the bytes the host produced while the pass ran:
the fetched archive holds the original file, the host manifest its digest,
and the staged copy differs by exactly the mask's byte count.

## The masks

| Mask | Stands for | Why it is masked |
| --- | --- | --- |
| `<rig-addr>` | the hardware host's own address | the client address of the pool's identity probes as the engine's access log names them (`GET /v1/models` on the published port); a real host address, the first class the leak sweep reads; ten bytes, so the mask is length-neutral (70 occurrences in 10 files) |
| `<legcode>` | the reference recipe's three-digit leg code in the restore recipe's path | a legacy name of the predecessor project |
| `<reference-image>` | the reference engine's image name | a donor image name |
| `<reference-container>` | the reference engine's container name | a legacy name |
| `10.100.8.<client>` | the last octet of a probing pool client's address | the access log names the client of every request; the class's first three octets stay (the sweep's four-octet pattern does not match them), the last octet never enters a tracked file (77 occurrences) |
| `RESTORE_`, `restore_` | the reference recipe's marker prefix | a legacy name; the markers keep their suffix (`RESTORE_FINAL`, `restore_serve_only`) |
| `<bridge-ip>`, `<bridge-gw>` | the Docker default bridge's container address and gateway | not a host or a client address (every Docker host defaults to the same bridge), but the leak sweep reads them as RFC1918, and an allow entry would hide a real address under the same pattern; masked instead (946 occurrences) |
| `<scratch>/` | the local scratch directory of the whole-runner twin | the twin's bash error lines name the emitted script's path, and the path holds the local user's name (the leak sweep's local class); only the twin logs carry it, never the host's bytes (31 occurrences in 5 files) |

## The files and their byte deltas

The three reference files of each measurement leg (close/restore.log,
preflight/reference.txt, reference_stop.log); the refused legs stopped
before the reference engine was touched and wrote none:

| Leg | restore.log | reference.txt | reference_stop.log | CR count |
| --- | --- | --- | --- | --- |
| 3 | 632 to 669 (+37) | 67 to 65 (-2) | 14 to 22 (+8) | 0 before and after, every file |
| 4 | 632 to 669 (+37) | 67 to 65 (-2) | 14 to 22 (+8) | 0 before and after, every file |

The files that carried the host's address (each mask is length-neutral, so
the size is the proof and the count is the pass's own):

| Leg | File | Occurrences | Size | CR count |
| --- | --- | --- | --- | --- |
| leg3 | leg3/gemma-4-31b_tp2_published/a/serve.log | 7 | 29925 (unchanged) | 13 |
| leg3 | leg3/gemma-4-31b_tp2_published/b/serve.log | 7 | 35632 (unchanged) | 13 |
| leg3 | leg3/gemma-4-31b_tp2_target/b/serve.log | 7 | 39236 (unchanged) | 13 |
| leg3 | leg3/qwen4-35b-a3b-fp8_tp2_published/b/serve.log | 7 | 75318 (unchanged) | 192 |
| leg4 | leg4/gemma-4-31b_tp2_published/a/serve.log | 7 | 29473 (unchanged) | 13 |
| leg4 | leg4/gemma-4-31b_tp2_published/b/serve.log | 7 | 34889 (unchanged) | 13 |
| leg4 | leg4/gemma-4-31b_tp2_target/b/serve.log | 7 | 38491 (unchanged) | 13 |
| leg4 | leg4/qwen3.8-27b-fp8_tp2_published/b/serve.log | 7 | 69834 (unchanged) | 52 |
| leg4 | leg4/qwen3.8-27b-fp8_tp2_target/b/serve.log | 7 | 87206 (unchanged) | 244 |
| leg4 | leg4/qwen4-35b-a3b-fp8_tp2_target/b/serve.log | 7 | 89796 (unchanged) | 200 |

The files with the bridge and client literals (each bridge mask is one byte
longer than the literal, each client mask seven):

| Leg | File | Occurrences | Size | CR count |
| --- | --- | --- | --- | --- |
| leg3 | leg3/gemma-4-31b_tp2_published/a/serve.log | 22 bridge, 7 client | 29925 to 29996 (+22 bridge, +49 client) | 13 |
| leg3 | leg3/gemma-4-31b_tp2_published/b/serve.log | 76 bridge, 7 client | 35632 to 35757 (+76 bridge, +49 client) | 13 |
| leg3 | leg3/gemma-4-31b_tp2_target/a/serve.log | 21 bridge | 29209 to 29230 (+21 bridge) | 13 |
| leg3 | leg3/gemma-4-31b_tp2_target/b/serve.log | 72 bridge, 7 client | 39236 to 39357 (+72 bridge, +49 client) | 13 |
| leg3 | leg3/qwen3.8-27b-fp8_tp2_published/a/serve.log | 1 bridge | 33397 to 33398 (+1 bridge) | 94 |
| leg3 | leg3/qwen3.8-27b-fp8_tp2_target/a/serve.log | 1 bridge | 60477 to 60478 (+1 bridge) | 293 |
| leg3 | leg3/qwen4-35b-a3b-fp8_tp2_published/a/serve.log | 22 bridge | 52650 to 52672 (+22 bridge) | 192 |
| leg3 | leg3/qwen4-35b-a3b-fp8_tp2_published/b/serve.log | 72 bridge | 75318 to 75390 (+72 bridge) | 192 |
| leg3 | leg3/qwen4-35b-a3b-fp8_tp2_target/a/serve.log | 22 bridge | 59641 to 59663 (+22 bridge) | 200 |
| leg3 | leg3/qwen4-35b-a3b-fp8_tp2_target/b/serve.log | 71 bridge, 7 client | 87231 to 87351 (+71 bridge, +49 client) | 203 |
| leg4 | leg4/gemma-4-31b_tp2_published/a/serve.log | 22 bridge | 29473 to 29495 (+22 bridge) | 13 |
| leg4 | leg4/gemma-4-31b_tp2_published/b/serve.log | 76 bridge, 7 client | 34889 to 35014 (+76 bridge, +49 client) | 13 |
| leg4 | leg4/gemma-4-31b_tp2_target/a/serve.log | 21 bridge, 7 client | 30090 to 30160 (+21 bridge, +49 client) | 13 |
| leg4 | leg4/gemma-4-31b_tp2_target/b/serve.log | 72 bridge, 7 client | 38491 to 38612 (+72 bridge, +49 client) | 13 |
| leg4 | leg4/qwen3.8-27b-fp8_tp2_published/a/serve.log | 22 bridge | 38010 to 38032 (+22 bridge) | 68 |
| leg4 | leg4/qwen3.8-27b-fp8_tp2_published/b/serve.log | 72 bridge, 7 client | 69834 to 69955 (+72 bridge, +49 client) | 52 |
| leg4 | leg4/qwen3.8-27b-fp8_tp2_target/a/serve.log | 22 bridge | 57336 to 57358 (+22 bridge) | 245 |
| leg4 | leg4/qwen3.8-27b-fp8_tp2_target/b/serve.log | 72 bridge, 7 client | 87206 to 87327 (+72 bridge, +49 client) | 244 |
| leg4 | leg4/qwen4-35b-a3b-fp8_tp2_published/a/serve.log | 22 bridge | 52653 to 52675 (+22 bridge) | 192 |
| leg4 | leg4/qwen4-35b-a3b-fp8_tp2_published/b/serve.log | 71 bridge, 7 client | 74751 to 74871 (+71 bridge, +49 client) | 192 |
| leg4 | leg4/qwen4-35b-a3b-fp8_tp2_target/a/serve.log | 22 bridge | 59750 to 59772 (+22 bridge) | 201 |
| leg4 | leg4/qwen4-35b-a3b-fp8_tp2_target/b/serve.log | 72 bridge, 7 client | 89796 to 89917 (+72 bridge, +49 client) | 200 |

The twin logs that carried the local scratch path (the twin ran on this
machine, not on the host; each mask is 29 bytes shorter than the literal):

| File | Occurrences | Size | CR count |
| --- | --- | --- | --- |
| twin/battery_twin_run1.log | 8 | 33354 to 33122 (-232) | 0 |
| twin/battery_twin_run10.log | 8 | 29581 to 29349 (-232) | 0 |
| twin/battery_twin_run2.log | 6 | 31389 to 31215 (-174) | 38 |
| twin/battery_twin_run3.log | 1 | 114636 to 114607 (-29) | 0 |
| twin/battery_twin_run9.log | 8 | 29581 to 29349 (-232) | 0 |

## The census

The residue census over the assembled bank after the passes: the host's
address in 0 files; the dotted quads that remain are the
bind addresses the engines print (262 times `127.0.0.1`, 20
times `0.0.0.0`) and 3 version strings of the image's toolchain
listing (`0.2.1.1`, `2.33.0.202`, `5.0.0.93`), none an address; the
legacy names are the device's registered-mark name in each preflight device
list (4 occurrences in the legs' preflight device lists, the file
preflight/gpus.csv of each leg) and, once, the hardware's name in the
verdict's title, both the legacy sweep's own allowances. The leak
sweep's patterns (the RFC1918 ranges, a `root@` host form, private keys,
passwords, tokens, the local class) and the legacy sweep's tokens, compounds
and leg-code shapes run over the staged bank before the commit, in the
staged mode, and exit 0. The native CR counts are the host's own for the
host's files and the twin's own for the twin logs; the passes preserve them
file for file, as the tables carry.
