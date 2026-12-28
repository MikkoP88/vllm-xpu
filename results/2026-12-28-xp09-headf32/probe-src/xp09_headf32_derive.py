# The head-f32 ladder derive (the derivation law: never a retype -- the new
# driver's and analyzer's bytes come from the banked repro ladder's committed
# bytes by count-asserted replaces; the new blocks are authored here and
# anchored on the source's exact bytes). Run from the repository root.
import hashlib
import pathlib

BANK = pathlib.Path("results/2026-12-27-xp09-repro/probe-src")
SRC_DRV = BANK / "xp09_repro_ladder.sh"
SRC_ANA = BANK / "xp09_repro_analyze.py"
DST_DRV = pathlib.Path(".scratch/xp09_headf32_ladder.sh")
DST_ANA = pathlib.Path(".scratch/xp09_headf32_analyze.py")

with open(SRC_DRV, encoding="utf-8", newline="") as fh:
    drv = fh.read()
with open(SRC_ANA, encoding="utf-8", newline="") as fh:
    ana = fh.read()
assert hashlib.md5(drv.encode()).hexdigest() == "8d0505b3d02200508887d67652543af6", "driver bytes drifted"
assert hashlib.md5(ana.encode()).hexdigest() == "06c4503dacd20ef943bbd3802e1a427a", "analyzer bytes drifted"


def rep(text, old, new, n=1):
    assert text.count(old) == n, f"count {text.count(old)} != {n}: {old[:70]!r}"
    return text.replace(old, new)


# ---- the driver ----
drv = rep(drv, """# The XP-09 REPEAT-DIVERGENCE REPRO ladder (the post-attention hunt's
# first question; the launch plan .scratch/xp09_repro_plan.md, D-35
# before any rig time). The D-36 host-side pair analysis proved the m8
# thinking-cell divergence fires in EVERY m8 leg banked (4/4 sampled
# passes pairwise distinct, splits 21/204/384) while m4 is byte-stable
# everywhere and every other face stable on both lanes -- the plan's
# evidence base, banked bytes only. This ladder adds NO engine change
# and NO image layer (the stock image; no hook, no caps -- the pure
# serving faces): the runner's repro face rides boot a behind the
# stock battery, six passes of the 9-face battery in the one boot""",
"""# The XP-09 HEAD-F32 ladder (the seat census's first leg; the launch
# plan .scratch/xp09_headf32_plan.md, D-35 before any rig time). The
# D-36 host-side census proved the banked margin instrument read
# POST-CAST margins: every top-2 gap an exact multiple of 0.125, the
# bf16 step at logit magnitude [16,32) -- the grid enters at the
# lm_head GEMM's bf16 output alone (the head is unquantized, head_dtype
# defaults to the model dtype, model.py:2845), and upstream ships the
# redress as a pure config knob (PR 107a03ba63,
# --hf-overrides '{"head_dtype": "float32"}', XPU in the f32 path's own
# condition). This ladder re-runs the six-pass repro form on the two
# headf32 posture rows -- the ONLY change is the serve args; no image
# layer, no hook, no caps: the runner's repro face rides boot a behind
# the stock battery, six passes of the 9-face battery in the one boot""", 1)

drv = rep(drv, """# with the thinking face's ladder requests carrying logprobs: true,
# top_logprobs: 2 (the margin instrument -- a read-out; the stock
# battery's requests unchanged). The post-leg analyzer (pure stdlib,
# in-image python, no device) prints the 15-pair matrix, the unique
# counts, the split offsets, the top-2 margins at every split, the
# pre-declared (a)/(b)/(c) call, and the m4 control. No fix ships in
# this ladder regardless of outcome (law 13: the leg measures).""",
"""# with the thinking face's ladder requests carrying logprobs: true,
# top_logprobs: 2 (the margin instrument, unchanged; the stock
# battery's requests unchanged). The post-leg analyzer (pure stdlib,
# in-image python, no device) prints the 15-pair matrix, the unique
# counts, the split offsets, the top-2 margins at every split, the
# GRID census (the override-proved gate: the f32 arms' gaps must sit
# OFF the 0.125 grid or the leg names the (D) instrument-fail class),
# the head-region continuous margins, the pre-declared (A1/A2/B/C/D)
# call, and the m4 control. No fix ships in this ladder regardless of
# outcome (law 13: the leg measures; the f32 head is a measurement
# arm, never an adopted posture).""", 1)

drv = rep(drv, "DRIVERLOG=$LEGS/xp09repro-ladder.driver.log",
          "DRIVERLOG=$LEGS/xp09headf32-ladder.driver.log", 1)
drv = rep(drv, """echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG (the stock image, no layer, no hook)" >>"$DRIVERLOG\"""",
          """echo "LADDER start $(date -u +%Y-%m-%dT%H:%M:%SZ) image=$IMG (the stock image, no layer, no hook; the f32 head rides the posture args)" >>"$DRIVERLOG\"""", 1)
drv = rep(drv, """# No image layer: the stock image serves the leg as it serves every
# certified lane (the plan's own point -- the hook's absence removes
# one variable the probe/flash legs carried), and the analyzer rides
# the leg's own responses, mounted read-only beside the driver.""",
          """# No image layer: the stock image serves the leg (the knob is a
# stock CLI flag the posture row carries; the hook's absence removes
# one variable the probe/flash legs carried), and the analyzer rides
# the leg's own responses, mounted read-only beside the driver.""", 1)
drv = rep(drv, "xp09_repro_analyze.py:/opt/xp09_repro_analyze.py:ro",
          "xp09_headf32_analyze.py:/opt/xp09_headf32_analyze.py:ro", 1)
drv = rep(drv, "    /opt/xp09_repro_analyze.py /work \"$name\" \\",
          "    /opt/xp09_headf32_analyze.py /work \"$name\" \\", 1)
drv = rep(drv, """  if [ -s "$LEGS/$name/repro_report.md" ] \\
     && ! grep -q 'NO-DATA' "$LEGS/$name/repro_report.md"; then
    return 0
  fi
  return 1
}""",
          """  if [ -s "$LEGS/$name/repro_report.md" ] \\
     && ! grep -q 'NO-DATA' "$LEGS/$name/repro_report.md"; then
    # The (D) class is a NAMED failure, never a green leg: the grid
    # census found the f32 arm still on the 0.125 grid (the override did
    # not land) -- law 13 before any re-run.
    if grep -q 'INSTRUMENT-FAIL' "$LEGS/$name/repro_report.md"; then
      echo "REPRO $name INSTRUMENT_FAIL (the named (D) class; law 13 before any re-run)" >>"$DRIVERLOG"
      return 1
    fi
    return 0
  fi
  return 1
}""", 1)
drv = rep(drv, "leg m8repro qwen3.8-27b-fp8_tp2_target_mxfp8kv || fails=$((fails + 1))",
          "leg m8hf32 qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32 || fails=$((fails + 1))", 1)
drv = rep(drv, "leg m4repro qwen3.8-27b-fp8_tp2_target_mxfp4kv || fails=$((fails + 1))",
          "leg m4hf32 qwen3.8-27b-fp8_tp2_target_mxfp4kv_headf32 || fails=$((fails + 1))", 1)
drv = rep(drv, 'echo "REPRO $name XP09_REPRO_VERDICT: NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"',
          'echo "REPRO $name XP09_HF32_VERDICT: NO-REPORT (analyze rc=$crc)" >>"$DRIVERLOG"', 1)
drv = rep(drv, "grep -E '^XP09_REPRO_' \"$LEGS/$name/repro_report.md\" \\",
          "grep -E '^XP09_HF32_' \"$LEGS/$name/repro_report.md\" \\", 1)
assert "XP09_REPRO_" not in drv and "m8repro" not in drv and "m4repro" not in drv, "old tags remain"

# ---- the analyzer ----
ana = rep(ana, """# The XP-09 repeat-divergence repro analyzer (the D-35 plan
# .scratch/xp09_repro_plan.md; pure stdlib, no device, no vllm -- reads the
# leg's own response JSONs and prints the XP09_REPRO_ report the driver
# greps into its log). Run rig-side over one leg's output root:""",
"""# The XP-09 head-f32 ladder analyzer (the D-35 plan
# .scratch/xp09_headf32_plan.md; pure stdlib, no device, no vllm -- reads
# the leg's own response JSONs and prints the XP09_HF32_ report the
# driver greps into its log). Run rig-side over one leg's output root:""", 1)
ana = rep(ana, """# The output, one fact per line, grep-able:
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
#                        (the greedy faces) as measured, never assumed""",
"""# The output, one fact per line, grep-able:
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
#                        (the greedy faces) as measured, never assumed""", 1)

n_tags = ana.count("XP09_REPRO_")
assert n_tags == 12, f"tag sites {n_tags} != 12"
ana = ana.replace("XP09_REPRO_", "XP09_HF32_")

# the min split-gap collection rides the margin loop: record the tightest
# continuous margin any differing pair showed, for the (B)/(C) split
ana = rep(ana, """    ladder = [t for t, _, _ in PASSES if t in "cdef"]
    near_ties, wide, no_lp = 0, 0, 0""",
          """    ladder = [t for t, _, _ in PASSES if t in "cdef"]
    near_ties, wide, no_lp = 0, 0, 0
    min_split = None""", 1)
ana = rep(ana, """            near = flip and top1_gap < 0.05 and gap_a < 0.05 and gap_b < 0.05
            near_ties, wide = near_ties + (1 if near else 0), wide + (0 if near else 1)""",
          """            near = flip and top1_gap < 0.05 and gap_a < 0.05 and gap_b < 0.05
            near_ties, wide = near_ties + (1 if near else 0), wide + (0 if near else 1)
            for g in (gap_a, gap_b):
                if g < 9.9 and (min_split is None or g < min_split):
                    min_split = g""", 1)

# the GRID + HEADGAP blocks, inserted between the margin table and the
# verdict (anchored on the margin block's last line)
ana = rep(ana, """                  + f" a_gap={gap_a:.4f} b_gap={gap_b:.4f} near_tie={int(near)}")

    # The verdict, the pre-declared criteria named from the measurements:""",
          """                  + f" a_gap={gap_a:.4f} b_gap={gap_b:.4f} near_tie={int(near)}")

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

    # The verdict, the pre-declared criteria named from the measurements:""", 1)

# the verdict block: the (A1/A2/B/C/D) branch table replaces the (a)/(b)
# call (the banked call's criteria read post-grid gaps; this leg's read
# is continuous -- the refinement rides THIS rung's bank)
ana = rep(ana, """    # The verdict, the pre-declared criteria named from the measurements:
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
    print(f"XP09_HF32_VERDICT {lane} call={call}")""",
          """    # The verdict, the plan's pre-declared branch table. The (D) gate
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
    print(f"XP09_HF32_VERDICT {lane} call={call}")""", 1)

DST_DRV.write_text(drv, encoding="utf-8", newline="")
DST_ANA.write_text(ana, encoding="utf-8", newline="")
print("DERIVED", DST_DRV, len(drv))
print("DERIVED", DST_ANA, len(ana))
