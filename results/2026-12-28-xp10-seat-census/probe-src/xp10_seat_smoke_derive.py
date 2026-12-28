# XP-10 seat smoke: the count-asserted derivation from the banked
# head-f32 smoke (results/2026-12-28-xp09-headf32/probe-src/
# xp09_headf32_smoke.py, the frozen bank's own bytes -- never a retype).
# The helpers (entry/tops2/run/want_line), the imports and the __main__
# guard carry over VERBATIM from the banked bytes; the header, the
# constants, the leg builder (the seat arms' own directory shape, two
# boots) and the case body are the seat form, asserting every branch of
# the seat analyzer's pre-declared table: V1/V2/V3, the two
# NO-TABLE-MATCH shapes, the two INSTRUMENT-FAIL classes, the
# churn-missing record, and the four NO-DATA refusals. Run from the
# repository root:
#   python .scratch/xp10_seat_smoke_derive.py
SRC = "results/2026-12-28-xp09-headf32/probe-src/xp09_headf32_smoke.py"
DST = ".scratch/xp10_seat_smoke.py"
src = open(SRC, encoding="utf-8", newline="").read()
assert "xp10" not in src.lower(), "unexpected source"
assert "\r" not in src

i_entry = src.index("def entry(tok, tops):")
i_build = src.index("def build_leg")
i_run = src.index("def run(root, lane):")
i_want = src.index("def want_line")
i_main = src.index("def main():")
i_guard = src.index('if __name__ == "__main__":')

# the banked bytes carry verbatim: the imports, the response-shape
# helpers, the subprocess wrapper (argv re-pointed, count-asserted) and
# the assertion helper
imports = src[src.index("import json"): src.index("HERE = ")]
helpers = src[i_entry:i_build]
runblk = src[i_run:i_want]
wantline = src[i_want:i_main]
guard = src[i_guard:]
assert runblk.count("[sys.executable, ANALYZER, root, lane]") == 1
runblk = runblk.replace("[sys.executable, ANALYZER, root, lane]",
                        "[sys.executable, ANALYZER, WORKROOT, leg1, leg2]")
assert runblk.count("def run(root, lane):") == 1
runblk = runblk.replace("def run(root, lane):", "def run(leg1, leg2):")

H = r'''# The smoke for the XP-10 seat analyzer: synthetic boots over the exact
# response shapes the runner's seat arms write (chat kind, the thinking
# face's top-2 logprobs on the four probe arms alone, the churn's
# no-logprobs form), every branch of the pre-declared table asserted:
# the V1 stale-byte read (the cross-boot pair bit-identical while the
# in-boot colds differ), the V2 run-to-run read (both differ), the V3
# salt-reopen guard (all identical), the two NO-TABLE-MATCH shapes (the
# cross pair differing over bit-identical in-boot colds; the warm arm
# alone perturbed -- informs, never gates), the two INSTRUMENT-FAIL
# classes (a missing probe response; the churn carrying logprobs its
# request never asked for), the churn-missing record (no churn arm: the
# census proceeds on the probes, the record names the absence), and the
# NO-DATA refusals (an empty root, a posture mismatch, a missing boot-2
# leg dir, the short argv). Run from the repository root:
#   python .scratch/xp10_seat_smoke.py'''

C = r'''HERE = os.path.dirname(os.path.abspath(__file__))
ANALYZER = os.path.join(HERE, "xp10_seat_analyze.py")
WORKROOT = os.path.join(HERE, "xp10_seat_smoke_legs")
POSTURE = "qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32"
THINKING = "prompt03_thinking"
# the churn arm runs the battery's LAST prompt (the runner's own churn
# line: i=len(BATTERY_PROMPTS)-1) -- a different face from the probes
CHURN_FACE = "prompt07_thinking"
CHURN_TEXT = "The churn generation ran on: two, four, eight, and further."
GAPS = [0.0873, 0.0311, 0.0629, 0.0552, 0.0417, 0.0964]'''

MID = r'''def probes(shift_at=(), shift=0.0):
    # the banked smoke's own off-grid gap ladder, optionally with a
    # same-token top-1 logprob shift at shift_at -- pure continuous
    # perturbation, the measured class (a differing value with the same
    # top-2 tokens)
    out = []
    for i in range(6):
        lp = -0.90 - 0.01 * i + (shift if i in shift_at else 0.0)
        out.append(entry(f"t{i}", tops2((f"t{i}", lp),
                                        (f"u{i}", -0.90 - 0.01 * i - GAPS[i]))))
    return out


def build_boot(name, arms, posture=POSTURE):
    # arms: {arm: entries or None} -- None rides the churn's no-logprobs
    # form (engine state, never evidence); an absent churn key builds no
    # churn dir (the missing-arm record); the response shape is the
    # runner's own (choices/message/usage, the logprobs on the probes
    # alone); the churn's file rides the battery's LAST face (the
    # runner's own churn line), the probes the thinking face
    root = os.path.join(WORKROOT, name)
    shutil.rmtree(root, ignore_errors=True)
    for arm, entries in arms.items():
        d = os.path.join(root, posture, "a", "seat_" + arm)
        os.makedirs(d)
        resp = {
            "choices": [{
                "message": {
                    # the live churn shape: a thinking model under the
                    # length cut writes its whole generation into the
                    # reasoning field, content empty (proven on the rig
                    # 2026-12-28: content 0 chars, reasoning 1054)
                    "content": "" if entries is None else " 2, 4, 8.",
                    "reasoning": CHURN_TEXT if entries is None else "",
                },
                "finish_reason": "length",
            }],
            "usage": {"completion_tokens": 12},
        }
        if entries is not None:
            resp["choices"][0]["logprobs"] = {"content": entries}
        face = CHURN_FACE if arm == "churn" else THINKING
        with open(f"{d}/{face}_response.json", "w", encoding="utf-8",
                  newline="\n") as fh:
            json.dump(resp, fh)
    return name'''

MAIN = r'''def main():
    shutil.rmtree(WORKROOT, ignore_errors=True)

    # (V1): the cross-boot pair bit-identical while the in-boot colds
    # differ -- the stale-byte carrier class, the host-side hunt's door
    e1 = probes()
    e2 = probes({2, 4}, 0.05)
    build_boot("boot1", {"a1": e1, "a2": e2, "churn": None, "a3": e1, "w1": e1})
    build_boot("boot2", {"a1": e1})
    rc, out, _ = run("boot1", "boot2")
    assert rc == 0, out
    lines = out.splitlines()
    want_line(lines, ["XP10_SEAT_LEG boot1=boot1 boot2=boot2",
                      "entries a1=6 a2=6 a3=6 w1=6 a1x=6 "
                      f"churn_text={len(CHURN_TEXT)}"])
    want_line(lines, ["XP10_SEAT_PAIR pair=A1A2 axis=inboot-backtoback n=6",
                      "first_val_diff=2 val_neq=2 tok_neq=0 first_tok_diff=-1",
                      "nz_top1=2 dmin=0.05 dmax=0.05"])
    want_line(lines, ["XP10_SEAT_PAIR pair=XBOOT axis=cross-boot n=6",
                      "first_val_diff=-1 val_neq=0 tok_neq=0 first_tok_diff=-1",
                      "nz_top1=0 dmin=0 dmax=0"])
    want_line(lines, ["XP10_SEAT_WARM w1_vs_a1 val_neq=0 dmin=0 dmax=0"])
    want_line(lines, ["XP10_SEAT_CHURN",
                      f"churn_len={len(CHURN_TEXT)} interleaved_dmax=0.05",
                      "backtoback_dmax=0.05 axis=equal-class"])
    want_line(lines, ["XP10_SEAT_VERDICT call=V1 STALE-BYTE",
                      "in-boot dmax 0.0500"])

    # (V2): the cross-boot pair differs at the in-boot colds' own class
    # -- the run-to-run kernel-noise class, the census's closing read
    e1 = probes()
    e2 = probes({2, 4}, 0.05)
    ex = probes({1, 3}, -0.03)
    build_boot("boot1", {"a1": e1, "a2": e2, "churn": None,
                         "a3": probes({0}, 0.02), "w1": probes({5}, 0.04)})
    build_boot("boot2", {"a1": ex})
    rc, out, _ = run("boot1", "boot2")
    assert rc == 0, out
    lines = out.splitlines()
    want_line(lines, ["XP10_SEAT_PAIR pair=XBOOT axis=cross-boot n=6",
                      "val_neq=2", "nz_top1=2 dmin=0.03 dmax=0.03"])
    want_line(lines, ["XP10_SEAT_VERDICT call=V2 RUN-TO-RUN",
                      "cross-boot pair differs (dmax 0.0300)",
                      "in-boot dmax 0.0500"])

    # (V3): every pair bit-identical -- the salt-reopen guard
    e1 = probes()
    build_boot("boot1", {"a1": e1, "a2": e1, "churn": None, "a3": e1, "w1": e1})
    build_boot("boot2", {"a1": e1})
    rc, out, _ = run("boot1", "boot2")
    assert rc == 0, out
    want_line(out.splitlines(), ["XP10_SEAT_VERDICT call=V3 SALT-REOPEN",
                                 "every pair bit-identical"])

    # (NO-TABLE-MATCH, the cross arm): the in-boot colds bit-identical
    # while the cross-boot pair differs -- a boot-level carrier the
    # plan's table never declared, named honestly, never forced
    e1 = probes()
    build_boot("boot1", {"a1": e1, "a2": e1, "churn": None, "a3": e1, "w1": e1})
    build_boot("boot2", {"a1": probes({2, 5}, 0.07)})
    rc, out, _ = run("boot1", "boot2")
    assert rc == 0, out
    want_line(out.splitlines(), ["XP10_SEAT_VERDICT call=NO-TABLE-MATCH",
                                 "the cross-boot pair differs (dmax 0.0700)",
                                 "in-boot colds are bit-identical"])

    # (NO-TABLE-MATCH, the undeclared shape): cross bit-identical, the
    # in-boot colds bit-identical, the WARM arm alone perturbed -- the
    # warm record informs, never gates; the table names itself honestly
    e1 = probes()
    build_boot("boot1", {"a1": e1, "a2": e1, "churn": None, "a3": e1,
                          "w1": probes({3}, 0.06)})
    build_boot("boot2", {"a1": e1})
    rc, out, _ = run("boot1", "boot2")
    assert rc == 0, out
    lines = out.splitlines()
    want_line(lines, ["XP10_SEAT_WARM w1_vs_a1 val_neq=1 dmin=0.06 dmax=0.06"])
    want_line(lines, ["XP10_SEAT_VERDICT call=NO-TABLE-MATCH",
                      "(cross val_neq=0, in-boot differ=0)"])

    # (INSTRUMENT-FAIL): boot 2's probe response gone -- the requests
    # carried the instrument, the responses did not answer it; the named
    # class, never a branch (law 13)
    e1 = probes()
    build_boot("boot1", {"a1": e1, "a2": probes({2, 4}, 0.05), "churn": None,
                          "a3": e1, "w1": e1})
    build_boot("boot2", {"a1": e1})
    os.remove(os.path.join(WORKROOT, "boot2", POSTURE, "a", "seat_a1",
                           THINKING + "_response.json"))
    rc, out, _ = run("boot1", "boot2")
    assert rc == 1, out
    want_line(out.splitlines(), ["XP10_SEAT_VERDICT INSTRUMENT-FAIL",
                                 "probe arms without a readable logprob",
                                 "a1x"])

    # (INSTRUMENT-FAIL, the churn class): the churn's response carries
    # logprobs its request never asked for -- the request form drifted
    e1 = probes()
    build_boot("boot1", {"a1": e1, "a2": e1, "churn": probes({1}, 0.02),
                          "a3": e1, "w1": e1})
    build_boot("boot2", {"a1": e1})
    rc, out, _ = run("boot1", "boot2")
    assert rc == 1, out
    want_line(out.splitlines(), ["XP10_SEAT_VERDICT INSTRUMENT-FAIL",
                                 "churn arm's response carries logprobs"])

    # (the churn-missing record): boot 1 with NO churn arm at all -- the
    # census proceeds on the probes alone, the churn record names the
    # absence honestly (the launch-2 as-run shape's neighbor: the churn
    # response present under the battery's last face while the as-run
    # analyzer read the probe face's name and recorded missing)
    e1 = probes()
    build_boot("boot1", {"a1": e1, "a2": e1, "a3": e1, "w1": e1})
    build_boot("boot2", {"a1": e1})
    rc, out, _ = run("boot1", "boot2")
    assert rc == 0, out
    lines = out.splitlines()
    want_line(lines, ["XP10_SEAT_LEG boot1=boot1 boot2=boot2",
                      "churn_text=missing"])
    want_line(lines, ["XP10_SEAT_CHURN churn_len=-1",
                      "axis=both-identical"])
    want_line(lines, ["XP10_SEAT_VERDICT call=V3 SALT-REOPEN",
                      "every pair bit-identical"])

    # (NO-DATA, mismatch): boot 2 under another posture -- the legs are
    # not one leg pair
    e1 = probes()
    build_boot("boot1", {"a1": e1, "a2": e1, "churn": None, "a3": e1, "w1": e1})
    build_boot("boot2", {"a1": e1}, posture=POSTURE + "_other")
    rc, out, _ = run("boot1", "boot2")
    assert rc == 2, out
    want_line(out.splitlines(), ["XP10_SEAT_LEG NO-DATA posture_mismatch"])

    # (NO-DATA, missing leg): the boot-2 leg dir absent -- the driver's
    # own refusal/death class, NO-DATA names it, never a traceback
    # (proven live 2026-12-28, launch 1: FileNotFoundError '/work/seat1')
    e1 = probes()
    build_boot("boot1", {"a1": e1, "a2": e1, "churn": None, "a3": e1, "w1": e1})
    rc, out, _ = run("boot1", "no_such_boot")
    assert rc == 2, out
    want_line(out.splitlines(), ["XP10_SEAT_LEG no_such_boot NO-DATA",
                                 "leg_dir_missing"])

    # (NO-DATA, empty): a legs root with no posture at all
    empty = os.path.join(WORKROOT, "empty")
    os.makedirs(os.path.join(empty, "boot1"), exist_ok=True)
    os.makedirs(os.path.join(empty, "boot2"), exist_ok=True)
    proc = subprocess.run([sys.executable, ANALYZER, empty, "boot1", "boot2"],
                          capture_output=True, text=True)
    assert proc.returncode == 2 and "NO-DATA" in proc.stdout, \
        f"empty root rc={proc.returncode} out={proc.stdout}"

    # (NO-DATA, usage): the analyzer refuses a short argv
    proc = subprocess.run([sys.executable, ANALYZER], capture_output=True, text=True)
    assert proc.returncode == 2 and "NO-DATA usage" in proc.stderr, \
        f"usage rc={proc.returncode} err={proc.stderr}"

    shutil.rmtree(WORKROOT, ignore_errors=True)
    print("SMOKE_OK: pair/warm/churn records (incl. the churn-missing "
          "record) + the verdict branches V1/V2/V3/NO-TABLE-MATCH x2/"
          "INSTRUMENT-FAIL x2/NO-DATA x4 all asserted")
    return 0'''

blocks = [H, imports.rstrip("\n"), C, helpers.rstrip("\n"), MID,
          runblk.rstrip("\n"), wantline.rstrip("\n"), MAIN, guard.rstrip("\n")]
s2 = "\n\n\n".join(b.rstrip("\n") for b in blocks) + "\n"

# -- post-asserts (the measured counts, annotated) --------------------------
assert s2.count("def build_boot") == 1
assert s2.count("build_boot(") == 20  # def + 9 cases x 2 boots + the missing-leg case's boot1 alone
assert s2.count("def probes") == 1
assert s2.count("probes(") == 20  # def + 19 fixture calls (V2's a3 + w1 are two)
assert s2.count("XP10_SEAT_VERDICT") == 8  # V1 V2 V3 NTM NTM miss churn + the churn-missing V3
assert s2.count("XP10_SEAT_PAIR") == 3  # V1's A1A2+XBOOT + V2's XBOOT
assert s2.count("XP10_SEAT_WARM") == 2  # V1 + the undeclared-shape arm
assert s2.count("XP10_SEAT_CHURN") == 2  # V1's churn record + the churn-missing case's len=-1 record
assert s2.count("XP10_SEAT_LEG") == 4  # V1's leg line + the mismatch + the missing-leg + the churn-missing leg lines
assert s2.count("INSTRUMENT-FAIL") == 6  # header + 2 case comments + 2 expects + the print
assert s2.count("NO-DATA") == 11  # header + 4 case comments (missing's prose carries it twice) + mismatch + missing + empty + usage checks + the print
assert s2.count("call=V1 STALE-BYTE") == 1
assert s2.count("call=V2 RUN-TO-RUN") == 1
assert s2.count("call=V3 SALT-REOPEN") == 2  # the V3 case + the churn-missing case's identical-probe shape
assert s2.count("call=NO-TABLE-MATCH") == 2
assert s2.count("CHURN_FACE") == 2  # the constant + build_boot's face pick
assert "PASSES" not in s2 and "m8hf32" not in s2 and "lane" not in s2
assert "repro" not in s2  # no head-f32 pass name leaks
assert "\r" not in s2
open(DST, "w", encoding="utf-8", newline="\n").write(s2)
print("SEAT_SMOKE_DERIVE_OK len %d" % len(s2))
