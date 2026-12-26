"""The XP-09 on-leg greedy compare: the MX-KV postures' battery answers
against the banked stock reference (the stock baseline bank's leg-4
target answers). Per-request envelope fields (id, created) normalized;
the whole remaining response compared -- content and finish_reason with
every other field. A DIFF prints the differing field paths, the
divergence evidence the bank's red path reads."""

import json
import sys
from pathlib import Path

FAMILY = [
    f"prompt{n:02d}_greedy_response.json" for n in range(8)
] + ["prompt03_thinking_response.json"]


def normalized(path):
    with open(path, encoding="utf-8") as f:
        d = json.load(f)
    for k in ("id", "created", "system_fingerprint"):
        d.pop(k, None)
    return d


def diff_paths(a, b, prefix=""):
    out = []
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            if k not in a:
                out.append(f"{prefix}{k}: absent in the stock reference")
            elif k not in b:
                out.append(f"{prefix}{k}: absent in the on leg")
            else:
                out += diff_paths(a[k], b[k], f"{prefix}{k}.")
    elif isinstance(a, list) and isinstance(b, list):
        for n, (x, y) in enumerate(zip(a, b)):
            out += diff_paths(x, y, f"{prefix}[{n}].")
        if len(a) != len(b):
            out.append(f"{prefix}: list lengths {len(a)} vs {len(b)}")
    elif a != b:
        sa, sb = str(a), str(b)
        if len(sa) > 60:
            sa = sa[:57] + "..."
        if len(sb) > 60:
            sb = sb[:57] + "..."
        out.append(f"{prefix[:-1]}: stock={sa} on={sb}")
    return out


def compare(on_dir, stock_dir, label):
    on_dir, stock_dir = Path(on_dir), Path(stock_dir)
    same = 0
    lines = [f"battery ({label} vs the reference):"]
    for name in FAMILY:
        on_p, stock_p = on_dir / name, stock_dir / name
        if not on_p.is_file() or not stock_p.is_file():
            lines.append(f"  {name} ABSENT on={on_p.is_file()} stock={stock_p.is_file()}")
            continue
        a, b = normalized(stock_p), normalized(on_p)
        if a == b:
            lines.append(f"  {name} SAME")
            same += 1
        else:
            lines.append(f"  {name} DIFF")
            for p in diff_paths(a, b):
                lines.append(f"    {p}")
    lines.append(f"greedy_family_same={same}/{len(FAMILY)}")
    return same, lines


def main():
    if len(sys.argv) != 5:
        print("usage: xp09kv_compare.py <mx8kv battery dir> <mx4kv battery dir> "
              "<stock battery dir> <out file>", file=sys.stderr)
        return 2
    total, out = 0, [
        "# The XP-09 on-leg greedy compare: the given batteries'",
        f"# answers vs the reference battery {sys.argv[3]}",
        "# (id, created, system_fingerprint normalized; the whole",
        "# remaining response compared).",
    ]
    for d in (sys.argv[1], sys.argv[2]):
        label = Path(d).parent.parent.name
        same, lines = compare(d, sys.argv[3], label)
        total += same
        out += lines + [""]
    out.append(f"XP09KV_GREEDY_TOTAL same={total}/{2 * len(FAMILY)}")
    Path(sys.argv[4]).write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
    print("\n".join(out))
    return 0 if total == 2 * len(FAMILY) else 1


if __name__ == "__main__":
    sys.exit(main())
