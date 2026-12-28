#!/usr/bin/env python3
# The XP-09 head-f32 ladder analyzer (the D-35 plan
# .scratch/xp09_headf32_plan.md; pure stdlib, no device, no vllm -- reads
# the leg's own response JSONs and prints the XP09_HF32_ report the
# driver greps into its log). Run rig-side over one leg's output root:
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
#   XP09_HF32_LEG       the leg's posture and pass directories
#   XP09_HF32_MATRIX    one line per pass pair: same/differ, the faces named
#   XP09_HF32_UNIQUE    per face: the distinct-text count over the six
#   XP09_HF32_SPLIT     per differing pair: lens + the text first-diff offset
#   XP09_HF32_MARGIN    per differing ladder pair at the split token: both
#                        passes' top-2 (token, logprob), the rank flip, the
#                        top-1 gap, each side's own top-2 gap, near_tie yes/no
#   XP09_HF32_GRID      per ladder pass: the top-2 gap population's alignment
#                        to the 0.125 grid (the override-proved gate -- the
#                        stock bf16 head pins every gap to it, m4's exact
#                        ties included; a pass still on-grid or carrying no
#                        gaps names the (D) instrument-fail class)
#   XP09_HF32_HEADGAP   per ladder pass: the head region's continuous top-2
#                        gaps (tok[4] and the first-8 minimum) -- the true
#                        size bound the banked instrument could not see
#   XP09_HF32_VERDICT   the pre-declared branch table: (D) instrument-fail;
#                        (A1) grid-amplified class-scale / (A2) grid-amplified
#                        wide / (A-MID) the honest between-band read, over a
#                        divergence-free matrix; (B) real pre-head at margins
#                        >= 0.25; (C) divergence persisting at continuous
#                        margins < 0.25 -- not the cast, not wide
#   XP09_HF32_CONTROL   the lane control (m4 all-same) and the face control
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
        print("XP09_HF32_ANALYZE: NO-DATA usage: <leg-dir> <lane-label>", file=sys.stderr)
        return 2
    root, lane = sys.argv[1], sys.argv[2]
    postures = [d for d in sorted(os.listdir(root)) if os.path.isdir(f"{root}/{d}/a/battery")]
    if len(postures) != 1:
        print(f"XP09_HF32_LEG {lane} NO-DATA posture_dirs={len(postures)} root={root}")
        return 2
    posture = postures[0]
    adir = f"{root}/{posture}/a"
    dirs = {}
    for tag, dname, _axis in PASSES:
        if not os.path.isdir(f"{adir}/{dname}"):
            print(f"XP09_HF32_LEG {lane} NO-DATA missing_pass={tag}:{dname}")
            return 2
        dirs[tag] = f"{adir}/{dname}"
    stems = sorted(
        os.path.basename(p)[: -len("_response.json")]
        for p in glob.glob(f"{dirs['a']}/*_response.json")
    )
    if len(stems) != 17 or not re.search(r"prompt\d\d_", stems[0]):
        print(f"XP09_HF32_LEG {lane} NO-DATA stems={len(stems)}")
        return 2
    print(f"XP09_HF32_LEG {lane} posture={posture} stems={len(stems)} "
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
        print(f"XP09_HF32_MATRIX {lane} pair={tag} same={same}/17"
              + (f" differs={','.join(differ)}" if differ else ""))
    for s in stems:
        vals = [texts[t][s] for t, _, _ in PASSES]
        uniq = len(set(vals))
        lens = ",".join(str(len(v)) if v is not None else "missing" for v in vals)
        print(f"XP09_HF32_UNIQUE {lane} face={s} unique_texts={uniq} of 6"
              + (f" lens={lens}" if uniq > 1 else ""))
        for (ta, tb) in differ_pairs[s]:
            print(f"XP09_HF32_SPLIT {lane} pair={ta}{tb} face={s}"
                  + f" lens={len(texts[ta][s])},{len(texts[tb][s])}"
                  + f" first_diff={first_diff(texts[ta][s], texts[tb][s])}")

    # The margin table over the ladder's pairs (the logprob-carrying passes
    # alone -- A and B keep the stock battery's body): at the split token,
    # both sides' top-2, the rank flip, the gaps, the near-tie call
    ladder = [t for t, _, _ in PASSES if t in "cdef"]
    near_ties, wide, no_lp = 0, 0, 0
    min_split = None
    for s in stems:
        for ta, tb in combinations(ladder, 2):
            if (ta, tb) not in differ_pairs[s]:
                continue
            ea, eb = logprob_entries(passes[ta][s]), logprob_entries(passes[tb][s])
            if ea is None or eb is None:
                side = "a" if ea is None else "b"
                print(f"XP09_HF32_MARGIN {lane} pair={ta}{tb} face={s} NO-LOGPROBS side={side}")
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
            for g in (gap_a, gap_b):
                if g < 9.9 and (min_split is None or g < min_split):
                    min_split = g
            print(f"XP09_HF32_MARGIN {lane} pair={ta}{tb} face={s} split_tok={i}"
                  + f" a_chosen={ca!r} a_top={xa} b_chosen={cb!r} b_top={xb}"
                  + f" rank_flip={int(flip)} top1_gap={top1_gap:.4f}"
                  + f" a_gap={gap_a:.4f} b_gap={gap_b:.4f} near_tie={int(near)}")

    # The grid census, the override-proved gate (the plan's measurement
    # section): the stock bf16 head pins every top-2 gap to the 0.125 grid
    # -- the banked signature, m4's exact ties included -- and the f32
    # head frees them. A pass still on-grid (or carrying no readable
    # gaps at all) names the (D) class: the override did not land, and
    # the leg's bytes name the failure, never a branch call.
    GRID_STEP = 0.125
    grid_ok = True
    head_gaps = {}
    for tag in ladder:
        resp = passes[tag].get(THINKING)
        entries = logprob_entries(resp) if resp else None
        gaps = []
        if entries:
            for e in entries:
                x = top2(e)
                if len(x) == 2:
                    gaps.append(x[0][1] - x[1][1])
        on = sum(1 for g in gaps if abs(g - round(g / GRID_STEP) * GRID_STEP) < 1e-6)
        ties = sum(1 for g in gaps if g == 0.0)
        frac = on / len(gaps) if gaps else 0.0
        print(f"XP09_HF32_GRID {lane} pass={tag} entries={len(gaps)}"
              + f" on_grid={on} exact_ties={ties} frac={frac:.3f}")
        if not gaps or frac >= 0.99:
            grid_ok = False
        if gaps:
            head_gaps[tag] = gaps

    # The head region's continuous margins, the (A1)/(A2) discriminator:
    # the stock flip sat at tok[4]; the f32 arms' own head gaps give the
    # true continuous bound the banked instrument could not see (the
    # grid had quantized it away).
    for tag, gaps in head_gaps.items():
        g4 = gaps[4] if len(gaps) > 4 else None
        print(f"XP09_HF32_HEADGAP {lane} pass={tag} tok4_gap={g4!r}"
              + f" min_head_gap={min(gaps[:8])!r}")

    # The verdict, the plan's pre-declared branch table. The (D) gate
    # first -- a grid census that failed names the instrument, never a
    # branch; then the matrix (a divergence-free ladder is the (A)
    # family, the grid did not fire under f32), else the (B)/(C) split
    # on the tightest continuous margin any differing pair showed.
    if not grid_ok:
        call = ("(D) INSTRUMENT-FAIL -- a ladder pass on the 0.125 grid or "
                "without gaps: the f32 override did not land; law 13 before any read")
    else:
        thinking_div = len(set(texts[t][THINKING] for t, _, _ in PASSES)) > 1
        if not thinking_div:
            g4s = [g[4] for g in head_gaps.values() if len(g) > 4]
            if g4s and min(g4s) < 0.06:
                call = ("(A1) GRID-AMPLIFIED CLASS-SCALE -- no divergence under f32, the "
                        f"tok4 continuous margin {min(g4s):.4f} inside the class band: the "
                        "bf16 cast amplified sub-grid noise across a rounding boundary")
            elif g4s and min(g4s) >= 0.25:
                call = ("(A2) GRID-AMPLIFIED WIDE -- no divergence under f32, the tok4 "
                        f"continuous margin {min(g4s):.4f}: the cast manufactured the near-tie")
            elif g4s:
                call = ("(A-MID) GRID-AMPLIFIED, BETWEEN BANDS -- no divergence under "
                        f"f32, the tok4 continuous margin {min(g4s):.4f} (0.06-0.25): the "
                        "bank reads the exact head gaps beside this call")
            else:
                call = ("(A) GRID-AMPLIFIED -- no divergence under f32; the head gaps "
                        "unreadable (no two-top entries at tok4), the GRID rows carry the "
                        "population")
        elif min_split is not None and min_split < 0.25:
            call = (f"(C) PERSISTENT AT CONTINUOUS MARGINS -- divergence under f32 with "
                    f"the tightest split margin {min_split:.4f} < 0.25: not the cast, not "
                    "wide -- the cross-pass noise itself, margin-relevant")
        elif min_split is not None:
            call = (f"(B) REAL PRE-HEAD -- divergence under f32 with continuous margins "
                    f">= 0.25 (tightest {min_split:.4f}): the (b) substance survives the "
                    "grid refinement; the census walks the pre-head population")
        else:
            call = ("NO-MARGINS -- divergence under f32 but no two-top split margin "
                    "readable; law 13 before any read")
    if no_lp:
        call += f"; logprobs absent on {no_lp} pairs"
    print(f"XP09_HF32_VERDICT {lane} call={call}")

    # The controls: the lane (m4) and the faces, as measured.
    faces_stable = all(len(set(texts[t][s] for t, _, _ in PASSES)) == 1
                       for s in stems if s != THINKING)
    print(f"XP09_HF32_CONTROL {lane} face_control_thinking_only_diverges="
          f"{int(faces_stable)} lane_label={lane}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
