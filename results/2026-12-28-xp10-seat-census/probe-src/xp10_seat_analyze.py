#!/usr/bin/env python3
# The XP-10 seat-census analyzer (the D-35 plan .scratch/xp09_seat_plan.md;
# pure stdlib, no device, no vllm -- reads the two legs' own response JSONs
# and prints the XP10_SEAT_ report the driver greps into its log). Run
# rig-side over the ladder's legs root:
#
#   xp10_seat_analyze.py <legs-root> <boot1-leg> <boot2-leg>
#
# <boot1-leg> holds the posture's boot a with the five seat arms
# (a1 a2 churn a3 w1); <boot2-leg> the same posture's FRESH boot with
# the a1 arm alone -- the cross-boot cold pair, the verdict axis. The
# probe arms' thinking responses carry the top-2 logprobs (the banked
# margin instrument, the requests' own logprobs:true top_logprobs:2);
# the churn's request carries none -- its bytes are engine state, never
# evidence, recorded as lengths alone; the churn arm runs the battery's
# LAST prompt, never the probe face, so its response file is found by the
# dir's shape (the launch-2 as-run read named the probe face and
# recorded churn_text=missing over a present file -- root-caught
# 2026-12-28). The comparator is the banked
# census's own math (exact float equality over every position's
# top-2 pairs -- bit-identical compute reads equal; a differing value
# with no token divergence is pure continuous perturbation).
#
# The output, one fact per line, grep-able:
#   XP10_SEAT_LEG       the legs, the posture, the arms read, the entry lens
#   XP10_SEAT_PAIR     per probe pair: the compared count, the first
#                       divergent position, the differing-value count, the
#                       token divergences, the same-token top-1 delta
#                       min/max -- the pair's axis named (in-boot
#                       back-to-back / churn-interleaved / cross-boot /
#                       warm)
#   XP10_SEAT_VERDICT   the pre-declared branch table: V1 stale-byte;
#                       V2 run-to-run; V3 salt-reopen; a shape outside
#                       the table names itself, never a forced branch;
#                       INSTRUMENT-FAIL names the instrument, never a
#                       branch (law 13)
#   XP10_SEAT_WARM      the W1-vs-A1 record: informs, never gates
#   XP10_SEAT_CHURN     the churn's own record: lengths alone, and the
#                       churn axis (A2|A3 vs A1|A2 delta scale) as the
#                       stale-byte corroboration the plan declares
import glob
import json
import os
import sys

THINKING = "prompt03_thinking"
ARMS_BOOT1 = ("a1", "a2", "churn", "a3", "w1")
PROBES = ("a1", "a2", "a3", "w1")
# (label, arm-a, arm-b, axis) -- the pairs the plan's comparator names
PAIRS = (
    ("A1A2", "a1", "a2", "inboot-backtoback"),
    ("A1A3", "a1", "a3", "inboot-around-churn"),
    ("A2A3", "a2", "a3", "churn-interleaved"),
    ("A1W1", "a1", "w1", "warm-on-a1-blocks"),
    ("XBOOT", "a1", "a1x", "cross-boot"),
)


def rows_of(path):
    # the banked census's own walk: (chosen, top1 tok, top1 lp, top2 tok,
    # top2 lp) per position; None when the response carries no logprobs
    try:
        with open(path, encoding="utf-8") as fh:
            resp = json.load(fh)
    except (OSError, ValueError):
        return None
    try:
        entries = resp["choices"][0]["logprobs"]["content"]
    except (TypeError, KeyError, IndexError):
        return None
    out = []
    for e in entries:
        tops = sorted(
            ((t.get("token"), float(t.get("logprob") or 0.0))
             for t in (e.get("top_logprobs") or [])),
            key=lambda x: -x[1],
        )[:2]
        if len(tops) < 2:
            return None
        out.append((e.get("token"), tops[0][0], tops[0][1],
                    tops[1][0], tops[1][1]))
    return out


def churn_response(churn_dir):
    # the churn arm runs the BATTERY's last prompt (the runner's own
    # churn line: i=len(BATTERY_PROMPTS)-1), never the probe face -- the
    # churn dir holds that one face's response file (proven on the rig
    # 2026-12-28, launch 2: seat_churn/prompt07_thinking_response.json
    # present while the as-run read named THINKING and recorded
    # churn_text=missing); the glob reads the dir's shape, never a face
    # name carried from memory
    cands = sorted(glob.glob(os.path.join(churn_dir, "*_response.json")))
    return cands[0] if len(cands) == 1 else None


def pair_census(pa, pb):
    # the banked census's own math: exact float equality per position,
    # the first divergent position, the delta profile over the
    # same-token positions -- never retyped from a summary
    n = min(len(pa), len(pb))
    first_tok = -1
    first_val = -1
    val_neq = 0
    tok_neq = 0
    nzd = []
    for i in range(n):
        ra, rb = pa[i], pb[i]
        if ra[0] != rb[0]:
            tok_neq += 1
            if first_tok < 0:
                first_tok = i
        val_eq = (ra[1] == rb[1] and ra[2] == rb[2]
                  and ra[3] == rb[3] and ra[4] == rb[4])
        if not val_eq:
            val_neq += 1
            if first_val < 0:
                first_val = i
        if ra[1] == rb[1] and ra[2] != rb[2]:
            nzd.append(abs(ra[2] - rb[2]))
    return {
        "n": n, "first_tok": first_tok, "first_val": first_val,
        "val_neq": val_neq, "tok_neq": tok_neq, "nzd": nzd,
    }


def main():
    if len(sys.argv) != 4:
        print("XP10_SEAT_ANALYZE: NO-DATA usage: <legs-root> <boot1-leg> <boot2-leg>",
              file=sys.stderr)
        return 2
    root, leg1, leg2 = sys.argv[1], sys.argv[2], sys.argv[3]
    rows = {}
    posture = None
    for leg, arms in ((leg1, ARMS_BOOT1), (leg2, ("a1x",))):
        # a missing leg dir is the driver's own refusal/death class:
        # NO-DATA names it, never a traceback (proven live 2026-12-28,
        # launch 1: FileNotFoundError '/work/seat1' when the boot-2 leg
        # never started -- the analyzer crashed where it owed the census
        # a named record; stdout so the line lands in the report)
        if not os.path.isdir(os.path.join(root, leg)):
            print(f"XP10_SEAT_LEG {leg} NO-DATA leg_dir_missing")
            return 2
        posts = [d for d in sorted(os.listdir(os.path.join(root, leg)))
                 if os.path.isdir(os.path.join(root, leg, d, "a"))]
        if len(posts) != 1:
            print(f"XP10_SEAT_LEG {leg} NO-DATA posture_dirs={len(posts)}")
            return 2
        if posture is None:
            posture = posts[0]
        elif posts[0] != posture:
            print(f"XP10_SEAT_LEG NO-DATA posture_mismatch {posts[0]}!={posture}")
            return 2
        adir = os.path.join(root, leg, posts[0], "a")
        for arm in arms:
            # the boot-2 leg's a1 arm is the cross-boot pair's side: keyed a1x
            src = "a1" if arm == "a1x" else arm
            if arm == "churn":
                # the churn's response: the battery's last face, found by
                # the dir's shape -- never the probe face's name
                path = churn_response(os.path.join(adir, "seat_churn"))
            else:
                path = os.path.join(adir, "seat_" + src,
                                    THINKING + "_response.json")
            r = rows_of(path) if path else None
            if arm == "churn" and r is not None:
                # the churn carries no logprobs by design; its lengths are
                # the record -- a logprob-bearing churn is an instrument
                # defect (the request form drifted)
                print("XP10_SEAT_VERDICT INSTRUMENT-FAIL -- the churn arm's "
                      "response carries logprobs its request never asked for: "
                      "the arm's request form drifted; law 13 before any re-run")
                return 1
            rows[arm] = r
    missing = [a for a in ("a1", "a2", "a3", "w1", "a1x") if rows.get(a) is None]
    if missing:
        print("XP10_SEAT_VERDICT INSTRUMENT-FAIL -- probe arms without a "
              f"readable logprob population: {','.join(missing)}; the requests "
              "carried the instrument, the responses did not answer it; law 13 "
              "before any re-run")
        return 1
    churn_dir = os.path.join(root, leg1, posture, "a", "seat_churn")
    churn_text = None
    try:
        cpath = churn_response(churn_dir)
        if cpath:
            with open(cpath, encoding="utf-8") as fh:
                msg = json.load(fh)["choices"][0]["message"]
                # a thinking model under the length cut writes its whole
                # generation into the reasoning field, content empty
                # (proven on the rig 2026-12-28: content 0 chars,
                # reasoning 1054) -- the record carries both fields
                churn_text = ((msg.get("content") or "")
                              + (msg.get("reasoning") or ""))
    except (OSError, ValueError, TypeError, KeyError, IndexError):
        churn_text = None
    lens = " ".join(f"{a}={len(rows[a])}" for a in ("a1", "a2", "a3", "w1", "a1x"))
    print(f"XP10_SEAT_LEG boot1={leg1} boot2={leg2} posture={posture} "
          f"entries {lens} churn_text={len(churn_text) if churn_text is not None else 'missing'}")

    census = {}
    for label, xa, xb, axis in PAIRS:
        c = pair_census(rows[xa], rows[xb])
        census[label] = c
        nzd = sorted(c["nzd"])
        dmin = min(nzd) if nzd else 0.0
        dmax = max(nzd) if nzd else 0.0
        print(f"XP10_SEAT_PAIR pair={label} axis={axis} n={c['n']} "
              f"first_val_diff={c['first_val']} val_neq={c['val_neq']} "
              f"tok_neq={c['tok_neq']} first_tok_diff={c['first_tok']} "
              f"nz_top1={len(nzd)} dmin={dmin:.6g} dmax={dmax:.6g}")

    # the warm record: informs, never gates
    w = census["A1W1"]
    wnzd = sorted(w["nzd"])
    print(f"XP10_SEAT_WARM w1_vs_a1 val_neq={w['val_neq']} "
          f"dmin={min(wnzd) if wnzd else 0.0:.6g} "
          f"dmax={max(wnzd) if wnzd else 0.0:.6g} "
          "(the warm-vs-cold roundtrip; the plan's own record class)")

    # the churn axis: A2|A3 (churn-interleaved) vs A1|A2 (back-to-back)
    ci, bt = census["A2A3"], census["A1A2"]
    ci_d = max(ci["nzd"]) if ci["nzd"] else 0.0
    bt_d = max(bt["nzd"]) if bt["nzd"] else 0.0
    churn_note = ("larger" if ci_d > bt_d * 1.5 and ci_d > 0 else
                  "equal-class" if ci_d > 0 or bt_d > 0 else "both-identical")
    print(f"XP10_SEAT_CHURN churn_len={len(churn_text) if churn_text is not None else -1} "
          f"interleaved_dmax={ci_d:.6g} backtoback_dmax={bt_d:.6g} "
          f"axis={churn_note} (the stale-byte corroboration class, a record)")

    # the verdict, the plan's pre-declared branch table
    x = census["XBOOT"]
    inboot = [census["A1A2"], census["A1A3"], census["A2A3"]]
    inboot_differ = any(c["val_neq"] > 0 for c in inboot)
    all_identical = (x["val_neq"] == 0
                     and all(c["val_neq"] == 0 for c in inboot)
                     and w["val_neq"] == 0)
    inbt_dmax = max((max(c["nzd"]) if c["nzd"] else 0.0) for c in inboot)
    x_dmax = max(x["nzd"]) if x["nzd"] else 0.0
    if all_identical:
        call = ("V3 SALT-REOPEN -- every pair bit-identical, the banked c/d "
                "spread contradicted: a namespace-coupled path exists; a new "
                "census block opens, no fix (law 13)")
    elif x["val_neq"] == 0 and inboot_differ:
        call = ("V1 STALE-BYTE -- the cross-boot cold pair BIT-IDENTICAL while "
                "the in-boot colds differ: the in-boot accumulated state is "
                f"the carrier (in-boot dmax {inbt_dmax:.4f}); the follow-up is "
                "a host-side hunt of the buffer class, no fix without a "
                "proven single buffer (law 13)")
    elif x["val_neq"] > 0 and inboot_differ:
        call = ("V2 RUN-TO-RUN -- the cross-boot pair differs (dmax "
                f"{x_dmax:.4f}) at the in-boot colds' own class (in-boot dmax "
                f"{inbt_dmax:.4f}): the GEMM stack is not bit-reproducible "
                "run-to-run, the perturbation an irreducible kernel-noise "
                "class the bf16 head cast amplifies at sub-margin seats; the "
                "census closes with the amplifier account complete, no "
                "engine change (law 13)")
    elif x["val_neq"] > 0 and not inboot_differ:
        call = ("NO-TABLE-MATCH -- the cross-boot pair differs (dmax "
                f"{x_dmax:.4f}) while the in-boot colds are bit-identical: a "
                "boot-level carrier the plan's table did not declare; the "
                "measured profile above is the deliverable, a law-13 record, "
                "never a forced branch")
    else:
        call = ("NO-TABLE-MATCH -- a shape the plan's table did not declare "
                f"(cross val_neq={x['val_neq']}, in-boot differ={int(inboot_differ)}); "
                "the measured profile above is the deliverable, a law-13 record")
    print(f"XP10_SEAT_VERDICT call={call}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
