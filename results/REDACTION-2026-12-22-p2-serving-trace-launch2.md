# Redaction note: 2026-12-22-p2-serving-trace, launch 2

The launch-2 tree was fetched with a host manifest and verified before
staging: 433 tree files plus the leg log, with all 434 manifest entries
checked. The raw fetch remains outside the repository. The staged tree masks
only the following byte-exact replacements; every native CR count is
preserved, and the launch-1 files are unchanged.

| File | Mask and count | Byte delta | CR |
| --- | --- | ---: | ---: |
| `results/2026-12-22-p2-serving-trace/launch2/close/restore.log` | `RESTORE_` x9, `restore_` x3, `<legcode>` x1 | 632 to 685 (+53) | 0 |
| `results/2026-12-22-p2-serving-trace/launch2/preflight/reference.txt` | `<reference-image>` x1 | 67 to 65 (-2) | 0 |
| `results/2026-12-22-p2-serving-trace/launch2/reference_stop.log` | `<reference-container>` x1 | 14 to 22 (+8) | 0 |
| `results/2026-12-22-p2-serving-trace/launch2/qwen3.8-27b-fp8_tp2_target/boot/serve.log` | `<rig-addr>` x7, `<docker-gw>` x37, `<docker-ip>` x1 | 84324 to 84362 (+38) | 247 |
| `results/2026-12-22-p2-serving-trace/launch2/qwen3.8-27b-fp8_tp2_target_nospec/boot/serve.log` | `<pool-addr>` x6, `<docker-gw>` x36, `<docker-ip>` x1 | 65616 to 65659 (+43) | 105 |

The address masks were applied to the fetched bytes, not to a rendered log.
The host address and every private-range address were removed from the staged
serve logs; the replacement counts above are the complete census. The raw
`host-manifest-launch2.md5` records the fetched digests, so the masked files
are intentionally different from their raw fetch digests. No other launch-2
file contained a private-range address or one of the masked legacy markers.
The device name in `results/2026-12-22-p2-serving-trace/launch2/preflight/gpus.csv` remains at the allowed
preflight census site, as in launch 1.

The four files under `twin/` are the twin authoring runs, including the two
corrected green runs used before launch 2. They were copied without content
edits. The launch-2 verdict and this note contain placeholders only.
