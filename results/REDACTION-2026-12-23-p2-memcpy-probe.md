# Redaction note: 2026-12-23-p2-memcpy-probe, launch 1

The launch-1 tree was fetched with a host manifest and verified before
staging: 45 tree files plus the leg log, all 46 manifest entries checked
md5-identical. The raw fetch remains outside the repository.
`host-manifest.md5` records the fetched digests, so the masked files are
intentionally different from their raw fetch digests. The staged tree
masks only the following byte-exact replacements; every native CR count
is preserved (all files carry zero CR bytes).

| File | Mask and count | Byte delta | CR |
| --- | --- | ---: | ---: |
| `results/2026-12-23-p2-memcpy-probe/launch1/close/restore.log` | `RESTORE_` x9, `restore_` x3, `<legcode>` x1 | 632 to 685 (+53) | 0 |
| `results/2026-12-23-p2-memcpy-probe/launch1/preflight/reference.txt` | `<reference-image>` x1 | 67 to 65 (-2) | 0 |
| `results/2026-12-23-p2-memcpy-probe/launch1/reference_stop.log` | `<reference-container>` x1 | 14 to 22 (+8) | 0 |

The masks remove the predecessor markers the legacy sweep's token test
flags (the restore recipe's line prefixes and path segments, the settle
guard's leg code, and the reference engine's image
and container names); the verdict and this note contain placeholders
only. No host, pool or private-range address appears anywhere in the
fetched tree: the address census's only IPv4-shaped strings are Ubuntu
package version strings (`…ubuntu24.04` forms) and the only
password-class strings are the `base-passwd` and `passwd` package
descriptions. The two full kernel-ring captures (`dmesg_before`,
`dmesg_after`) are not banked — the ring names docker's
interfaces by random hex and the `typos` hook reads the three-letter runs
between the digits as misspellings; their digests remain in the manifest
and the host's leg directory holds them, and the banked evidence is the
stamped window file `results/2026-12-23-p2-memcpy-probe/launch1/close/kernel_events.txt` (empty,
`window=0`). The device name in the four `memcpy-probe/*/xpu_memcpy_probe.json`
records and in `results/2026-12-23-p2-memcpy-probe/launch1/preflight/gpus.csv` remains at the allowed census sites
(the gpus.csv entry already in `tools/vllm-xpu/legacy_sweep.allow`; the
probe-record entry added with this bank).
