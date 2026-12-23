# Redaction note: 2026-12-22-p2-serving-trace, launch 3

The launch-3 tree was fetched with a host manifest and verified before
staging: 433 tree files plus the leg log, with all 434 manifest entries
checked. The raw fetch remains outside the repository. The staged tree masks
only the following byte-exact replacements; every native CR count is
preserved, and the launch-1 and launch-2 files are unchanged.

| File | Mask and count | Byte delta | CR |
| --- | --- | ---: | ---: |
| `results/2026-12-22-p2-serving-trace/launch3/close/restore.log` | `RESTORE_` x9, `restore_` x3, `<legcode>` x1 | 632 to 685 (+53) | 0 |
| `results/2026-12-22-p2-serving-trace/launch3/preflight/reference.txt` | `<reference-image>` x1 | 67 to 65 (-2) | 0 |
| `results/2026-12-22-p2-serving-trace/launch3/reference_stop.log` | `<reference-container>` x1 | 14 to 22 (+8) | 0 |
| `results/2026-12-22-p2-serving-trace/launch3/qwen3.8-27b-fp8_tp2_target/boot/serve.log` | `<docker-gw>` x36, `<docker-ip>` x1 | 81772 to 81809 (+37) | 246 |
| `results/2026-12-22-p2-serving-trace/launch3/qwen3.8-27b-fp8_tp2_target_nospec/boot/serve.log` | `<rig-addr>` x7, `<pool-addr>` x6, `<docker-gw>` x37, `<docker-ip>` x1 | 67817 to 67861 (+44) | 105 |

The address masks were applied to the fetched bytes, not to a rendered log.
The host address and every private-range address were removed from the staged
serve logs; the replacement counts above are the complete census. The raw
`host-manifest-launch3.md5` records the fetched digests, so the masked files
are intentionally different from their raw fetch digests. No other launch-3
file contained a private-range address or one of the masked legacy markers.
The device name in `results/2026-12-22-p2-serving-trace/launch3/preflight/gpus.csv` remains at the allowed
preflight census site, as in launches 1 and 2.

The eight files under `twin/` are the launch-3 twin authoring runs (`launch3_runner_twin` runs 1, 2, 3, 4 sha256 `9d5898844455334d…`; `launch3_summary_twin` runs 1, 2, 3, 4 sha256 `01f8610e4d3a2533…`),
all green on their faces (`TWIN: 76 ok, 0 failed` and `TWIN: 16 ok, 0 failed`);
runs 3 + 4 of each pair are the byte-identical green runs on the committed
bytes that preceded launch 3. They were copied without content edits. The
launch-3 verdict and this note contain placeholders only.
