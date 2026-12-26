"""The XP-09 per-cell drift diff: the mxfp8 leg's in-boot repeat red
(``repeat=8 of 9 differs=prompt03_thinking``) read from its own bytes.
Compares battery vs battery_repeat within each boot (a and b) for both
fix-2 legs, normalizing the envelope fields (id, created), then for every
differing greedy cell prints the lengths, the first differing character
offset, and a context window either side of that offset."""

import json
import sys
from pathlib import Path

FAMILY = [
    f"prompt{n:02d}_greedy_response.json" for n in range(8)
] + ["prompt03_thinking_response.json"]


def normalized(path):
    with open(path, encoding="utf-8") as f:
        d = json.load(f)
    for k in ("id", "created"):
        d.pop(k, None)
    return d


def message_text(d, field):
    try:
        return d["choices"][0]["message"][field] or ""
    except (KeyError, IndexError, TypeError):
        return None


def content_text(d):
    return message_text(d, "content")


def first_diff(x, y):
    n = min(len(x), len(y))
    for i in range(n):
        if x[i] != y[i]:
            return i
    return n if len(x) != len(y) else None


def ctx(s, i, w=40):
    lo, hi = max(0, i - w), min(len(s), i + w)
    return repr(s[lo:hi])


def compare_boot(leg_dir, boot, lines):
    base = Path(leg_dir) / boot
    b, r = base / "battery", base / "battery_repeat"
    if not r.is_dir():
        lines.append(f"{boot}: no battery_repeat dir")
        return
    diffs = 0
    for name in FAMILY:
        pb, pr = b / name, r / name
        if not pb.is_file() or not pr.is_file():
            lines.append(f"  {boot}/{name} ABSENT b={pb.is_file()} r={pr.is_file()}")
            continue
        db, dr = normalized(pb), normalized(pr)
        if db == dr:
            continue
        diffs += 1
        lines.append(f"  {boot}/{name} DIFF")
        for field in ("content", "reasoning", "reasoning_content"):
            tb, tr = message_text(db, field), message_text(dr, field)
            if tb is None and tr is None:
                continue
            i = first_diff(tb or "", tr or "")
            if i is None and tb == tr:
                continue
            lines.append(f"    {field} lens {len(tb or '')} vs {len(tr or '')} "
                         f"first_diff_at={i}")
            if i is not None:
                lines.append(f"    battery  ...{ctx(tb or '', i)}")
                lines.append(f"    repeat   ...{ctx(tr or '', i)}")
        fb = db["choices"][0].get("finish_reason")
        fr = dr["choices"][0].get("finish_reason")
        if fb != fr:
            lines.append(f"    finish_reason battery={fb} repeat={fr}")
        ub = db.get("usage")
        ur = dr.get("usage")
        if ub != ur:
            lines.append(f"    usage battery={ub} repeat={ur}")
    lines.append(f"{boot}: repeat_diffs={diffs}/{len(FAMILY)}")


def main():
    if len(sys.argv) < 3:
        print("usage: xp09kv_pcell_diff.py <leg dir> [<leg dir> ...]",
              file=sys.stderr)
        return 2
    out = ["# The XP-09 per-cell drift diff (battery vs battery_repeat)."]
    for leg in sys.argv[1:]:
        out.append(f"## {Path(leg).name}")
        for boot in ("a", "b"):
            compare_boot(leg, boot, out)
        out.append("")
    text = "\n".join(out) + "\n"
    Path(".scratch/xp09kv_pcell_diff.md").write_text(
        text, encoding="utf-8", newline="\n")
    print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
