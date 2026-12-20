# Redaction note: 2026-12-19-p0-build-spike

The bank `results/2026-12-19-p0-build-spike/` carries the logs of five legs
on the hardware host exactly as the host wrote them, except for the lines
censused below. Every mask is byte-exact (`perl -pi`; MSYS `sed` injects
CRLF), the native CR count of every touched file is preserved, and each
delta is proven against the bytes the host produced: the fetched archive
holds the original file, the host manifest its digest, and the staged copy
differs by exactly the mask's byte count.

## The masks

| Mask | Stands for | Why it is masked |
| --- | --- | --- |
| `<rig-addr>` | the hardware host's address | the census found none in this bank; the mask is listed because the sweep looks for it |
| `<legcode>` | the reference recipe's three-digit leg code in the restore recipe's path | a legacy name of the predecessor project |
| `<reference-image>` | the reference engine's image name | a donor image name |
| `<reference-container>` | the reference engine's container name | a legacy name |
| `10.100.8.<client>` | the last octet of the probing pool client's address | the Rust frontend's access log names the client of every request; the pool that probes port 8000 reached the fork's engine once (seven concurrent requests in launch 5); the first three octets name the class the sweep's four-octet pattern does not match, and the bare literal never enters a tracked file |
| `RESTORE_`, `restore_` | the reference recipe's marker prefix | a legacy name; the markers keep their suffix (`RESTORE_FINAL`, `restore_serve_only`) |
| `<bridge-ip>`, `<bridge-gw>` | the Docker default bridge's container address and gateway | not a host or a client address (every Docker host defaults to the same bridge), but the leak sweep reads them as RFC1918, and an allow entry would hide a real address under the same pattern; masked instead |

## The files and their byte deltas

The three reference files, in every launch (close/restore.log,
preflight/reference.txt, reference_stop.log):

| Launch | restore.log | reference.txt | reference_stop.log | CR count |
| --- | --- | --- | --- | --- |
| 1 | 632 to 669 (+37) | 67 to 65 (-2) | 14 to 22 (+8) | 0 before and after, every file |
| 2 | 632 to 669 (+37) | 67 to 65 (-2) | 14 to 22 (+8) | 0 before and after, every file |
| 3 | 632 to 669 (+37) | 67 to 65 (-2) | 14 to 22 (+8) | 0 before and after, every file |
| 4 | 632 to 669 (+37) | 66 to 64 (-2) | 14 to 22 (+8) | 0 before and after, every file |
| 5 | 632 to 669 (+37) | 67 to 65 (-2) | 14 to 22 (+8) | 0 before and after, every file |

The serve logs with the bridge literals (each bridge mask is one byte
longer than the literal, each client mask seven):

| Launch | File | Occurrences | Size | CR count |
| --- | --- | --- | --- | --- |
| 3 | leg3/gemma-4-31b_tp2_gmu0.98/serve.log | 1 | 25905 to 25906 | 75 before and after |
| 3 | leg3/gemma-4-31b_tp2_gmu0.9/serve.log | 1 | 26549 to 26550 | 53 |
| 3 | leg3/qwen3.8-27b_tp2_eager/serve.log | 1 | 28197 to 28198 | 70 |
| 3 | leg3/qwen3.8-27b_tp2_graph/serve.log | 1 | 35218 to 35219 | 127 |
| 3 | leg3/qwen4-35b-a3b-fp8_tp2/serve.log | 1 | 53003 to 53004 | 222 |
| 4 | leg4/gemma-4-31b_tp2_onlinefp8/serve.log | 4 | 22697 to 22701 | 13 |
| 4 | leg4/qwen3.8-27b-fp8_tp2_eager/serve.log | 4 | 27955 to 27959 | 75 |
| 4 | leg4/qwen3.8-27b-fp8_tp2_graph/serve.log | 1 | 37533 to 37534 | 143 |
| 4 | leg4/qwen4-35b-a3b-fp8_tp2_autolen/serve.log | 4 | 46375 to 46379 | 192 |
| 4 | leg4/qwen4-35b-a3b-fp8_tp2_eager_autolen/serve.log | 4 | 36642 to 36646 | 56 |
| 4 | leg4/qwen4-35b-a3b-fp8_tp2_gmu0.96_autolen/serve.log | 1 | 68098 to 68099 | 324 |
| 5 | leg5/gemma-4-31b_tp2_onlinefp8/serve.log | 4 | 23576 to 23580 | 13 |
| 5 | leg5/qwen3.8-27b-fp8_tp2_eager/serve.log | 4 | 26369 to 26373 | 57 |
| 5 | leg5/qwen3.8-27b-fp8_tp2_graph_autolen/serve.log | 4 | 41648 to 41652 | 192 |
| 5 | leg5/qwen4-35b-a3b-fp8_tp2_autolen/serve.log | 4 | 46374 to 46378 | 192 |
| 5 | leg5/qwen4-35b-a3b-fp8_tp2_eager_autolen/serve.log | 4 bridge, 7 client | 38800 to 38853 (+4, +49) | 56 |
| 5 | leg5/qwen4-35b-a3b-fp8_tp2_gmu0.96_maxseqs32_autolen/serve.log | 4 | 53303 to 53307 | 201 |

Launches 1 and 2 carry no bridge literal: in launch 1 no posture booted,
and in launch 2 every engine exited before its server line. The client
address occurs in one file only: the Qwen4 eager posture of launch 5, whose
engine was up when the pool probed the port.

## The census

The address classes swept over the assembled bank before the commit: the
RFC1918 ranges, a `root@` host form, private keys, passwords, tokens (the
leak sweep's six patterns, three passes: tracked, untracked, staged). The
legacy names (the legacy sweep's tokens, compounds, and leg-code shapes).
Both sweeps exit 0 over the bank. Three lines of the legacy sweep's allow
file cover names the host itself prints: the device's registered-mark name
in each preflight/gpus.csv, and two upstream build-output names in
build/build.log (UCX's UCT driver directory and a Rust crate).
