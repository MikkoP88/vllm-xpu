# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Aggregate a parallel twin run and prove it against the serial run.

twin_split.py derives K group scripts from a twin; twin_parallel.sh runs
them at once and reads their logs here, in group order. The aggregator
keeps the header and verdict lines (the lines the serial log carries),
writes them as one log in the serial order, checks every group, and
compares the serial twin's log: while the serial run is in flight, its
closed lines must be a PREFIX of the aggregated lines (the same bytes,
the same arms, the same order); once the serial log carries its footer,
the comparison is FULL equality plus the ok/failed totals. The serial run
is the oracle: the groups may differ in number and shape, the verdict
lines may not.

The head's own lines: every group script is head + arms + footer, so the
head's checks print and count once PER GROUP against the serial run's
once. Each group script prints `PTWIN_HEAD ok=<n> bad=<m>` after its head
(the split inserts that one line) and the aggregator drops, in every
group but the first, the head's kept lines (those before the first arm
header) -- they must equal the serial's own head lines -- and takes the
head's counters off that group's totals. The first parallel run of the
D-35 proof (2026-12-24, 12 groups, every group rc 0) was reported unequal
at exactly that line before this rule.

A group is bad on its own when it printed no single head line (its head
exited early), no single green footer, a FAIL verdict, or a bash error
report (`<path>/group_<n>.sh: line <l>: ...`, the class of the first
parallel run: a helper definition missing from a group makes its arm's
census print nothing, which a count-only check cannot see).

Usage:

    python tools/vllm-xpu/twin_aggregate.py <outdir> [serial log] [tag]

Args:
    <outdir>: the split's output directory (its twin_manifest.json
        names the groups; the group logs are read beside it).
    <serial log>: the serial twin's log, a path, or a name (a stem gets
        `.log`) beside the manifest. Absent: the groups are checked and
        aggregated, the equivalence is not proved, and the exit is 1.
    <tag>: the run's own log set (group_<n>.<tag>.log, all.<tag>.log);
        none is the plain set.

Returns:
    0 only when the run equals the serial log, every group is clean and
    nothing failed (the last line is PTWIN_GREEN); 1 otherwise.

Requires:
    a python with the regex module, like every fork tool's import (a bare
    Linux python lacks it; the first run of this harness on one found that
    out at its aggregation, after every group had exited 0).

"""

from __future__ import annotations

import json
import pathlib
import sys

import regex as re

LINE = re.compile(r"^(== |[A-Z][A-Z_0-9]*: )")
FOOT = re.compile(r"^TWIN: (\d+) ok, (\d+) failed$")
FAIL = re.compile(r"^[A-Z][A-Z_0-9]*: FAIL")
MARK = re.compile(r"^PTWIN_HEAD ok=(\d+) bad=(\d+)$")
BASHERR = re.compile(r"^(?:.*/)?group_\d+\.sh: line \d+: ")


def keep(text: str) -> tuple[list[str], list[tuple[str, str]]]:
    """The kept lines (headers and verdicts, never a footer) and the footers."""
    ls = text.split("\n")
    kept = [line for line in ls if LINE.match(line) and not FOOT.match(line)]
    feet = [m.groups() for line in ls if (m := FOOT.match(line))]
    return kept, feet


def head_split(kept: list[str]) -> tuple[list[str], list[str]]:
    """The head's kept lines (before the first arm header) and the rest."""
    n = next((i for i, line in enumerate(kept) if line.startswith("== ")), len(kept))
    return kept[:n], kept[n:]


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    out = pathlib.Path(sys.argv[1])
    serial_arg = sys.argv[2] if len(sys.argv) > 2 else ""
    tag = sys.argv[3] if len(sys.argv) > 3 else ""
    if not re.fullmatch(r"[A-Za-z0-9_]*", tag):
        print(f"EQUIVALENT=NO a tag is [A-Za-z0-9_]*: {tag!r}")
        return 1
    sfx = f".{tag}" if tag else ""
    manifest = json.loads((out / "twin_manifest.json").read_text(encoding="utf-8"))
    k = len(manifest["groups"])

    serial_path: pathlib.Path | None = None
    if serial_arg:
        p = pathlib.Path(serial_arg)
        if p.parent == pathlib.Path("."):
            p = out / p
        if not p.exists() and not p.name.endswith(".log"):
            p = p.with_name(p.name + ".log")
        serial_path = p
    serial, serial_feet, serial_head = [], [], None
    if serial_path and serial_path.exists():
        serial, serial_feet = keep(
            serial_path.read_text(encoding="utf-8", errors="replace")
        )
        # the head lines are a complete block once the serial's first arm began
        if any(line.startswith("== ") for line in serial):
            serial_head, _ = head_split(serial)

    agg: list[str] = []
    per_group: list[tuple] = []
    bad_groups: set[int] = set()
    reasons: dict[int, list[str]] = {}
    total_ok = total_bad = 0
    # group 0's head lines, the reference when no serial log is given
    first_head: list[str] | None = None
    for g in range(k):
        path = out / f"group_{g}{sfx}.log"
        if not path.exists():
            bad_groups.add(g)
            reasons[g] = ["NO LOG"]
            per_group.append((g, 0, ("-", "-"), 0, 0, 0, 0))
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        kept, feet = keep(text)
        all_lines = text.split("\n")
        marks = [m.groups() for line in all_lines if (m := MARK.match(line))]
        head_block, body = head_split(kept)
        fails = [line for line in kept if FAIL.match(line)]
        errs = [line for line in all_lines if BASHERR.match(line)]
        why = []
        if len(marks) != 1:
            why.append(f"head lines {len(marks)}")
        if len(feet) != 1 or feet[0][1] != "0":
            why.append(f"footer {feet or 'none'}")
        if fails or errs:
            why.append(f"FAIL lines {len(fails)}, bash errors {len(errs)}")
        reference = serial_head if serial_head is not None else first_head
        if reference is not None and head_block != reference:
            why.append(f"head block differs: {head_block[:2]}")
        if why:
            bad_groups.add(g)
            reasons[g] = why
        if g == 0:
            first_head = head_block
        # group 0's head lines are the serial's own; a later group's are the
        # same checks run again: dropped, their counters taken off the totals
        agg += head_block if g == 0 else []
        agg += body
        if feet:
            drop = (0, 0)
            if g > 0 and len(marks) == 1:
                drop = (int(marks[0][0]), int(marks[0][1]))
            total_ok += int(feet[0][0]) - drop[0]
            total_bad += int(feet[0][1]) - drop[1]
        foot = feet[0] if feet else ("-", "-")
        per_group.append(
            (g, len(kept), foot, len(fails), len(errs), len(head_block), len(body))
        )

    (out / f"all{sfx}.log").write_text(
        "\n".join(agg) + "\n", encoding="utf-8", newline="\n"
    )
    for g, n, foot, nf, ne, nh, nb in per_group:
        print(
            f"group {g}: verdict lines {n:3d}  TWIN: {foot[0]} ok, {foot[1]} failed  "
            f"FAIL lines {nf}  bash errors {ne}  head lines {nh}  body lines {nb}"
            + (f"  BAD {reasons[g]}" if g in reasons else "")
        )
    print(f"TOTAL ok={total_ok} failed={total_bad} bad_groups={sorted(bad_groups)}")
    for g in sorted(bad_groups):
        path = out / f"group_{g}{sfx}.log"
        if path.exists():
            for line in path.read_text(encoding="utf-8", errors="replace").split("\n"):
                if BASHERR.match(line) or FAIL.match(line):
                    print(f"  group {g}: {line}")

    if serial_path is None:
        print("EQUIVALENT=NO no serial log given")
        return 1
    if not serial_path.exists():
        print(f"EQUIVALENT=NO serial log {serial_path} absent")
        return 1
    # the serial log's last line can be an arm header still running:
    # compare through the last closed verdict
    cmp_n = len(serial)
    while cmp_n > 0 and serial[cmp_n - 1].startswith("== "):
        cmp_n -= 1
    complete = len(serial_feet) == 1
    same = agg[:cmp_n] == serial[:cmp_n]
    if complete:
        same = same and len(agg) == len(serial)
        s_ok, s_bad = int(serial_feet[0][0]), int(serial_feet[0][1])
        print(
            f"serial footer: {s_ok} ok, {s_bad} failed "
            f"(the parallel totals {total_ok} ok, {total_bad} failed)"
        )
        same = same and (s_ok, s_bad) == (total_ok, total_bad)
    mode = "full" if complete else "prefix"
    verdict = "yes" if same else "NO"
    print(
        f"EQUIVALENT={verdict} mode={mode} serial={serial_path.name} "
        f"serial_lines={len(serial)} compared={cmp_n} agg_lines={len(agg)}"
    )
    if not same:
        for i, (a, s) in enumerate(zip(agg, serial)):
            if a != s:
                print(
                    f"first difference at line {i + 1}:\n"
                    f"  parallel: {a}\n  serial:   {s}"
                )
                break
        else:
            print(
                f"one log ends first: parallel {len(agg)} lines, "
                f"serial compared {cmp_n} lines"
            )
        return 1
    if bad_groups or total_bad:
        return 1
    print("PTWIN_GREEN")
    return 0


if __name__ == "__main__":
    sys.exit(main())
