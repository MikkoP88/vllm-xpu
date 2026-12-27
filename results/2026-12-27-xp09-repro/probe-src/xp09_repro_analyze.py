#!/usr/bin/env python3
# The XP-09 repeat-divergence repro analyzer (the D-35 plan
# .scratch/xp09_repro_plan.md; pure stdlib, no device, no vllm -- reads the
# leg's own response JSONs and prints the XP09_REPRO_ report the driver
# greps into its log). Run rig-side over one leg's output root:
#
#   xp09_repro_analyze.py <leg-dir> <lane-label>
#
# <leg-dir> is the runner's VLLM_TEST_XPU_OUT for a single-posture leg; it
# holds one posture directory whose boot a carries the six passes:
# battery (A, unsalted, boot-fresh cold), battery_repeat (B, the stock
# salt, cold), repro_c / repro_d (two fresh cold salts), repro_e (unsalted
# again -- warm, rides A's blocks), repro_f (the stock salt again -- warm,
# rides B's namespace). The chat text filter is the battery's own
# (content + reasoning + reasoning_content). The ladder's thinking
# requests carry logprobs: true, top_logprobs: 2 (A and B do not -- the
# stock battery is unchanged), so the margin table covers the ladder's
# pairs alone, exactly as the plan's measurement section declares.
#
# The output, one fact per line, grep-able:
#   XP09_REPRO_LEG       the leg's posture and pass directories
#   XP09_REPRO_MATRIX    one line per pass pair: same/differ, the faces named
#   XP09_REPRO_UNIQUE    per face: the distinct-text count over the six
#   XP09_REPRO_SPLIT     per differing pair: lens + the text first-diff offset
#   XP09_REPRO_MARGIN    per differing ladder pair at the split token: both
#                        passes' top-2 (token, logprob), the rank flip, the
#                        top-1 gap, each side's own top-2 gap, near_tie yes/no
#   XP09_REPRO_VERDICT   the pre-declared criteria: the (a)/(b) call over the
#                        measured margins, the (c) call from the match matrix
#   XP09_REPRO_CONTROL   the lane control (m4 all-same) and the face control
#                        (the greedy faces) as measured, never assumed
import glob
import json
import os
import re
import sys
from itertools import combinations

# A unsalted cold; B the stock salt, cold; c/d fresh cold salts; e unsalted
# warm; f the stock salt, warm. The pair names ride this table.
PASSES = [
    ("a", "battery", "unsalted-cold"),
    ("b", "battery_repeat", "stocksalt-cold"),
    ("c", "repro_c", "freshsalt-c-cold"),
    ("d", "repro_d", "freshsalt-d-cold"),
    ("e", "repro_e", "unsalted-warm"),
    ("f", "repro_f", "stocksalt-warm"),
]
THINKING = "prompt03_thinking"


def chat_text(resp):
    m = resp["choices"][0]["message"]
    return (m.get("content") or "") + (m.get("reasoning") or "") + (m.get("reasoning_content") or "")


def read_pass(pdir, stems):
    out = {}
    for stem in stems:
        try:
            with open(f"{pdir}/{stem}_response.json", encoding="utf-8") as fh:
                out[stem] = json.load(fh)
        except (OSError, ValueError):
            out[stem] = None
    return out


def logprob_entries(resp):
    try:
        entries = resp["choices"][0]["logprobs"]["content"]
    except (TypeError, KeyError, IndexError):
        return None
    if not isinstance(entries, list) or not entries:
        return None
    return entries


def top2(entry):
    # vLLM's top_logprobs carries the sampled token among the top-N; the
    # entries are (token, logprob) pairs sorted by logprob, the chosen one
    # named beside them -- the report never assumes the chosen is the top-1
    tops = entry.get("top_logprobs") or []
    pairs = sorted(
        ((t.get("token"), float(t.get("logprob") or 0.0)) for t in tops),
        key=lambda x: -x[1],
    )[:2]
    return pairs


def first_diff(a, b):
    n = min(len(a), len(b))
    for i in range(n):
        if a[i] != b[i]:
            return i
    return n


def main():
    if len(sys.argv) != 3:
        print("XP09_REPRO_ANALYZE: NO-DATA usage: <leg-dir> <lane-label>", file=sys.stderr)
        return 2
    root, lane = sys.argv[1], sys.argv[2]
    postures = [d for d in sorted(os.listdir(root)) if os.path.isdir(f"{root}/{d}/a/battery")]
    if len(postures) != 1:
        print(f"XP09_REPRO_LEG {lane} NO-DATA posture_dirs={len(postures)} root={root}")
        return 2
    posture = postures[0]
    adir = f"{root}/{posture}/a"
    dirs = {}
    for tag, dname, _axis in PASSES:
        if not os.path.isdir(f"{adir}/{dname}"):
            print(f"XP09_REPRO_LEG {lane} NO-DATA missing_pass={tag}:{dname}")
            return 2
        dirs[tag] = f"{adir}/{dname}"
    stems = sorted(
        os.path.basename(p)[: -len("_response.json")]
        for p in glob.glob(f"{dirs['a']}/*_response.json")
    )
    if len(stems) != 17 or not re.search(r"prompt\d\d_", stems[0]):
        print(f"XP09_REPRO_LEG {lane} NO-DATA stems={len(stems)}")
        return 2
    print(f"XP09_REPRO_LEG {lane} posture={posture} stems={len(stems)} "
          + " ".join(f"{t}={d.split('/')[-1]}" for t, d, _ in PASSES))

    passes = {tag: read_pass(dirs[tag], stems) for tag, _d, _axis in PASSES}
    texts = {tag: {s: (chat_text(r) if r else None) for s, r in rows.items()}
             for tag, rows in passes.items()}

    # The 15-pair matrix and the per-face unique counts: the (c) axis.
    differ_pairs = {s: [] for s in stems}
    for (ta, da, _), (tb, db, _) in combinations(PASSES, 2):
        same, differ = 0, []
        for s in stems:
            xa, xb = texts[ta][s], texts[tb][s]
            if xa is None or xb is None:
                differ.append(f"{s}:missing")
            elif xa == xb:
                same += 1
            else:
                differ.append(s)
                differ_pairs[s].append((ta, tb))
        tag = f"{ta}{tb}"
        print(f"XP09_REPRO_MATRIX {lane} pair={tag} same={same}/17"
              + (f" differs={','.join(differ)}" if differ else ""))
    for s in stems:
        vals = [texts[t][s] for t, _, _ in PASSES]
        uniq = len(set(vals))
        lens = ",".join(str(len(v)) if v is not None else "missing" for v in vals)
        print(f"XP09_REPRO_UNIQUE {lane} face={s} unique_texts={uniq} of 6"
              + (f" lens={lens}" if uniq > 1 else ""))
        for (ta, tb) in differ_pairs[s]:
            print(f"XP09_REPRO_SPLIT {lane} pair={ta}{tb} face={s}"
                  + f" lens={len(texts[ta][s])},{len(texts[tb][s])}"
                  + f" first_diff={first_diff(texts[ta][s], texts[tb][s])}")

    # The margin table over the ladder's pairs (the logprob-carrying passes
    # alone -- A and B keep the stock battery's body): at the split token,
    # both sides' top-2, the rank flip, the gaps, the near-tie call
    ladder = [t for t, _, _ in PASSES if t in "cdef"]
    near_ties, wide, no_lp = 0, 0, 0
    for s in stems:
        for ta, tb in combinations(ladder, 2):
            if (ta, tb) not in differ_pairs[s]:
                continue
            ea, eb = logprob_entries(passes[ta][s]), logprob_entries(passes[tb][s])
            if ea is None or eb is None:
                side = "a" if ea is None else "b"
                print(f"XP09_REPRO_MARGIN {lane} pair={ta}{tb} face={s} NO-LOGPROBS side={side}")
                no_lp += 1
                continue
            i = first_diff([e.get("token") or "" for e in ea],
                           [e.get("token") or "" for e in eb])
            # one pass's tokens may end before the strings diverge (a
            # truncated decode): the margin reads the deepest step BOTH
            # sides carry, never past either list's end
            i = min(i, len(ea) - 1, len(eb) - 1)
            xa, xb = top2(ea[i]), top2(eb[i])
            ca, cb = ea[i].get("token"), eb[i].get("token")
            flip = ca != cb and ca in (t for t, _ in xb) and cb in (t for t, _ in xa)
            top1_gap = abs(xa[0][1] - xb[0][1]) if xa and xb else 9.9
            gap_a = xa[0][1] - xa[1][1] if len(xa) == 2 else 9.9
            gap_b = xb[0][1] - xb[1][1] if len(xb) == 2 else 9.9
            near = flip and top1_gap < 0.05 and gap_a < 0.05 and gap_b < 0.05
            near_ties, wide = near_ties + (1 if near else 0), wide + (0 if near else 1)
            print(f"XP09_REPRO_MARGIN {lane} pair={ta}{tb} face={s} split_tok={i}"
                  + f" a_chosen={ca!r} a_top={xa} b_chosen={cb!r} b_top={xb}"
                  + f" rank_flip={int(flip)} top1_gap={top1_gap:.4f}"
                  + f" a_gap={gap_a:.4f} b_gap={gap_b:.4f} near_tie={int(near)}")

    # The verdict, the pre-declared criteria named from the measurements:
    # the measured pairs call their class even when other pairs lack the
    # instrument (named beside them), and only instrument-absent alone
    # defers the call.
    if near_ties and not wide:
        call = "(a) NEAR-TIE CONFIRMED -- every split inside the 0.05 band, the class error can flip it"
    elif near_ties and wide:
        call = f"MIXED -- near_tie pairs={near_ties} wide pairs={wide}, both classes present, name each"
    elif wide:
        call = "(b) WIDE-MARGIN REFUTATION -- a perturbation beyond the class band at every split"
    else:
        call = "NO-SPLIT -- the ladder's passes matched on every face (the banked class did not fire)"
    if no_lp and (near_ties or wide):
        call += f"; logprobs absent on {no_lp} pairs"
    elif no_lp:
        call = f"NO-LOGPROBS pairs={no_lp} -- instrument absent, law 13 before any read"
    print(f"XP09_REPRO_VERDICT {lane} call={call}")

    # The controls: the lane (m4) and the faces, as measured.
    faces_stable = all(len(set(texts[t][s] for t, _, _ in PASSES)) == 1
                       for s in stems if s != THINKING)
    print(f"XP09_REPRO_CONTROL {lane} face_control_thinking_only_diverges="
          f"{int(faces_stable)} lane_label={lane}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
