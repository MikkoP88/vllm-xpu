# The XP-15 off-leg analyzer smoke (2026-12-28): every verdict path over
# crafted fixtures, the boundary cases included (the +/-1% and +/-5%
# edges), before any rig contact. The analyzer runs as a real
# subprocess ([sys.executable], never a PATH python) over the same
# fixture shapes the runner's bench face writes.
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ANALYZER = os.path.join(HERE, "xp15_offleg_analyze.py")
POSTURE = "fxposture"
BARS = {"solo": 138.628, "agg": 328.905,
        "prefill8k": 4917.15, "prefill32k": 5328.53}


def fixture(means=None, boot="379", with_means=True):
    root = tempfile.mkdtemp(prefix="xp15smoke_")
    if with_means:
        bdir = os.path.join(root, POSTURE, "b", "bench")
        os.makedirs(bdir)
        with open(os.path.join(bdir, "means.txt"), "w",
                  encoding="utf-8", newline="\n") as fh:
            for cell, (mean, runs) in means.items():
                fh.write("RATE_%s_%s mean_tok_s=%s runs=%d\n"
                         % (POSTURE, cell, mean, runs))
        if boot is not None:
            with open(os.path.join(root, POSTURE, "b", "boot_seconds.txt"),
                      "w", encoding="utf-8", newline="\n") as fh:
                fh.write(boot + "\n")
    return root


def run(root, with_boot_dir=True):
    argv = [sys.executable, ANALYZER, root, POSTURE]
    p = subprocess.run(argv, capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


def cells_at(**over):
    means = {c: (BARS[c], 2) for c in BARS}
    for k, v in over.items():
        means[k] = (v, 2)
    return means


checks = 0


def expect(tag, rc_out, want_rc, want_line, want_cells=None):
    global checks
    rc, out, err = rc_out
    lines = out.splitlines()
    ok = rc == want_rc and any(ln.startswith(want_line) for ln in lines)
    if want_cells is not None:
        cell_lines = [ln for ln in lines if ln.startswith("XP15_CELL")]
        ok = ok and len(cell_lines) == want_cells
    if not ok:
        print("SMOKE FAIL %s rc=%d want=%d out=%r err=%r"
              % (tag, rc, want_rc, out, err))
        sys.exit(1)
    checks += 1


# 1. PARITY: every cell at its bar.
r = fixture(means=cells_at())
expect("parity", run(r), 0, "XP15_PARITY_OK", 4)
shutil.rmtree(r)

# 2. DRIFT: agg at -2%.
r = fixture(means=cells_at(agg=328.905 * 0.98))
expect("drift", run(r), 0, "XP15_DRIFT", 4)
_, out, _ = run(r)
assert "agg:-2.000%" in out, out
shutil.rmtree(r)
checks += 1

# 3. GAP: prefill8k at -12%.
r = fixture(means=cells_at(prefill8k=4917.15 * 0.88))
expect("gap", run(r), 0, "XP15_GAP", 4)
_, out, _ = run(r)
assert "prefill8k:-12.000%" in out, out
shutil.rmtree(r)
checks += 1

# 4. The +DRIFT direction too: solo at +2%.
r = fixture(means=cells_at(solo=138.628 * 1.02))
expect("drift-pos", run(r), 0, "XP15_DRIFT", 4)
shutil.rmtree(r)

# 5. Boundary: exactly -1% is PARITY.
r = fixture(means=cells_at(solo=138.628 * 0.99))
expect("b1-parity", run(r), 0, "XP15_PARITY_OK", 4)
shutil.rmtree(r)

# 6. Boundary: -1.1% is DRIFT.
r = fixture(means=cells_at(solo=138.628 * 0.989))
expect("b1-drift", run(r), 0, "XP15_DRIFT", 4)
shutil.rmtree(r)

# 7. Boundary: exactly -5% is DRIFT.
r = fixture(means=cells_at(agg=328.905 * 0.95))
expect("b5-drift", run(r), 0, "XP15_DRIFT", 4)
shutil.rmtree(r)

# 8. Boundary: -5.1% is GAP.
r = fixture(means=cells_at(agg=328.905 * 0.949))
expect("b5-gap", run(r), 0, "XP15_GAP", 4)
shutil.rmtree(r)

# 9. NO-DATA: one cell runs=0 (the mean present, no green runs).
r = fixture(means={**cells_at(), "prefill32k": (5328.53, 0)})
expect("runs0", run(r), 1, "XP15_NO-DATA", 0)
shutil.rmtree(r)

# 10. NO-DATA: means.txt absent.
r = fixture(with_means=False)
expect("absent", run(r), 1, "XP15_NO-DATA", 0)
shutil.rmtree(r)

# 11. The boot context line rides every data verdict.
r = fixture(means=cells_at(), boot="402")
_, out, _ = run(r)
assert any(ln == "XP15_BOOT_CONTEXT boot_b_seconds=402 bar=379 "
             "context_never_gate" for ln in out.splitlines()), out
shutil.rmtree(r)
checks += 1

print("XP15_ANALYZER_SMOKE_OK checks=%d" % checks)
