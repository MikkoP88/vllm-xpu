# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Validate the fork-owned documentation (docs/xpu/**/*.md).

Checks every fork-owned markdown page the way a renderer or a fresh
reader would: links and anchors resolve, tables are well formed, heading
levels do not jump, code fences balance, the format is clean, and every
entry of docs/xpu/.nav.yml points at a file that exists. The fork's
AGENTS.md stays under upstream's 300-line guide budget and the upstream
root AGENTS.md (an upstream file the fork's wiring commit adds one line to)
under 200.

Usage:
    python tools/vllm-xpu/validate_docs.py [options]

Args:
    --root: repository root (default: the current directory).
    --all: also advisory-check the upstream docs tree; non-fork findings
        are reported but do not fail the gate.
    -v: list every file as it passes.

Returns:
    0 when clean, 1 when there are findings (path:line: message).

"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import regex as re

FORK_DOC_ROOT = Path("docs") / "xpu"
NAV_FILE = FORK_DOC_ROOT / ".nav.yml"
# Upstream's agent-instruction architecture budget for domain guides
# (docs/contributing/editing-agent-instructions.md); the same number
# tools/pre_commit/check_agent_files.py enforces.
AGENT_GUIDE_BUDGET = 300
ROOT_AGENT_GUIDE_BUDGET = 200

LINK_RE = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
IMG_RE = re.compile(r"!\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
HEAD_RE = re.compile(r"^(#{1,6})\s+(.*?)\s*#*\s*$")
ANCHOR_ID_RE = re.compile(r"\{[#.]([A-Za-z0-9_-]+)\}")
HTML_ID_RE = re.compile(r"<a\s+(?:name|id)=[\"']([A-Za-z0-9_-]+)[\"']")
FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")
SKIP_PROTO = ("http://", "https://", "mailto:", "ftp://")


def slug_anchor(text: str) -> str:
    """GitHub-style heading anchor (lowercase, punctuation dropped)."""
    text = re.sub(r"[`*_]", "", text).strip().lower()
    text = re.sub(r"[^\w\s-]", "", text)
    return re.sub(r"\s+", "-", text)


def file_anchors(path: Path) -> set[str]:
    anchors: set[str] = set()
    in_fence = False
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if FENCE_RE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        m = HEAD_RE.match(line)
        if m:
            anchors.add(slug_anchor(m.group(2)))
        anchors.update(HTML_ID_RE.findall(line))
        anchors.update(ANCHOR_ID_RE.findall(line))
    return anchors


def split_row(line: str) -> list[str]:
    """Split a table row into cells. NOTE: an escaped pipe (\\|) counts as
    a separator here by design -- the renderer-visible law is "no pipes in
    cells"; use "/" instead."""
    line = line.strip()
    if line.startswith("|"):
        line = line[1:]
    if line.endswith("|"):
        line = line[:-1]
    return [c.strip() for c in line.split("|")]


class Findings:
    def __init__(self, verbose: bool) -> None:
        self.errors: list[str] = []
        self.advisories: list[str] = []
        self.verbose = verbose

    def err(self, path: Path, line: int, msg: str) -> None:
        self.errors.append(f"{path.as_posix()}:{line}: {msg}")

    def advise(self, path: Path, line: int, msg: str) -> None:
        self.advisories.append(f"{path.as_posix()}:{line}: {msg}")

    def note_pass(self, path: Path) -> None:
        if self.verbose:
            print(f"ok {path.as_posix()}")


def check_file(path: Path, root: Path, f: Findings) -> None:
    rel = path.relative_to(root)
    text = path.read_text(encoding="utf-8", errors="replace")
    lines = text.splitlines()

    in_fence = False
    h1_count = 0
    prev_level = 0
    blank_run = 0
    table_cols: int | None = None
    table_start = 0

    for i, line in enumerate(lines, start=1):
        if FENCE_RE.match(line):
            in_fence = not in_fence
            table_cols = None
            continue
        if in_fence:
            continue

        if line.rstrip() != line:
            f.err(rel, i, "trailing whitespace")

        blank_run = blank_run + 1 if not line.strip() else 0
        if blank_run >= 3:
            f.err(rel, i, "three or more consecutive blank lines")

        m = HEAD_RE.match(line)
        if m:
            level = len(m.group(1))
            if level == 1:
                h1_count += 1
            if prev_level and level > prev_level + 1:
                f.err(rel, i, f"heading level jump h{prev_level} -> h{level}")
            prev_level = level

        if line.lstrip().startswith("|"):
            cols = len(split_row(line))
            if table_cols is None:
                table_cols = cols
                table_start = i
                if any(not c for c in split_row(line)[:1]):
                    f.err(rel, i, "table header starts with an empty cell")
            elif cols != table_cols:
                f.err(
                    rel,
                    i,
                    f"table column count {cols} != header {table_cols} "
                    f"(header at line {table_start})",
                )
        else:
            table_cols = None

        for target in LINK_RE.findall(line):
            check_target(target, rel, root, f, i)

        for src in IMG_RE.findall(line):
            check_target(src, rel, root, f, i, image=True)

    if in_fence:
        f.err(rel, len(lines), "unbalanced code fence at end of file")
    if h1_count > 1:
        f.err(rel, 0, f"{h1_count} top-level headings (max 1)")
    if "\t" in text:
        f.err(rel, 0, "tab characters present (use spaces)")

    # Agent-guide line budget of the fork's own entry guide. (The upstream
    # root guide is an upstream file the fork's wiring commit adds one line
    # to; only its budget is the fork's to hold: check_root_budget.)
    if rel == FORK_DOC_ROOT / "AGENTS.md" and len(lines) > AGENT_GUIDE_BUDGET:
        f.err(rel, 0, f"{len(lines)} lines > {AGENT_GUIDE_BUDGET} budget")

    f.note_pass(rel)


def check_root_budget(root: Path, f: Findings) -> None:
    """Hold the upstream root AGENTS.md under its budget.

    Its content is upstream's and is never checked here (the fork adds one
    guide-list line to it); only the line budget of the file the fork
    touches is the fork's to hold.
    """
    path = root / "AGENTS.md"
    if not path.is_file():
        return
    n_lines = len(path.read_text(encoding="utf-8", errors="replace").splitlines())
    if n_lines > ROOT_AGENT_GUIDE_BUDGET:
        f.err(
            Path("AGENTS.md"), 0, f"{n_lines} lines > {ROOT_AGENT_GUIDE_BUDGET} budget"
        )


def check_target(
    target: str,
    rel: Path,
    root: Path,
    f: Findings,
    line: int,
    image: bool = False,
) -> None:
    if target.startswith(SKIP_PROTO) or target.startswith("//"):
        return
    if target.startswith("/"):
        f.err(rel, line, f"site-absolute link '{target}' (use a relative path)")
        return

    file_part, _, anchor = target.partition("#")
    # Targets are relative to the page, and the page is under --root (never
    # the process cwd: --root must mean what it says).
    if file_part:
        resolved = (root / rel.parent / file_part).resolve()
        if not resolved.exists():
            f.err(rel, line, f"{'image' if image else 'link'} target missing: {target}")
            return
        is_md = resolved.is_file() and resolved.suffix == ".md"
        if anchor and is_md and anchor not in file_anchors(resolved):
            f.err(rel, line, f"anchor #{anchor} not found in {file_part}")
    elif anchor and anchor not in file_anchors((root / rel).resolve()):
        f.err(rel, line, f"anchor #{anchor} not found in this file")


def check_nav(root: Path, f: Findings) -> int:
    nav = root / NAV_FILE
    if not nav.exists():
        f.errors.append(f"{NAV_FILE.as_posix()}: missing (the docs/xpu nav)")
        return 0
    listed = 0
    for i, line in enumerate(nav.read_text(encoding="utf-8").splitlines(), 1):
        token = line.strip().lstrip("-").strip()
        # awesome-nav accepts "Title: path" as well as a bare path.
        _, sep, token = token.rpartition(": ")
        if not token.endswith(".md"):
            continue
        listed += 1
        if not (root / FORK_DOC_ROOT / token).exists():
            f.err(NAV_FILE, i, f"nav entry does not exist: {token}")
    if listed == 0:
        f.err(NAV_FILE, 0, "no .md entries")
    return listed


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", type=Path, default=None)
    ap.add_argument("--all", action="store_true")
    ap.add_argument("-v", "--verbose", action="store_true")
    args = ap.parse_args()

    root = args.root.resolve() if args.root else Path.cwd()
    f = Findings(args.verbose)

    fork_docs = sorted((root / FORK_DOC_ROOT).rglob("*.md"))
    if not fork_docs:
        print(f"validate_docs: no docs under {FORK_DOC_ROOT.as_posix()}")
        return 1
    for p in fork_docs:
        check_file(p, root, f)
    check_root_budget(root, f)
    nav_n = check_nav(root, f)

    checked = len(fork_docs)
    if args.all:
        for p in sorted((root / "docs").rglob("*.md")):
            if FORK_DOC_ROOT in p.relative_to(root).parents:
                continue
            before = len(f.errors)
            check_file(p, root, f)
            checked += 1
            if len(f.errors) > before:  # upstream findings never fail the gate
                moved = f.errors[before:]
                del f.errors[before:]
                f.advisories.extend(moved)

    for a in f.advisories:
        print(f"ADVISORY {a}")
    for e in f.errors:
        print(f"ERROR {e}")
    print(
        f"validate_docs: {len(f.errors)} error(s), "
        f"{len(f.advisories)} advisory(ies) across {checked} file(s)"
        f" ({nav_n} nav entries)"
    )
    return 1 if f.errors else 0


if __name__ == "__main__":
    sys.exit(main())
