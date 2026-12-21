# Redaction note: 2026-12-21-p0-gemma-reference

The bank `results/2026-12-21-p0-gemma-reference/` carries the log and the tree
of one battery leg on the hardware host exactly as the host wrote them and
the whole-runner twin's two logs as this machine wrote them, except for the
lines censused below. Every mask is byte-exact (`perl -pi`; MSYS `sed`
injects CRLF), the native CR count of every touched file is preserved, and
each delta is proven against the bytes the host produced while the pass ran:
the fetched tree holds the original file, the host manifest its digest, and
the staged copy differs by exactly the mask's byte count.

## The masks

| Mask | Stands for | Why it is masked |
| --- | --- | --- |
| `<rig-addr>` | the hardware host's own address | the client address of the pool's identity probes as the engine's access log names them (`GET /v1/models` on the published port); a real host address, the first class the leak sweep reads; ten bytes, so the mask is length-neutral (42 occurrences in 6 files) |
| `<legcode>` | the reference recipe's three-digit leg code | a legacy name of the predecessor project: in the restore recipe's path, in the name its settle guard gives the reset class, and in a file name of the remedy's record (the code is bounded by a non-alphanumeric on both sides, so a code inside a file name is seen) |
| `<reference-image>` | the reference engine's image name | a donor image name |
| `<reference-container>` | the reference engine's container name | a legacy name |
| `host_view` | the reference image's own prefix | a donor's name: the JIT build-directory prefix in the listings of the host's temporary directory that the restore recipe captured (`host_view_<pid>`: the directory's own suffix stays; 42 occurrences in 2 files) and as the prefix of the image's own knob in a boot line (stripped, `W13B=1`; 1 occurrence) |
| `<reference-pkg>` | the reference image's package name | a donor's name, in the file paths of the workers' stack frames the recipe's two py-spy captures recorded (the frame's file and line stay; 5 occurrences) |
| `10.100.8.<client>` | the last octet of a probing pool client's address | the access log names the client of every request; the class's first three octets stay (the sweep's four-octet pattern does not match them), the last octet never enters a tracked file (35 occurrences) |
| `RESTORE_`, `restore_` | the reference recipe's marker prefix | a legacy name; the markers keep their suffix (`RESTORE_FINAL`, `restore_serve_only`; in the restore evidence `RESTORE_KERNEL_EVENTS`, `RESTORE_STALE_BATON_DIRS_REMOVED`) |
| `<bridge-ip>`, `<bridge-gw>` | the Docker default bridge's container address and gateway | not a host or a client address (every Docker host defaults to the same bridge), but the leak sweep reads them as RFC1918, and an allow entry would hide a real address under the same pattern; masked instead (312 occurrences) |

## The files and their byte deltas

The three reference files of the leg (close/restore.log,
preflight/reference.txt, reference_stop.log), the pass's own counts before
the mask (15 + 3 + 2 marker literals, 2 leg code, 1 image name, 1 container name) and its byte-delta proof:

| Leg | restore.log | reference.txt | reference_stop.log | CR count |
| --- | --- | --- | --- | --- |
| 6 | 4972 to 5038 (+66) | 67 to 65 (-2) | 14 to 22 (+8) | close/restore.log: 1 before, 1 after; preflight/reference.txt: 0 before, 0 after; reference_stop.log: 0 before, 0 after |

The restore evidence the recipe wrote while the leg's close stalled (the
directory `restore-evidence/`) and the leg's own restore log carry the reference
pass's classes again — the recipe's census markers (12 literals), in
the remedy's record its two path names (4 + 1 literals) and two
leg codes (2) — and three classes that pass never met: the reference
image's JIT build-directory prefix in the listings of the host's temporary
directory (42 occurrences: 28 in the leg's restore log,
14 in the evidence's own listing), the same prefix on
the image's own knob name in one boot line of the leg's restore log
(1, stripped: the legacy sweep lowercases and reads the prefix as
the token) and the reference image's package name in the workers' stack
frames (5 across the two py-spy captures). The pass over the
16 files, its per-file counts and its byte-delta proof
(8 files carried none and are byte-identical):

| File | Marker literals | Directory prefix | Knob prefix | Package name | Path names | Leg code | Size | CR count |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| after_fail.txt | 0 | 14 | 0 | 0 | 0 | 0 | 1837 to 1767 (-70) | 1 before, 1 after |
| cleanup.txt | 1 | 0 | 0 | 0 | 0 | 0 | 31 to 35 (+4) | 0 |
| cleanup_2.txt | 1 | 0 | 0 | 0 | 0 | 0 | 31 to 35 (+4) | 0 |
| coredump_reasons.txt | 0 | 0 | 0 | 0 | 0 | 0 | 486 (unchanged) | 0 |
| counts.txt | 0 | 0 | 0 | 0 | 0 | 0 | 94 (unchanged) | 0 |
| dmesg_leg6_window.txt | 0 | 0 | 0 | 0 | 0 | 0 | 11460 (unchanged) | 0 |
| dmesg_new.txt | 0 | 0 | 0 | 0 | 0 | 0 | 0 (unchanged) | 0 |
| host_view_dirs_before.txt | 0 | 0 | 0 | 0 | 0 | 0 | 118 (unchanged) | 0 |
| kernel.txt | 1 | 0 | 0 | 0 | 0 | 0 | 104 to 108 (+4) | 0 |
| pyspy_after_fail.txt | 0 | 0 | 0 | 3 | 0 | 0 | 5132 to 5147 (+15) | 0 |
| pyspy_after_fail_2.txt | 0 | 0 | 0 | 2 | 0 | 0 | 4572 to 4582 (+10) | 0 |
| remedy_identity.json | 0 | 0 | 0 | 0 | 0 | 0 | 467 (unchanged) | 0 |
| remedy_kernel_after.txt | 0 | 0 | 0 | 0 | 0 | 0 | 856 (unchanged) | 0 |
| remedy_recipe.log | 9 | 0 | 0 | 0 | 4 + 1 | 2 | 802 to 836 (+34) | 0 |
| restore.log | 0 | 28 | 1 | 0 | 0 | 0 | 5038 to 4893 (-145) | 1 before, 1 after |
| window.txt | 0 | 0 | 0 | 0 | 0 | 0 | 61 (unchanged) | 0 |

The leg's restore log is in both tables: the reference pass took it from
4972 to 5038 bytes, this pass
from 5038 to 4893; its one native
CR survives both.

The files that carried the host's address (each mask is length-neutral, so
the size is the proof and the count is the pass's own):

| Leg | File | Occurrences | Size | CR count |
| --- | --- | --- | --- | --- |
| leg6 | leg6/gemma-4-31b-it_tp2_published/a/serve.log | 7 | 26100 (unchanged) | 13 |
| leg6 | leg6/gemma-4-31b-it_tp2_published/b/serve.log | 7 | 35107 (unchanged) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_published/a/serve.log | 7 | 30227 (unchanged) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_published/b/serve.log | 7 | 34667 (unchanged) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_target/a/serve.log | 7 | 30441 (unchanged) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_target/b/serve.log | 7 | 38271 (unchanged) | 13 |

The files with the bridge and client literals (each bridge mask is one byte
longer than the literal, each client mask seven):

| Leg | File | Occurrences | Size | CR count |
| --- | --- | --- | --- | --- |
| leg6 | leg6/gemma-4-31b-it_tp2_published/a/serve.log | 24 bridge | 26100 to 26124 (+24 bridge) | 13 |
| leg6 | leg6/gemma-4-31b-it_tp2_published/b/serve.log | 76 bridge, 7 client | 35107 to 35232 (+76 bridge, +49 client) | 13 |
| leg6 | leg6/gemma-4-31b-it_tp2_published/c/serve.log | 6 bridge | 23197 to 23203 (+6 bridge) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_published/a/serve.log | 23 bridge, 7 client | 30227 to 30299 (+23 bridge, +49 client) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_published/b/serve.log | 76 bridge, 7 client | 34667 to 34792 (+76 bridge, +49 client) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_published/c/serve.log | 6 bridge | 23201 to 23207 (+6 bridge) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_target/a/serve.log | 23 bridge, 7 client | 30441 to 30513 (+23 bridge, +49 client) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_target/b/serve.log | 72 bridge, 7 client | 38271 to 38392 (+72 bridge, +49 client) | 13 |
| leg6 | leg6/gemma-4-31b_tp2_target/c/serve.log | 6 bridge | 23415 to 23421 (+6 bridge) | 13 |

No file carried the local scratch path: the pass ran over the twin logs, and its log is empty.

## The census

The residue census over the assembled bank after the passes: the host's
address in 0 files; the dotted quads that remain are the
bind addresses the engines print (9 times `0.0.0.0`, 81 times `127.0.0.1`)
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
