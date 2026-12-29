# The XP-18 analyzer smoke (2026-12-29): every verdict path over crafted
# fixtures, the boundary cases included (the +/-1% and +/-5% edges),
# before any rig contact. The analyzer runs as a real subprocess
# ([sys.executable], never a PATH python) over the same fixture shapes
# the runner's battery+bench faces write: means.txt's RATE lines,
# SHA256CONTENT's answer-content hashes (the runner's own two-space ./
# form), the bench boot's b/serve.log (the runner's close capture
# under the bench face: the census line and the RustFrontend
# SpecDecoding family, both the banked GA-log forms), and
# the leg's own runner log for the refusal arm (the knob's two guard
# forms, upstream's own ValueError texts).
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ANALYZER = os.path.join(HERE, "xp18_dhq_analyze.py")
BARPOST = "fxbarpost"
DHQPOST = "fxdhqpost"
BARS = {"solo": 138.723, "agg": 327.188,
        "prefill8k": 4905.760, "prefill32k": 5323.560}
CENSUS = ("INFO 12-29 03:07:09 [lm_head.py:336] Quantized a fp8 copy "
          "of the lm_head (124160 x 2048 per rank).")
SPECDEC = ("SpecDecoding metrics: Mean acceptance length: 3.41, Accepted "
           "throughput: 42.20 tokens/s, Drafted throughput: 52.50 "
           "tokens/s, Accepted: 422 tokens, Drafted: 525 tokens, "
           "Verified: 525 tokens, Per-position acceptance rate: 0.880, "
           "0.794, 0.737, Avg Draft acceptance rate: 80.4%")
SPECDEC_IDLE = ("SpecDecoding metrics: Mean acceptance length: 1.00, "
                "Accepted throughput: 0.00 tokens/s, Drafted throughput: "
                "0.90 tokens/s, Accepted: 0 tokens, Drafted: 9 tokens, "
                "Verified: 9 tokens, Per-position acceptance rate: "
                "0.000, 0.000, 0.000, Avg Draft acceptance rate: 0.0%")
GUARD_DTYPE = ("(EngineCore pid=620) ValueError: "
               "draft_lm_head_quantization needs the lm_head to run in "
               "the model dtype, got head_dtype=torch.bfloat16.")
GUARD_SHARE = ("(Worker_TP0 pid=890) ValueError: "
               "draft_lm_head_quantization needs a drafter that shares "
               "the target lm_head.")
GREEDY_STEMS = ("prompt00_greedy_response.json",
                "prompt01_greedy_response.json",
                "prompt02_greedy_response.json")
SAMPLED_STEMS = ("prompt00_sampled_response.json",
                  "prompt01_sampled_response.json")


def write_content(dirpath, greedy_hash, sampled_hash, stem_flip=None):
    """A SHA256CONTENT fixture, the runner's own form."""
    os.makedirs(dirpath, exist_ok=True)
    with open(os.path.join(dirpath, "SHA256CONTENT"), "w",
              encoding="utf-8", newline="\n") as fh:
        for stem in GREEDY_STEMS:
            h = greedy_hash
            if stem_flip is not None and stem == stem_flip:
                h = "ff" * 32
            fh.write("%s  ./%s\n" % (h, stem))
        for stem in SAMPLED_STEMS:
            fh.write("%s  ./%s\n" % (sampled_hash, stem))


def fixture(means=None, boot="402", with_means=True, with_dhq=True,
            greedy_diverged=False, mechanism=True, specdec=True,
            refused_guard=None, with_bar_content=True):
    """Both legs' fixture trees under one temp root: leg A at <root>/bar,
    leg B at <root>/dhq (the argv roots), their logs at <root>/bar.log
    and <root>/dhq.log."""
    root = tempfile.mkdtemp(prefix="xp18smoke_")
    for leg, post in (("bar", BARPOST), ("dhq", DHQPOST)):
        if leg == "bar" and not with_bar_content:
            continue
        if leg == "dhq" and not with_dhq:
            continue
        adir = os.path.join(root, leg, post, "a")
        flip = GREEDY_STEMS[1] if (greedy_diverged and leg == "dhq") else None
        write_content(os.path.join(adir, "battery"), "aa" * 32, "cc" * 32,
                      stem_flip=flip)
    # the serve log: the runner banks b/serve.log only under the bench
    # face (its own close capture, run_battery.sh's bench block) -- the
    # battery-only bar leg banks none, and the honest analyzer prints
    # the absent form for it
    if with_dhq and (mechanism or specdec):
        sdir = os.path.join(root, "dhq", DHQPOST, "b")
        os.makedirs(sdir, exist_ok=True)
        with open(os.path.join(sdir, "serve.log"), "w",
                  encoding="utf-8", newline="\n") as fh:
            if mechanism:
                fh.write(CENSUS + "\n")
            if specdec:
                fh.write(SPECDEC + "\n")
                fh.write(SPECDEC.replace("3.41", "2.88") + "\n")
                fh.write(SPECDEC_IDLE + "\n")
    if with_dhq and with_means:
        bdir = os.path.join(root, "dhq", DHQPOST, "b", "bench")
        os.makedirs(bdir)
        with open(os.path.join(bdir, "means.txt"), "w",
                  encoding="utf-8", newline="\n") as fh:
            for cell, (mean, runs) in means.items():
                fh.write("RATE_%s_%s mean_tok_s=%s runs=%d\n"
                         % (DHQPOST, cell, mean, runs))
        if boot is not None:
            with open(os.path.join(root, "dhq", DHQPOST, "b",
                                   "boot_seconds.txt"), "w",
                      encoding="utf-8", newline="\n") as fh:
                fh.write(boot + "\n")
    if refused_guard is not None:
        with open(os.path.join(root, "dhq.log"), "w",
                  encoding="utf-8", newline="\n") as fh:
            fh.write(refused_guard + "\n")
    return root


def run(root):
    argv = [sys.executable, ANALYZER,
            os.path.join(root, "bar"), BARPOST,
            os.path.join(root, "dhq"), DHQPOST]
    p = subprocess.run(argv, capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


def cells_at(**over):
    means = {c: (BARS[c], 2) for c in BARS}
    for k, v in over.items():
        means[k] = (v, 2)
    return means


checks = 0


def expect(tag, rc_out, want_rc, want_line, want_cells=None,
           want_extra=()):
    global checks
    rc, out, err = rc_out
    lines = out.splitlines()
    ok = rc == want_rc and any(ln.startswith(want_line) for ln in lines)
    if want_cells is not None:
        cell_lines = [ln for ln in lines if ln.startswith("XP18_CELL")]
        ok = ok and len(cell_lines) == want_cells
    for needle in want_extra:
        ok = ok and any(needle in ln for ln in lines)
    if not ok:
        print("SMOKE FAIL %s rc=%d want=%d out=%r err=%r"
              % (tag, rc, want_rc, out, err))
        sys.exit(1)
    checks += 1


# 1. AT_PAR: every cell at its bar, the greedy content identical, the
#    census line present.
r = fixture(means=cells_at())
expect("at_par", run(r), 0, "XP18_GREEN_AT_PAR", 4,
       ("XP18_GREEDY stems=3 same=3 diverged=0",
        "XP18_MECHANISM quantized_head_census=1 lines=1 path=serve.log",
        "XP18_SPECDEC bar serve_log_absent data_never_gate",
        "XP18_SPECDEC dhq lines=3 mean_acc=2.88 avg_acc=80.4%",
        "greedy_same=3 mechanism=1"))
shutil.rmtree(r)

# 2. DRIFT: agg at -2%.
r = fixture(means=cells_at(agg=327.188 * 0.98))
expect("drift", run(r), 0, "XP18_GREEN_DRIFT", 4)
_, out, _ = run(r)
assert "agg:-2.000%" in out, out
shutil.rmtree(r)
checks += 1

# 3. GAP: prefill8k at -12%.
r = fixture(means=cells_at(prefill8k=4905.760 * 0.88))
expect("gap", run(r), 0, "XP18_GREEN_GAP", 4)
_, out, _ = run(r)
assert "prefill8k:-12.000%" in out, out
shutil.rmtree(r)
checks += 1

# 4. The +DRIFT direction too: solo at +2%.
r = fixture(means=cells_at(solo=138.723 * 1.02))
expect("drift-pos", run(r), 0, "XP18_GREEN_DRIFT", 4)
shutil.rmtree(r)

# 5. Boundary: exactly -1% is AT_PAR.
r = fixture(means=cells_at(solo=138.723 * 0.99))
expect("b1-parity", run(r), 0, "XP18_GREEN_AT_PAR", 4)
shutil.rmtree(r)

# 6. Boundary: -1.1% is DRIFT.
r = fixture(means=cells_at(solo=138.723 * 0.989))
expect("b1-drift", run(r), 0, "XP18_GREEN_DRIFT", 4)
shutil.rmtree(r)

# 7. Boundary: exactly -5% is DRIFT.
r = fixture(means=cells_at(agg=327.188 * 0.95))
expect("b5-drift", run(r), 0, "XP18_GREEN_DRIFT", 4)
shutil.rmtree(r)

# 8. Boundary: -5.1% is GAP.
r = fixture(means=cells_at(agg=327.188 * 0.949))
expect("b5-gap", run(r), 0, "XP18_GREEN_GAP", 4)
shutil.rmtree(r)

# 8a. The positive GAP boundary: +5.1% is DRIFT, never GAP (the
#     plan's sign law -- faster is a finding too; the arm class whose
#     absence let the retained abs() envelope hide).
r = fixture(means=cells_at(solo=138.723 * 1.051))
expect("b5-pos-drift", run(r), 0, "XP18_GREEN_DRIFT", 4)
shutil.rmtree(r)

# 9. GREEDY-DIVERGED with the mechanism present: one greedy stem's
#    content hash differs -- the knob's own output change branch.
r = fixture(means=cells_at(), greedy_diverged=True)
expect("diverged-mech", run(r), 0, "XP18_GREEDY-DIVERGED", 4,
       ("XP18_GREEDY stems=3 same=2 diverged=1",
        "XP18_MECHANISM quantized_head_census=1",
        "prompt01_greedy_response.json"))
shutil.rmtree(r)

# 10. GREEDY-DIVERGED with the mechanism absent: the cross-boot
#     stability branch -- the same verdict either way.
r = fixture(means=cells_at(), greedy_diverged=True, mechanism=False)
expect("diverged-noop", run(r), 0, "XP18_GREEDY-DIVERGED", 4,
       ("XP18_MECHANISM quantized_head_census=0",))
shutil.rmtree(r)

# 11. NO-OP: the mechanism census absent while the cells hold and the
#     greedy content identical -- the knob never took effect.
r = fixture(means=cells_at(), mechanism=False)
expect("noop", run(r), 0, "XP18_NO-OP", 4,
       ("XP18_MECHANISM quantized_head_census=0 lines=0",))
shutil.rmtree(r)

# 12. REFUSED, the head_dtype guard form: the dhq means absent and the
#     guard line in the leg's own runner log.
r = fixture(with_means=False, refused_guard=GUARD_DTYPE)
expect("refused-dtype", run(r), 0, "XP18_REFUSED", 0,
       ("draft_lm_head_quantization needs the lm_head to run in the "
        "model dtype, got head_dtype=torch.bfloat16",))
shutil.rmtree(r)

# 13. REFUSED, the share guard form.
r = fixture(with_means=False, refused_guard=GUARD_SHARE)
expect("refused-share", run(r), 0, "XP18_REFUSED", 0,
       ("draft_lm_head_quantization needs a drafter that shares the "
        "target lm_head",))
shutil.rmtree(r)

# 14. NO-DATA: the dhq means absent with no guard line.
r = fixture(with_means=False)
expect("means-absent", run(r), 1, "XP18_NO-DATA", 0)
shutil.rmtree(r)

# 15. NO-DATA: leg A's content bar absent (the bar leg is the
#     instrument's own bar).
r = fixture(means=cells_at(), with_bar_content=False)
expect("bar-absent", run(r), 1, "XP18_NO-DATA", 0,
       ("bar_content_absent",))
shutil.rmtree(r)

# 16. NO-DATA: the dhq leg's battery content absent while its means
#     hold (the means read passes, the compare cannot).
r = fixture(means=cells_at())
os.remove(os.path.join(r, "dhq", DHQPOST, "a", "battery", "SHA256CONTENT"))
expect("dhq-content-absent", run(r), 1, "XP18_NO-DATA", 0,
       ("dhq_content_absent",))
shutil.rmtree(r)

# 17. NO-DATA: one cell runs=0 (the mean present, no green runs).
r = fixture(means={**cells_at(), "prefill32k": (5323.560, 0)})
expect("runs0", run(r), 1, "XP18_NO-DATA", 0)
shutil.rmtree(r)

# 18. The boot context line and the SPECDEC na form ride the data
#     verdicts: no specdec lines in the dhq serve log, the bar log
#     honestly absent (the battery-only leg banks none).
r = fixture(means=cells_at(), boot="430", specdec=False)
expect("boot-ctx", run(r), 0, "XP18_GREEN_AT_PAR", 4,
       ("XP18_BOOT_CONTEXT boot_b_seconds=430 bar=430 "
        "context_never_gate",
        "XP18_SPECDEC bar serve_log_absent data_never_gate",
        "XP18_SPECDEC dhq lines=0 mean_acc=na avg_acc=na"))
shutil.rmtree(r)

# 19. The serve-log-absent honesty: no b/serve.log at all (a face set
#     without the bench capture) -- the mechanism is na, never a
#     no-op claim, and the verdict composes from the cells.
r = fixture(means=cells_at(), mechanism=False, specdec=False)
expect("serve-absent", run(r), 0, "XP18_GREEN_AT_PAR", 4,
       ("XP18_MECHANISM quantized_head_census=na serve_log_absent "
        "path=serve.log",
        "XP18_SPECDEC bar serve_log_absent data_never_gate",
        "XP18_SPECDEC dhq serve_log_absent data_never_gate",
        "greedy_same=3 mechanism=na"))
shutil.rmtree(r)

print("XP18_ANALYZER_SMOKE_OK checks=%d" % checks)
