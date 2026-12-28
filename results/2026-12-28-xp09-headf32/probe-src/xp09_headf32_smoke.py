# The smoke for the XP-09 head-f32 analyzer: a synthetic leg over the exact
# response shapes the runner writes (chat, the battery's text filter, the
# ladder's logprobs on the thinking face alone), every branch of the
# pre-declared table asserted: the (A1) class-scale / (A2) wide / (A-MID)
# between-bands reads over a divergence-free matrix, the (B) wide-persistent
# and (C) tight-persistent reads over diverging pairs, the (D) instrument-
# fail gate (a pass still on the 0.125 grid), the NO-MARGINS honest deferral,
# and the NO-DATA refusal over an empty root. Run from the repository root:
#   python .scratch/xp09_headf32_smoke.py
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ANALYZER = os.path.join(HERE, "xp09_headf32_analyze.py")
WORKROOT = os.path.join(HERE, "xp09_headf32_smoke_legs")
POSTURE = "qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32"
PASSES = ["battery", "battery_repeat", "repro_c", "repro_d", "repro_e", "repro_f"]
THINKING = "prompt03_thinking"


def entry(tok, tops):
    return {"token": tok, "logprob": tops[0]["logprob"], "top_logprobs": tops}


def tops2(a, b):
    return [{"token": a[0], "logprob": a[1]}, {"token": b[0], "logprob": b[1]}]


def build_leg(name, think_texts, think_entries):
    # think_texts: {pass: text or None} -- None rides the no-logprobs form;
    # think_entries: {pass: [entry,...]} -- crafted logprobs for that pass
    root = os.path.join(WORKROOT, name)
    shutil.rmtree(root, ignore_errors=True)
    stems = [f"prompt{i:02d}_{face}" for i in range(8) for face in ("greedy", "sampled")]
    stems.append(THINKING)
    stems.sort()
    for p in PASSES:
        d = os.path.join(root, POSTURE, "a", p)
        os.makedirs(d)
        for stem in stems:
            resp = {
                "choices": [{
                    "message": {"content": " 2, 4, 8.", "reasoning": ""},
                    "finish_reason": "length",
                }],
                "usage": {"completion_tokens": 12},
            }
            if stem == THINKING:
                resp["choices"][0]["message"]["reasoning"] = think_texts[p]
                if p in think_entries:
                    resp["choices"][0]["logprobs"] = {"content": think_entries[p]}
            with open(f"{d}/{stem}_response.json", "w", encoding="utf-8", newline="\n") as fh:
                json.dump(resp, fh)
    return root


def run(root, lane):
    proc = subprocess.run([sys.executable, ANALYZER, root, lane],
                          capture_output=True, text=True)
    return proc.returncode, proc.stdout, proc.stderr


def want_line(lines, parts):
    hit = [l for l in lines if all(p in l for p in parts)]
    assert hit, "missing line with " + " & ".join(parts) + "\noutput:\n" + "\n".join(lines)
    return hit[0]


def main():
    shutil.rmtree(WORKROOT, ignore_errors=True)
    stable = {p: "The sequence continues: two, four, eight." for p in PASSES}

    # (A1): no divergence, off-grid gaps, the tok4 continuous margin inside
    # the class band -- the sub-grid noise the bf16 cast had amplified
    gaps_a1 = [0.0873, 0.0311, 0.0629, 0.0552, 0.0417, 0.0964]
    e_a1 = [entry(f"t{i}", tops2((f"t{i}", -0.90 - 0.01 * i),
                                 (f"u{i}", -0.90 - 0.01 * i - gaps_a1[i])))
            for i in range(6)]
    root = build_leg("a1", stable, {p: e_a1 for p in PASSES if p.startswith("repro")})
    rc, out, _ = run(root, "m8hf32")
    assert rc == 0, out
    lines = out.splitlines()
    want_line(lines, ["XP09_HF32_GRID m8hf32 pass=c entries=6 on_grid=0",
                      "exact_ties=0 frac=0.000"])
    want_line(lines, ["XP09_HF32_HEADGAP m8hf32 pass=c", "tok4_gap=0.041",
                      "min_head_gap=0.031"])
    want_line(lines, ["XP09_HF32_VERDICT m8hf32 call=(A1) GRID-AMPLIFIED CLASS-SCALE"])
    want_line(lines, ["XP09_HF32_CONTROL m8hf32 face_control_thinking_only_diverges=1"])

    # (A2): no divergence, off-grid, the tok4 margin wide -- the cast
    # manufactured the near-tie that never existed continuously
    gaps_a2 = [0.0873, 0.0311, 0.0629, 0.0552, 0.6, 0.0964]
    e_a2 = [entry(f"t{i}", tops2((f"t{i}", -0.90 - 0.01 * i),
                                 (f"u{i}", -0.90 - 0.01 * i - gaps_a2[i])))
            for i in range(6)]
    root = build_leg("a2", stable, {p: e_a2 for p in PASSES if p.startswith("repro")})
    rc, out, _ = run(root, "m8hf32")
    assert rc == 0, out
    want_line(out.splitlines(), ["XP09_HF32_VERDICT m8hf32 call=(A2) GRID-AMPLIFIED WIDE"])

    # (A-MID): no divergence, the tok4 margin between the bands -- the
    # honest read, the exact gaps carried beside the call
    gaps_am = [0.0873, 0.0311, 0.0629, 0.0552, 0.1, 0.0964]
    e_am = [entry(f"t{i}", tops2((f"t{i}", -0.90 - 0.01 * i),
                                 (f"u{i}", -0.90 - 0.01 * i - gaps_am[i])))
            for i in range(6)]
    root = build_leg("amid", stable, {p: e_am for p in PASSES if p.startswith("repro")})
    rc, out, _ = run(root, "m8hf32")
    assert rc == 0, out
    want_line(out.splitlines(), ["XP09_HF32_VERDICT m8hf32 call=(A-MID) GRID-AMPLIFIED, BETWEEN BANDS"])

    # (D): the instrument-fail gate -- a ladder pass still on the 0.125
    # grid (the override did not land); the named class, never a branch
    e_d = [entry("t0", tops2(("t0", -0.90), ("u0", -1.025))),
           entry("t1", tops2(("t1", -0.90), ("u1", -0.90))),
           entry("t2", tops2(("t2", -0.80), ("u2", -1.05))),
           entry("t3", tops2(("t3", -0.85), ("u3", -1.10))),
           entry("t4", tops2(("t4", -0.90), ("u4", -1.15))),
           entry("t5", tops2(("t5", -0.95), ("u5", -1.20)))]
    root = build_leg("d", stable, {"repro_c": e_d,
                                  "repro_d": e_d,
                                  "repro_e": e_d,
                                  "repro_f": e_d})
    rc, out, _ = run(root, "m8hf32")
    assert rc == 0, out
    lines = out.splitlines()
    want_line(lines, ["XP09_HF32_GRID m8hf32 pass=c entries=6 on_grid=6 exact_ties=1 frac=1.000"])
    want_line(lines, ["XP09_HF32_VERDICT m8hf32 call=(D) INSTRUMENT-FAIL"])

    # (B): the divergence persists under f32 with wide continuous margins --
    # the real pre-head differences, the (b) substance surviving
    texts_b = dict(stable)
    texts_b["repro_c"] = "The sequence continues: two, then four."
    texts_b["repro_d"] = "The sequence continues: two, later four."
    e_b_c = [entry(f"t{i}", tops2((f"t{i}", -0.90 - 0.01 * i),
                                  (f"u{i}", -0.90 - 0.01 * i - 0.31)))
             for i in range(6)]
    e_b_c[2] = entry("then", tops2(("then", -0.20), ("later", -0.51)))
    e_b_d = [entry(f"t{i}", tops2((f"t{i}", -0.90 - 0.01 * i),
                                  (f"u{i}", -0.90 - 0.01 * i - 0.33)))
             for i in range(6)]
    e_b_d[2] = entry("later", tops2(("later", -0.21), ("then", -0.53)))
    root = build_leg("b", texts_b, {"repro_c": e_b_c, "repro_d": e_b_d,
                                    "repro_e": e_b_c, "repro_f": e_b_d})
    rc, out, _ = run(root, "m8hf32")
    assert rc == 0, out
    lines = out.splitlines()
    want_line(lines, ["XP09_HF32_SPLIT m8hf32 pair=cd face=" + THINKING])
    want_line(lines, ["XP09_HF32_MARGIN m8hf32 pair=cd face=" + THINKING + " split_tok=2",
                      "a_gap=0.3100 b_gap=0.3200"])
    want_line(lines, ["XP09_HF32_VERDICT m8hf32 call=(B) REAL PRE-HEAD"])

    # (C): the divergence persists at a continuous margin tighter than the
    # grid steps -- not the cast, not wide: the cross-pass noise itself
    e_c_c = [entry(f"t{i}", tops2((f"t{i}", -0.90 - 0.01 * i),
                                  (f"u{i}", -0.90 - 0.01 * i - 0.0873)))
             for i in range(6)]
    e_c_c[2] = entry("then", tops2(("then", -0.20), ("later", -0.25)))
    e_c_d = [entry(f"t{i}", tops2((f"t{i}", -0.90 - 0.01 * i),
                                  (f"u{i}", -0.90 - 0.01 * i - 0.0911)))
             for i in range(6)]
    e_c_d[2] = entry("later", tops2(("later", -0.21), ("then", -0.27)))
    root = build_leg("c", texts_b, {"repro_c": e_c_c, "repro_d": e_c_d,
                                    "repro_e": e_c_c, "repro_f": e_c_d})
    rc, out, _ = run(root, "m8hf32")
    assert rc == 0, out
    lines = out.splitlines()
    want_line(lines, ["XP09_HF32_MARGIN m8hf32 pair=cd face=" + THINKING + " split_tok=2",
                      "a_gap=0.0500 b_gap=0.0600"])
    want_line(lines, ["XP09_HF32_VERDICT m8hf32 call=(C) PERSISTENT AT CONTINUOUS MARGINS"])

    # (D) again, the without-gaps arm: a ladder pass whose entries carry no
    # two-top pairs at all -- the instrument is absent, the override is
    # unproven, the named class regardless of the matrix
    e_plain = [entry(f"t{i}", [{"token": f"t{i}", "logprob": -0.1 * i}]) for i in range(6)]
    root = build_leg("dgaps", stable, {"repro_c": e_plain, "repro_d": e_plain,
                                       "repro_e": e_plain, "repro_f": e_plain})
    rc, out, _ = run(root, "m8hf32")
    assert rc == 0, out
    want_line(out.splitlines(), ["XP09_HF32_GRID m8hf32 pass=c entries=0 on_grid=0"])
    want_line(out.splitlines(), ["XP09_HF32_VERDICT m8hf32 call=(D) INSTRUMENT-FAIL"])

    # NO-MARGINS: the mixed case -- the population carries off-grid gaps (the
    # grid gate green, the override proven) but the diverging pair's split
    # entry is topless on both sides -- the honest deferral, law 13
    e_mixed = [entry(f"t{i}", tops2((f"t{i}", -0.90 - 0.01 * i),
                                    (f"u{i}", -0.90 - 0.01 * i - 0.0873)))
               for i in range(5)]
    e_mixed.append(entry("t5", [{"token": "t5", "logprob": -0.5}]))
    root = build_leg("nomargins", texts_b, {"repro_c": e_mixed, "repro_d": e_mixed,
                                            "repro_e": e_mixed, "repro_f": e_mixed})
    rc, out, _ = run(root, "m8hf32")
    assert rc == 0, out
    want_line(out.splitlines(), ["XP09_HF32_GRID m8hf32 pass=c entries=5 on_grid=0"])
    want_line(out.splitlines(), ["XP09_HF32_VERDICT m8hf32 call=NO-MARGINS"])

    # the refusal class over an empty root
    empty = os.path.join(WORKROOT, "empty")
    os.makedirs(empty, exist_ok=True)
    rc, out, _ = run(empty, "m4hf32")
    assert rc == 2 and "NO-DATA" in out, f"empty root rc={rc} out={out}"

    shutil.rmtree(WORKROOT, ignore_errors=True)
    print("SMOKE_OK: grid/headgap/verdict branches A1/A2/A-MID/B/C/D/NO-MARGINS"
          " + control + NO-DATA all asserted")
    return 0


if __name__ == "__main__":
    sys.exit(main())
