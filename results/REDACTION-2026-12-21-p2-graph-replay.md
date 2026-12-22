# Redaction note: 2026-12-21-p2-graph-replay

The bank `results/2026-12-21-p2-graph-replay/` carries the log and the tree
of one graph replay leg on the hardware host exactly as the host wrote them
and the whole-runner twin's two logs as this machine wrote them, except for
the lines censused below. Every mask is byte-exact (a binary read-modify-write;
MSYS `sed` injects CRLF), the native CR count of every touched file is
preserved, and each delta is proven against the bytes the host produced
while the pass ran: the fetched tree holds the original file, the host
manifest its digest (every one of the 25 digests verified against the
fetched originals by the verdict's generator), and the staged copy differs
by exactly the mask's byte count.

## The masks

| Mask | Stands for | Why it is masked |
| --- | --- | --- |
| `<legcode>` | the reference recipe's three-digit leg code | a legacy name of the predecessor project: in the name the recipe's settle guard gives the reset class (1 occurrence) |
| `<reference-image>` | the reference engine's image name | a donor image name (1 occurrence) |
| `<reference-container>` | the reference engine's container name | a legacy name (1 occurrence) |
| `RESTORE_`, `restore_` | the reference recipe's marker prefix | a legacy name; the markers keep their suffix (`RESTORE_FINAL`, `restore_serve_only`; 9 + 3 occurrences) |

## The files and their byte deltas

The three reference files of the leg (close/restore.log,
preflight/reference.txt, reference_stop.log), the pass's own counts (12
marker literals, 1 leg code, 1 image name, 1 container name) and its
byte-delta proof, with each file's native CR count read before and after
the pass:

| File | Pristine md5 | Bytes: pristine to banked | Banked md5 | CR before / after |
| --- | --- | --- | --- | --- |
| close/restore.log | `da60a084` | 632 to 685 (+53) | `4949a8d4` | 0 / 0 |
| preflight/reference.txt | `59dcf855` | 67 to 65 (-2) | `2022bcd1` | 0 / 0 |
| reference_stop.log | `34b0c9b6` | 14 to 22 (+8) | `5564ec63` | 0 / 0 |

No other file of the leg was touched: every other banked file's digest
is equal to its line in `host-manifest.md5` (the generator asserts it),
and the two kernel-ring captures are not in the bank (the verdict says
why). The leg carries no host address: the runner runs on the host and
prints none, the twin logs are this machine's, and the census over the
fetched tree before the pass found no dotted quad outside the loopback
and bind forms; the leak sweep's tracked, untracked and staged passes are
clean on the bank.

## The residue the sweeps allow

The census over the whole bank after the pass finds three classes, none an
address or a secret, each allowed by a sweep's own rule:

- the device's registered-mark name (the card's own name, with Intel's (R) and (TM) marks), as the monitor prints it in
  `results/2026-12-21-p2-graph-replay/launch1/preflight/gpus.csv` (2 lines) and as torch's device census prints it
  in `results/2026-12-21-p2-graph-replay/launch1/graph-probe/xpu_graph_replay_probe.json` (1 line, the `census.device`
  field) — the legacy sweep's allow file carries one line-level exception per
  emitter (`results/.*/preflight/gpus\.csv` since the first banks;
  `results/.*/graph-probe/xpu_graph_replay_probe\.json` added for this bank, the
  same class, the device's own name);
- three version strings in `results/2026-12-21-p2-graph-replay/launch1/preflight/toolchain.txt` (`5.0.0.93`,
  `0.2.1.1`, `2.33.0.202`), package versions the toolchain census prints, read
  by no sweep as an address.
