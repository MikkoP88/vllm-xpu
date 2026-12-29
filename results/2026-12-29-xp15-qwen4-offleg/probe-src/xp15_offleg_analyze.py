# The XP-15 off-leg analyzer (2026-12-28, the D-35 plan's verdict
# instrument): reads the leg's own measured cells (the runner's bench
# face outputs) and prints the pre-declared verdict against the fork's
# rc1-era bars. Pure stdlib; no device flags, no vllm import; prints to
# stdout (the driver routes it to the report), so a crash re-runs the
# analyze, never a second boot.
#
#   XP15_PARITY_OK  every rate cell within +/-1% of its rc1 bar
#   XP15_DRIFT      a cell beyond +/-1% but within +/-5% (a finding;
#                   the candidate still retires at par)
#   XP15_GAP        a cell beyond +/-5% (root-cause FIRST, law 13;
#                   only a PROVEN hc-ops cause opens the on leg)
#   XP15_NO-DATA    the instrument classes (a law-13 record, never a
#                   blind re-run); exit 1
#
# The bars are the fork's own P0.3 stock baseline (2026-12-20, image
# v0.36.0rc1-0a987f57), the banked leg3-vs-leg4 envelope +/-1%: the
# predecessor banked no canonical bar (its P7.8 never ran; the plan's
# bars-locating record).
import os
import sys

CELLS = ("solo", "agg", "prefill8k", "prefill32k")
BARS = {
    "solo": 138.628,
    "agg": 328.905,
    "prefill8k": 4917.15,
    "prefill32k": 5328.53,
}
BOOT_BAR = 379  # context, never a gate


def die(msg):
    print("XP15_NO-DATA %s (law 13: a record, never a blind re-run)" % msg)
    sys.exit(1)


def main():
    if len(sys.argv) != 3:
        die("args usage=<legroot> <posture>")
    root, posture = sys.argv[1], sys.argv[2]
    bdir = os.path.join(root, posture, "b")
    means = os.path.join(bdir, "bench", "means.txt")
    if not os.path.isfile(means):
        die("means_absent path=%s" % means)
    cells = {}
    with open(means, encoding="utf-8") as fh:
        for ln in fh:
            tok = ln.split()
            if len(tok) != 3:
                continue
            for cell in CELLS:
                if tok[0] == "RATE_%s_%s" % (posture, cell):
                    mean_s = tok[1]
                    runs_s = tok[2]
                    if not mean_s.startswith("mean_tok_s="):
                        continue
                    if not runs_s.startswith("runs="):
                        continue
                    try:
                        runs = int(runs_s[5:])
                        mean = float(mean_s[11:])
                    except ValueError:
                        continue
                    cells[cell] = (mean, runs)
    missing = [c for c in CELLS if c not in cells]
    if missing:
        die("cells_absent cells=%s" % ",".join(sorted(missing)))
    zero = [c for c in CELLS if cells[c][1] == 0]
    if zero:
        die("cells_runs0 cells=%s" % ",".join(sorted(zero)))

    parity, drift, gap = [], [], []
    for cell in CELLS:
        mean = cells[cell][0]
        bar = BARS[cell]
        pct = (mean - bar) / bar * 100.0
        print("XP15_CELL %s mean=%.3f bar=%.3f pct=%+.3f"
              % (cell, mean, bar, pct))
        if abs(pct) <= 1.0:
            parity.append(cell)
        elif abs(pct) <= 5.0:
            drift.append((cell, pct))
        else:
            gap.append((cell, pct))

    boot = "na"
    boot_path = os.path.join(bdir, "boot_seconds.txt")
    if os.path.isfile(boot_path):
        with open(boot_path, encoding="utf-8") as fh:
            boot = fh.read().strip() or "na"
    print("XP15_BOOT_CONTEXT boot_b_seconds=%s bar=%d context_never_gate"
          % (boot, BOOT_BAR))

    if gap:
        print("XP15_GAP cells=%s (root-cause FIRST from bytes, law 13: "
              "the rebase, the boot class, or the hc-ops path -- only a "
              "PROVEN hc-ops cause opens the on-leg rung)"
              % ",".join("%s:%+.3f%%" % g for g in sorted(gap)))
        sys.exit(0)
    if drift:
        print("XP15_DRIFT cells=%s (a banked finding; the candidate "
              "still retires at par; the record joins P10's watch list)"
              % ",".join("%s:%+.3f%%" % d for d in sorted(drift)))
        sys.exit(0)
    print("XP15_PARITY_OK cells=%d (every rate cell within its +/-1%% "
          "envelope; the tag's fused hyper-connection operations "
          "measured at par; XP-15 retires in the ledger with this "
          "measurement, no patch owed)" % len(parity))
    sys.exit(0)


if __name__ == "__main__":
    main()
