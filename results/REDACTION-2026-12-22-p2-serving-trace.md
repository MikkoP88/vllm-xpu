# Redaction note: 2026-12-22-p2-serving-trace

The bank `results/2026-12-22-p2-serving-trace/` carries the log and the
tree of the serving-trace leg's launch 1 on the hardware host exactly as
the host wrote them, and three captures read from the host during the
wedge, except for the lines censused below. Every mask over a fetched
file is byte-exact (a binary read-modify-write; MSYS `sed` injects CRLF),
the native CR count of every touched file is preserved, and each delta is
proven against the bytes the host produced: the fetched tree holds the
original file and the host manifest (`host-manifest.md5`) its digest,
and the staged copy differs by exactly the mask's byte count.

## The masks

| Mask | Stands for | Why it is masked |
| --- | --- | --- |
| `<legcode>` | the reference recipe's three-digit leg code | a legacy name of the predecessor project: in the settle guard's name for the reset class (1 occurrence) |
| `<reference-image>` | the reference engine's image name | a donor image name (1 occurrence) |
| `<reference-container>` | the reference engine's container name | a legacy name (1 occurrence) |
| `RESTORE_`, `restore_` | the reference recipe's marker prefix | a legacy name; the markers keep their suffix (`RESTORE_FINAL`, `restore_serve_only`; 9 + 3 occurrences) |
| `<device>` | the graphics card's registered-mark name as the monitor prints it | the sweep reads the hardware's name as a name outside the one census path it allows (`results/2026-12-22-p2-serving-trace/launch1/preflight/gpus.csv`); this capture sits beside the tree, so it is masked (2 occurrences) |
| `<docker-gw>`, `<docker-ip>` | the docker bridge gateway and the posture container's own bridge address | private-range addresses in the API server's access log, which logs every HTTP response while the profiler is enabled (6 + 1 occurrences) |
| `<rig-addr>`, `<pool-addr>` | the host's address and the pool clients' addresses | masked at capture by the read wrapper, before the bytes left the host's ssh stream (7 + 6 occurrences); the raw bytes were never written here |

## The files and their byte deltas

The pass's own counts, each file's native CR count read before and after:

- `results/2026-12-22-p2-serving-trace/launch1/close/restore.log`: the recipe's marker prefix to `RESTORE_`
  ×9 and to `restore_` ×3 (upper and lower case), the leg code to
  `<legcode>` ×1; 632 to 685 bytes (+53); CR 0.
- `results/2026-12-22-p2-serving-trace/launch1/preflight/reference.txt`: the image name to
  `<reference-image>` ×1; 67 to 65 bytes (−2); CR 0.
- `results/2026-12-22-p2-serving-trace/launch1/reference_stop.log`: the container name to `<reference-container>` ×1;
  14 to 22 bytes (+8); CR 0.
- `results/2026-12-22-p2-serving-trace/launch1.wedge-capture-1103.txt`: the device name to `<device>` ×2;
  3468 to 3418 bytes (−50); CR 0.
- `results/2026-12-22-p2-serving-trace/launch1.serve-log-masked.txt`: the bridge addresses to `<docker-gw>` ×6
  and `<docker-ip>` ×1, the second pass over the capture-time masks;
  125252 to 125259 bytes (+7); CR 250, preserved.

The serve log is not a fetched file: the runner writes a posture's serve
log only at the posture's end, which this posture never reached, and the
container was removed at the close. The capture is the `docker logs` of
the exited container read at 11:05Z through the read wrapper, whose
`sed` masked the host and pool addresses on the stream (the two literal
marks above); the bridge addresses were then masked by the byte-exact
pass. Its digest is therefore this machine's, not the host manifest's.

The residue census over the whole bank after the passes: no private-range
address (the leak sweep's own class), no legacy name outside
`results/2026-12-22-p2-serving-trace/launch1/preflight/gpus.csv`'s allowed device line, and three package versions in
`results/2026-12-22-p2-serving-trace/launch1/preflight/toolchain.txt` that the quad census reads as addresses and the
gates do not (`5.0.0.93`, `0.2.1.1`, `2.33.0.202`). The `typos` hook reads
the bank clean; both kernel ring files of the tree are the runner's
83-byte digests, not the ring.
