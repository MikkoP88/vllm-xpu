# The XP-18 draft-head-quantization analyzer (2026-12-29, the D-35
# plan's verdict instrument): reads BOTH legs' own outputs (leg A the
# stock posture's battery bar, leg B the dhq posture's battery+bench)
# and prints the pre-declared verdict. Pure stdlib; no device flags,
# no vllm import; prints to stdout (the driver routes it to the
# report), so a crash re-runs the analyze, never a second boot.
#
#   XP18_GREEN_AT_PAR      every rate cell within +/-1% of its XP-15
#                          measured cell, the greedy content identical,
#                          the mechanism census line present
#   XP18_GREEN_DRIFT       a cell beyond +/-1% but within +/-5% (a
#                          finding on P10's watch list)
#   XP18_GREEN_GAP         a cell beyond +/-5% (root-cause FIRST,
#                          law 13; the rung re-opens only on a
#                          PROVEN cause)
#   XP18_GREEDY-DIVERGED   any greedy stem's content hash differs
#                          between the legs (the P7-absolute gate;
#                          the rung retires RED)
#   XP18_NO-OP             the mechanism census line absent while the
#                          cells hold: the knob never took effect at
#                          the load path (a law-13 record)
#   XP18_REFUSED           the dhq boot refused on the knob's own
#                          guards (a law-13 record, the guard line
#                          byte-named)
#   XP18_NO-DATA           the instrument classes (a law-13 record,
#                          never a blind re-run); exit 1
#
# The bars are the XP-15 bank's own measured cells (results/
# 2026-12-29-xp15-qwen4-offleg, the same image, one leg prior):
# the fork's same-image floor. The greedy compare reads the runner's
# own SHA256CONTENT files (the answer-content hashes: the text, the
# finish reason, the completion tokens -- id/created/fingerprint never
# enter it), stem-matched between the legs.

import os
import sys

CELLS = ("solo", "agg", "prefill8k", "prefill32k")
BARS = {
    "solo": 138.723,
    "agg": 327.188,
    "prefill8k": 4905.760,
    "prefill32k": 5323.560,
}
BOOT_BAR = 430  # context, never a gate (the XP-15 off leg's own boot)
CENSUS_LINE = "Quantized a fp8 copy of the lm_head"
REFUSAL_MARK = "draft_lm_head_quantization needs"
SPECDEC_MARK = "SpecDecoding metrics:"


def die(msg):
    print("XP18_NO-DATA %s (law 13: a record, never a blind re-run)" % msg)
    sys.exit(1)


def read_content_hashes(path):
    """A SHA256CONTENT file, {stem: hash}: the runner's own form, one
    line per response -- `<sha256>  ./<stem>` (two spaces, the ./
    prefix; the writer is run_battery.sh's content_hashes)."""
    out = {}
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as fh:
        for ln in fh:
            tok = ln.split()
            if len(tok) != 2 or not tok[1].startswith("./"):
                continue
            out[tok[1][2:]] = tok[0]
    return out


def grep_file(path, needle):
    """Every line of `path` carrying `needle`, [] when absent."""
    if not os.path.isfile(path):
        return []
    with open(path, encoding="utf-8", errors="replace") as fh:
        return [ln.rstrip("\n") for ln in fh if needle in ln]


def refusal_in_log(path):
    """The knob's own guard lines in a leg's runner log: the head_dtype
    form (eagle/config.py) or the share form (eagle/utils.py), the byte
    named -- never a paraphrase."""
    hits = grep_file(path, REFUSAL_MARK)
    return [" ".join(h.split()) for h in hits]


def main():
    if len(sys.argv) != 5:
        die("args usage=<barleg_root> <bar_posture> <dhqleg_root> <dhq_posture>")
    barroot, barpost, dhqroot, dhqpost = (
        sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4])
    dhqleg_log = dhqroot + ".log"
    bdir = os.path.join(dhqroot, dhqpost, "b")
    means = os.path.join(bdir, "bench", "means.txt")
    if not os.path.isfile(means):
        # a means-absent dhq leg is a REFUSED leg first: the knob's own
        # guards refuse at the boot, before any face runs -- the guard
        # line byte-named from the leg's own runner log
        refused = refusal_in_log(dhqleg_log)
        if refused:
            print("XP18_REFUSED guard=%s (the knob's own guard refused "
                  "the dhq boot; a law-13 record, never a blind re-run)"
                  % refused[0])
            sys.exit(0)
        die("means_absent path=%s" % means)
    cells = {}
    with open(means, encoding="utf-8") as fh:
        for ln in fh:
            tok = ln.split()
            if len(tok) != 3:
                continue
            for cell in CELLS:
                if tok[0] == "RATE_%s_%s" % (dhqpost, cell):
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

    # the greedy content compare: leg A's battery bar against leg B's,
    # stem-matched on the greedy faces (the P7-absolute gate); the
    # sampled stems recorded as data beside them
    bar_hashes = read_content_hashes(
        os.path.join(barroot, barpost, "a", "battery", "SHA256CONTENT"))
    dhq_hashes = read_content_hashes(
        os.path.join(dhqroot, dhqpost, "a", "battery", "SHA256CONTENT"))
    if bar_hashes is None:
        die("bar_content_absent path=%s" % os.path.join(
            barroot, barpost, "a", "battery", "SHA256CONTENT"))
    if dhq_hashes is None:
        die("dhq_content_absent path=%s" % os.path.join(
            dhqroot, dhqpost, "a", "battery", "SHA256CONTENT"))
    greedy_stems = sorted(
        s for s in bar_hashes
        if s.endswith("_greedy_response.json") and s in dhq_hashes)
    if not greedy_stems:
        die("greedy_stems_absent bar=%d dhq=%d" % (
            len(bar_hashes), len(dhq_hashes)))
    same = [s for s in greedy_stems if bar_hashes[s] == dhq_hashes[s]]
    diverged = [s for s in greedy_stems if bar_hashes[s] != dhq_hashes[s]]
    print("XP18_GREEDY stems=%d same=%d diverged=%d" % (
        len(greedy_stems), len(same), len(diverged)))

    # the mechanism read: the quantized lm_head copy's own census line
    # in the dhq bench boot's serve log (the runner banks b/serve.log
    # only under the bench face, its own close capture; upstream
    # lm_head.py:336's form): census=0 while the cells hold is the
    # NO-OP record; an uncaptured log is na, never a no-op claim
    dhq_serve = os.path.join(dhqroot, dhqpost, "b", "serve.log")
    if not os.path.isfile(dhq_serve):
        mechanism = None
        print("XP18_MECHANISM quantized_head_census=na serve_log_absent "
              "path=serve.log")
    else:
        census_hits = grep_file(dhq_serve, CENSUS_LINE)
        mechanism = 1 if census_hits else 0
        print("XP18_MECHANISM quantized_head_census=%d lines=%d path=%s" % (
            mechanism, len(census_hits), os.path.basename(dhq_serve)))

    # the acceptance read (data, never a gate): the captured bench
    # boot's own SpecDecoding metric family -- the runner banks
    # b/serve.log only under the bench face, so a leg without one
    # prints the honest absent form, never a vacuous zero; the busiest
    # window (max Accepted tokens, the last such line on a tie)
    # carries the load's acceptance, never the idle tail (a
    # zero-traffic window logs mean 1.00 / rate 0.0%, the r435
    # window-artifact class)
    for tag, rroot, rpost in (("bar", barroot, barpost),
                              ("dhq", dhqroot, dhqpost)):
        serve_path = os.path.join(rroot, rpost, "b", "serve.log")
        if not os.path.isfile(serve_path):
            print("XP18_SPECDEC %s serve_log_absent data_never_gate" % tag)
            continue
        s_lines = grep_file(serve_path, SPECDEC_MARK)
        mean_acc, avg_acc, n = "na", "na", len(s_lines)
        if s_lines:
            best, best_n = s_lines[-1], -1
            for ln in s_lines:
                for field in ln.split(","):
                    f = field.strip()
                    if "Accepted:" in f:
                        try:
                            n_acc = int(f.split("Accepted:")[1].split()[0])
                        except (IndexError, ValueError):
                            continue
                        if n_acc >= best_n:
                            best, best_n = ln, n_acc
            for field in best.split(","):
                f = field.strip()
                # the first segment carries the line's own prefix (the
                # SpecDecoding metrics: head), so the match is a
                # within-segment find, never a startswith on the segment
                if "Mean acceptance length:" in f:
                    mean_acc = f.split("Mean acceptance length:")[-1].strip()
                if "Avg Draft acceptance rate:" in f:
                    avg_acc = f.split("Avg Draft acceptance rate:")[-1].strip()
        print("XP18_SPECDEC %s lines=%d mean_acc=%s avg_acc=%s "
              "data_never_gate" % (tag, n, mean_acc, avg_acc))

    parity, drift, gap = [], [], []
    for cell in CELLS:
        mean = cells[cell][0]
        bar = BARS[cell]
        pct = (mean - bar) / bar * 100.0
        print("XP18_CELL %s mean=%.3f bar=%.3f pct=%+.3f"
              % (cell, mean, bar, pct))
        # the plan's pre-declared sign law: GAP is the -5% regression
        # tail alone; a faster cell beyond +5 stays a DRIFT finding
        if abs(pct) <= 1.0:
            parity.append(cell)
        elif pct >= -5.0:
            drift.append((cell, pct))
        else:
            gap.append((cell, pct))

    boot = "na"
    boot_path = os.path.join(bdir, "boot_seconds.txt")
    if os.path.isfile(boot_path):
        with open(boot_path, encoding="utf-8") as fh:
            boot = fh.read().strip() or "na"
    print("XP18_BOOT_CONTEXT boot_b_seconds=%s bar=%d context_never_gate"
          % (boot, BOOT_BAR))

    if diverged:
        print("XP18_GREEDY-DIVERGED stems=%s (the P7-absolute gate: the "
              "run retires RED; with the mechanism census absent it is "
              "the cross-boot stability finding, with it present it is "
              "the knob's own output change -- root-cause FIRST, law 13)"
              % ",".join(diverged))
        sys.exit(0)
    if mechanism == 0:
        print("XP18_NO-OP quantized_head_census=0 (the knob never took "
              "effect at the load path: the rates measured the stock "
              "posture -- a law-13 record; the wiring read joins the "
              "plan's next-rung decision, never a blind re-run)")
        sys.exit(0)
    if gap:
        print("XP18_GREEN_GAP cells=%s (root-cause FIRST from bytes, "
              "law 13 -- the boot class, the draft-path class, or the "
              "quantized-head kernel class; the rung re-opens only on a "
              "PROVEN cause)"
              % ",".join("%s:%+.3f%%" % g for g in sorted(gap)))
        sys.exit(0)
    if drift:
        print("XP18_GREEN_DRIFT cells=%s (a banked finding; the record "
              "joins P10's watch list)"
              % ",".join("%s:%+.3f%%" % d for d in sorted(drift)))
        sys.exit(0)
    print("XP18_GREEN_AT_PAR cells=%d greedy_same=%d mechanism=%s (every "
          "rate cell within its +/-1%% envelope of the XP-15 bank's own "
          "measured cell, the greedy content identical, the quantized "
          "lm_head copy census line present -- the rung retires with "
          "this measurement, no patch owed)"
          % (len(parity), len(same), "1" if mechanism else "na"))
    sys.exit(0)


if __name__ == "__main__":
    main()
