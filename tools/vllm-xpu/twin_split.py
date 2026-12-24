# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Split a runner twin into K consecutive, cost-balanced groups of arms.

A twin with arms (`echo "== <NAME>"` headers at column 0, a `TWIN: N ok,
M failed` footer) runs its arms one after another in one process, and on a
spawn-bound substrate the wall time is the whole wait. This tool derives,
from the twin's own bytes, K group scripts that together run every arm
exactly once in the twin's order, each group in its own process (D-37: a
test run in parallel whenever possible). A group script is

    the head -- through the line before the first arm header
    + one line, `echo "PTWIN_HEAD ok=$ok bad=$bad"` -- the head's own
      counters, which twin_aggregate.py reads: every group runs the head
      again, so the head's checks print and count once per group against
      the serial run's once
    + the arm-region helper definitions the group's arms call and do not
      define (carried to a fixed point: a carried helper may call another)
    + the group's consecutive arm blocks
    + the twin's footer

Every structural fact is derived and checked on the bytes. A twin without
arm headers (the gate twins) is refused: the tool serves the runner and
probe twins, whose heads make a per-process work directory (a fixed work
path would make the groups collide).

Weights: a `run <leg>` line costs the measured wall time of that leg in a
serial run (--measured, a JSON object of leg name to seconds) and every
other `run` line the unit weight; an arm without a run is a static check
and costs almost nothing. A group closes once it holds its share and
enough arms remain for the groups after it. The groups are consecutive,
so the aggregated log is comparable line for line with the serial log.

Usage:

    python tools/vllm-xpu/twin_split.py --twin <twin> --outdir <dir> --k <n>
        [--measured <json>] [--md5 <hex>]

Args:
    --twin: the twin, a path (repo-relative or absolute).
    --outdir: where the group scripts and twin_manifest.json go (a
        scratch directory, never the repository; it must hold no group
        set).
    --k: the number of groups, 2 to one less than the arms.
    --measured: the leg wall times of a serial run.
    --md5: the twin md5 the caller expects (the bytes being proven).

Returns:
    0 and a TWIN_SPLIT_OK line; 2 when the twin does not fit the form
    or the output directory holds a group set.

"""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import sys

import regex as re

UNIT_S = 240.0  # the weight of a run without a measured wall time
NO_RUN_S = 1.0  # an arm without a run is a static check: seconds
HEADER = 'echo "== '
FOOTER_SUMMARY = 'echo "TWIN: '
FOOTER_EXIT = '[ "$bad" -eq 0 ]'
MARKER = 'echo "PTWIN_HEAD ok=$ok bad=$bad"'
FUNC = re.compile(r"^([a-z_][a-z0-9_]*)\(\) \{")
RUN_LEG = re.compile(r"\s*run ([a-z0-9_-]+)$")
RUN_ANY = re.compile(r"\s*run \S+")
ARM_NAME = re.compile(r'echo "== ([A-Z_0-9]+)')
SUBJECT = re.compile(r"^SCRIPT=(tools/vllm-xpu/[A-Za-z0-9_]+\.(sh|py))$")


def refuse(msg: str) -> None:
    print(f"TWIN_SPLIT_REFUSED {msg}")
    sys.exit(2)


def mentions(text: str, name: str) -> bool:
    """A word-boundary mention anywhere in the text, comments included.

    An over-carried definition is inert; a missing one is a red.
    """
    pat = r"(?<![A-Za-z0-9_])" + re.escape(name) + r"(?![A-Za-z0-9_])"
    return re.search(pat, text) is not None


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--twin", type=pathlib.Path, required=True)
    ap.add_argument("--outdir", type=pathlib.Path, required=True)
    ap.add_argument("--k", type=int, required=True)
    ap.add_argument("--measured", type=pathlib.Path, default=None)
    ap.add_argument("--md5", default=None)
    args = ap.parse_args()

    root = pathlib.Path(__file__).resolve().parents[2]
    twin = args.twin if args.twin.is_absolute() else root / args.twin
    try:
        twin_rel = twin.resolve().relative_to(root).as_posix()
    except ValueError:
        twin_rel = twin.resolve().as_posix()
    data = twin.read_bytes()
    digest = hashlib.md5(data).hexdigest()
    if args.md5 and args.md5 != digest:
        refuse(f"twin md5 {digest}, expected {args.md5}")
    if b"\r" in data:
        refuse("a carriage return in the twin")
    lines = data.decode("utf-8").split("\n")
    if lines[-1] != "":
        refuse("no final newline")
    lines = lines[:-1]

    # the form: arm headers at column 0, the two-line footer, the head's
    # counters and per-process work directory
    hdr = [i for i, line in enumerate(lines) if line.startswith(HEADER)]
    if len(hdr) < 3:
        refuse(f"{len(hdr)} arm headers: not an arm-structured twin")
    if not 1 < args.k < len(hdr):
        refuse(f"k={args.k} for {len(hdr)} arms")
    if not lines[-2].startswith(FOOTER_SUMMARY) or not lines[-1].startswith(
        FOOTER_EXIT
    ):
        refuse(f"the footer is not the twin's: {lines[-2]!r} {lines[-1]!r}")
    head, footer = lines[: hdr[0]], lines[-2:]
    last_arm_end = len(lines) - 2
    if not any(re.match(r"^(ok|bad)=", line) for line in head):
        refuse("the head sets no counters")
    if not any("mktemp -d" in line for line in head):
        refuse("the head makes no per-process work directory")

    # the arm-region helper definitions: `name() {` at column 0 through the
    # column-0 `}`; the two counts must agree (no stray brace, no open body)
    funcs: list[tuple[str, list[str]]] = []
    i = hdr[0]
    while i < last_arm_end:
        m = FUNC.match(lines[i])
        if m:
            j = i
            while j < last_arm_end and lines[j] != "}":
                j += 1
            if j >= last_arm_end:
                refuse(f"a helper at line {i + 1} does not close at column 0")
            funcs.append((m.group(1), lines[i : j + 1]))
            i = j + 1
        else:
            i += 1
    closes = sum(1 for k in range(hdr[0], last_arm_end) if lines[k] == "}")
    if closes != len(funcs):
        refuse(
            f"{len(funcs)} helper definitions but {closes} column-0 closes "
            "in the arm region"
        )
    defined = [name for name, _ in funcs]
    if len(set(defined)) != len(defined):
        refuse("a helper is defined twice")

    measured: dict[str, float] = {}
    if args.measured:
        measured = json.loads(args.measured.read_text(encoding="utf-8"))

    # the arm blocks and their weights
    blocks, names, weights, legs_of = [], [], [], []
    for j, h in enumerate(hdr):
        end = hdr[j + 1] if j + 1 < len(hdr) else last_arm_end
        block = lines[h:end]
        name = ARM_NAME.match(block[0])
        if not name:
            refuse(f"an arm header without a name at line {h + 1}")
        legs = [m.group(1) for line in block if (m := RUN_LEG.match(line))]
        extra = sum(1 for line in block if RUN_ANY.match(line)) - len(legs)
        weight = (
            sum(measured.get(leg, UNIT_S) for leg in legs)
            + UNIT_S * extra
            + (0.0 if legs or extra else NO_RUN_S)
        )
        blocks.append(block)
        names.append(name.group(1))
        weights.append(weight)
        legs_of.append(legs)
    if len(set(names)) != len(names):
        refuse("an arm name repeats")
    total = sum(weights)

    # consecutive groups: a group closes once it holds its share and enough
    # arms remain for the groups after it
    groups: list[list[int]] = []
    cur: list[int] = []
    acc = 0.0
    for k in range(len(blocks)):
        cur.append(k)
        acc += weights[k]
        remaining = args.k - len(groups) - 1
        if (
            remaining > 0
            and acc >= total / args.k
            and len(blocks) - (k + 1) >= (remaining)
        ):
            groups.append(cur)
            cur, acc = [], 0.0
    if cur:
        groups.append(cur)
    if len(groups) != args.k or sum(len(g) for g in groups) != len(blocks):
        refuse(f"{len(groups)} groups formed for k={args.k}")

    # the subject: the first column-0 SCRIPT= in the head names the script
    # the twin reads; its md5 is pinned beside the twin's
    subject = next(
        (SUBJECT.match(line) for line in head if line.startswith("SCRIPT=")), None
    )
    subject_path = subject.group(1) if subject else None
    subject_md5 = (
        hashlib.md5((root / subject_path).read_bytes()).hexdigest()
        if subject_path
        else None
    )

    outdir = args.outdir
    scripts = [outdir / f"group_{g}.sh" for g in range(args.k)]
    if (outdir / "twin_manifest.json").exists() or any(p.exists() for p in scripts):
        refuse(f"{outdir} holds a group set: set it aside first")

    manifest: dict = {
        "tool": "tools/vllm-xpu/twin_split.py",
        "twin": twin_rel,
        "twin_md5": digest,
        "subject": subject_path,
        "subject_md5": subject_md5,
        "k": args.k,
        "arms": len(blocks),
        "legs": sum(len(legs) for legs in legs_of),
        "first_header_line": hdr[0] + 1,
        "head_lines": hdr[0],
        "helpers": defined,
        "unit_s": UNIT_S,
        "measured_legs": len(measured),
        "total_weight_s": round(total),
        "groups": [],
    }
    outdir.mkdir(parents=True, exist_ok=True)
    for g, idx in enumerate(groups):
        own = [line for i in idx for line in blocks[i]]
        defined_here = {m.group(1) for line in own if (m := FUNC.match(line))}
        carried: list[tuple[str, list[str]]] = []
        text, changed = "\n".join(own), True
        while changed:
            changed = False
            for name, def_lines in funcs:
                if name in defined_here or any(c == name for c, _ in carried):
                    continue
                if mentions(text, name):
                    carried.append((name, def_lines))
                    text += "\n" + "\n".join(def_lines)
                    changed = True
        body = head + [MARKER] + [line for _, d in carried for line in d] + own + footer
        blob = ("\n".join(body) + "\n").encode()
        scripts[g].write_bytes(blob)
        weight = sum(weights[i] for i in idx)
        manifest["groups"].append(
            {
                "script": scripts[g].name,
                "md5": hashlib.md5(blob).hexdigest(),
                "lines": len(body),
                "weight_s": round(weight),
                "arms": [names[i] for i in idx],
                "legs": [leg for i in idx for leg in legs_of[i]],
                "carried": [c for c, _ in carried],
            }
        )
        first, last = names[idx[0]], names[idx[-1]]
        n_legs = len(manifest["groups"][-1]["legs"])
        print(
            f"group {g}: {len(idx):3d} arms {n_legs:3d} legs "
            f"est {weight / 60:5.1f} min  {first} .. {last}  carried={len(carried)}"
        )
    (outdir / "twin_manifest.json").write_text(
        json.dumps(manifest, indent=1) + "\n", encoding="utf-8", newline="\n"
    )
    heaviest = max(grp["weight_s"] for grp in manifest["groups"])
    print(
        f"TWIN_SPLIT_OK twin={twin_rel} twin_md5={digest} "
        f"subject_md5={subject_md5} k={args.k} arms={len(blocks)} "
        f"legs={manifest['legs']} measured_legs={len(measured)} "
        f"serial_est_h={total / 3600:.1f} parallel_est_h={heaviest / 3600:.1f} "
        f"carried_total={sum(len(grp['carried']) for grp in manifest['groups'])} "
        f"outdir={outdir}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
