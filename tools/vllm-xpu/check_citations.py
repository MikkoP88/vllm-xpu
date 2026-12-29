# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Check that every citation in the fork's documentation exists.

A fork document cites upstream by path and line, by environment variable
name, and by command-line flag. This gate resolves each citation against
the bytes at the base tag (the release tag the fork's `main` sits on) and
against the fork's own files, and fails when one does not exist: a path
that is not in the tree at the tag, a line beyond the end of a file, an
environment variable or a flag that nothing at the tag defines. A citation
the tag cannot know (a planned fork file, an untracked local file) is
listed with its reason in tools/vllm-xpu/check_citations.allow; a line
`!path` there is a citation of absence, and the gate fails when the path
exists. A `line:<source>:<path>:<line>` entry exempts only that exact
beyond-end citation in that source document; it never exempts a missing path
or another source or span.

The documents are every Markdown file under docs/xpu/ and, when the
directory exists, under results/ (the banks); `--docs` names one
directory to check alone.

Checked, inside backtick spans and fenced code blocks:

- path refs: a path with a slash, or a bare file name, each with an
  optional `:line` or `:line-line` suffix. A brace list is read as its
  first alternative (`{a,b}/x.py` is `a/x.py`). A fork path (`docs/xpu/`,
  `tools/vllm-xpu/`, `results/`, `patches/`) resolves in the work tree;
  any other path resolves at the tag by its full path or by a unique
  suffix. A bare name resolves to a fork tool, then a fork document, then
  the last full path with that name cited earlier in the same document,
  then a file of that name beside a path cited on the same line (in
  that directory),
  then a unique name at the tag (the repository's root file first). A
  line-bounded ref whose line does not fit the base tag is read at a
  release tag named on the same line (a citation at an older tag).
- environment variables: every `VLLM_<NAME>` exists at the tag, in the
  fork's tools, or in the allow file. A family prefix (`VLLM_XPU_`) is
  not a name and is skipped.
- flags: every `--kebab-case` flag exists at the tag, in the fork's
  tools, or in the allow file. A `git` command's own flags are skipped.

Not citations: a token next to a placeholder (`<name>`) or a glob, a
token followed by a colon and a non-number (an image or a package spec),
a two-part name with no file extension whose first part is not a
directory at the tag (a model repository id), and a pytest node id after
`::`.

Table cells under a header that names the predecessor are skipped: they
hold provenance names, not citations.

Usage:
    python tools/vllm-xpu/check_citations.py [options]

Args:
    --root: repository root (default: two directories above this file).
    --tag: the release tag to resolve against (default: the latest
        v-prefixed tag `git describe` finds).
    --docs: the one documentation directory to check (default: docs/xpu
        and, when it exists, results).
    --allow: the allow file, one token per line, comments with `#`
        (default: tools/vllm-xpu/check_citations.allow).
    -v: list every citation as it resolves.

Returns:
    0 when clean, 1 when a citation does not exist, 2 when a check did
    not run (no tag, a git failure, an unreadable allow file).

"""

from __future__ import annotations

import argparse
import subprocess
import sys
from collections import Counter
from collections.abc import Iterator
from pathlib import Path

import regex as re

FORK_TOOLS = Path("tools") / "vllm-xpu"
DEFAULT_DOCS = Path("docs") / "xpu"
DEFAULT_RESULTS = Path("results")
DEFAULT_ALLOW = FORK_TOOLS / "check_citations.allow"
FORK_PREFIXES = ("docs/xpu/", "tools/vllm-xpu/", "results/", "patches/")
FORK_DIRS = tuple(p.rstrip("/") for p in FORK_PREFIXES)
FILE_EXTS = (
    "py",
    "sh",
    "md",
    "yaml",
    "yml",
    "txt",
    "toml",
    "json",
    "jinja",
    "cu",
    "cuh",
    "cpp",
    "h",
    "hpp",
    "rs",
    "ts",
    "tsx",
    "js",
    "cfg",
    "ini",
    "html",
    "xml",
    "csv",
)
FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")
INLINE_RE = re.compile(r"(`+)(.+?)\1")
SEPARATOR_RE = re.compile(r"^\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)*\|?$")
PATH_RE = re.compile(
    r"(?<![\w<>/.\->*])"
    r"(?P<path>"
    r"[\w.\-]+(?:/[\w.\-]+)+/?"
    r"|[\w\-][\w.\-]*\.(?:" + "|".join(FILE_EXTS) + r")"
    r")"
    r"(?::(?P<a>\d+)(?:-(?P<b>\d+))?)?"
    r"(?![\w/\-<:]|-<)"
)
BARE_LINE_RE = re.compile(r"^:(\d+)(?:-(\d+))?$")
ENV_RE = re.compile(r"\bVLLM_[A-Z0-9]+(?:_[A-Z0-9]+)*")
FLAG_RE = re.compile(r"(?<![\w-])--[a-z][a-z0-9]*(?:-[a-z0-9]+)*")
BRACE_RE = re.compile(r"\{([^{},]*)(?:,[^{}]*)?\}")
TAG_ON_LINE_RE = re.compile(r"\bv\d+\.\d+\.\d+[A-Za-z0-9.]*\b")

# (kind, path at the tag, path in the work tree)
Hit = tuple[str, str | None, Path | None]


def git(root: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", *args],
        cwd=root,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def split_row(line: str) -> list[str]:
    """Split a table row into cells (the fork forbids pipes in cells)."""
    line = line.strip()
    if line.startswith("|"):
        line = line[1:]
    if line.endswith("|"):
        line = line[:-1]
    return [c.strip() for c in line.split("|")]


def expand_braces(span: str) -> str:
    """Read a brace list as its first alternative."""
    return BRACE_RE.sub(lambda m: m.group(1), span)


def mask_cells(line: str, cols: set[int]) -> str:
    """Blank the cells of a table row that sit in the given columns."""
    if not cols or not line.lstrip().startswith("|"):
        return line
    lead = line[: len(line) - len(line.lstrip())]
    cells = split_row(line)
    for col in cols:
        if col < len(cells):
            cells[col] = ""
    return lead + "| " + " | ".join(cells) + " |"


def provenance_cols(line: str, nxt: str) -> set[int] | None:
    """The columns of a table whose header row is this line and names the
    predecessor; None when the line does not open a table."""
    if not line.lstrip().startswith("|") or not SEPARATOR_RE.match(nxt.strip()):
        return None
    return {i for i, c in enumerate(split_row(line)) if "predecessor" in c.lower()}


def scannable(lines: list[str]) -> Iterator[tuple[int, str, bool]]:
    """Yield (line number, text, fenced) for every line outside provenance
    cells; inside a fence the whole line is code."""
    in_fence = False
    cols: set[int] = set()
    for i, line in enumerate(lines, 1):
        if FENCE_RE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            yield i, line, True
            continue
        nxt = lines[i] if i < len(lines) else ""
        opened = provenance_cols(line, nxt)
        if opened is not None:
            cols = opened
        elif not line.lstrip().startswith("|"):
            cols = set()
        yield i, mask_cells(line, cols), False


def code_spans(text: str, fenced: bool) -> Iterator[str]:
    if fenced:
        yield text
        return
    for m in INLINE_RE.finditer(text):
        yield m.group(2)


class Findings:
    def __init__(self, verbose: bool) -> None:
        self.errors: list[str] = []
        self.advisories: list[str] = []
        self.verbose = verbose
        self.counts: Counter[str] = Counter()

    def err(self, rel: str, line: int, msg: str) -> None:
        self.errors.append(f"{rel}:{line}: {msg}")

    def advise(self, rel: str, line: int, msg: str) -> None:
        self.advisories.append(f"{rel}:{line}: {msg}")

    def ok(self, rel: str, line: int, family: str, msg: str) -> None:
        self.counts[family] += 1
        if self.verbose:
            print(f"ok {rel}:{line}: {family} {msg}")


class Resolver:
    """Resolves citations against one tag and the fork's work tree."""

    def __init__(
        self,
        root: Path,
        tag: str,
        docs: list[Path],
        allow: set[str],
        absent: set[str],
        line_allow: set[str] | None = None,
    ) -> None:
        self.root = root
        self.tag = tag
        self.allow = allow
        self.absent = absent
        self.line_allow = line_allow or set()
        self.docs = docs
        self.git_failed = False
        self._listing: list[str] | None = None
        self._basenames: dict[str, list[str]] | None = None
        self._doc_names: dict[str, list[Path]] | None = None
        self._fork_tools_text: str | None = None
        self._exists: dict[str, bool] = {}
        self._kind: dict[str, str] = {}
        self._lines: dict[tuple[str, str], list[str] | None] = {}
        self._env_ok: dict[str, bool] = {}
        self._flag_ok: dict[str, bool] = {}

    # -- the tree at the tag

    @property
    def listing(self) -> list[str]:
        if self._listing is None:
            out = git(self.root, "ls-tree", "-r", "--name-only", self.tag)
            if out.returncode != 0:
                self.git_failed = True
                self._listing = []
            else:
                self._listing = [p for p in out.stdout.splitlines() if p]
        return self._listing

    @property
    def basenames(self) -> dict[str, list[str]]:
        if self._basenames is None:
            table: dict[str, list[str]] = {}
            for p in self.listing:
                table.setdefault(p.rsplit("/", 1)[-1], []).append(p)
            self._basenames = table
        return self._basenames

    def exists_at(self, tag: str, path: str) -> bool:
        key = f"{tag}:{path}"
        if key not in self._exists:
            out = git(self.root, "cat-file", "-e", key)
            # A missing path under a valid revision is fatal (128), not
            # "absent"; so is a revision that is not a ref at all (a package
            # version named on a line reads as a tag by TAG_ON_LINE_RE); and
            # a path present in the work tree but absent at the revision
            # names the disk copy in git's error. All three are absent
            # here; none is a git failure of the check.
            if (
                out.returncode != 0
                and "does not exist" not in out.stderr
                and "invalid object name" not in out.stderr
                and "exists on disk, but not in" not in out.stderr
            ):
                self.git_failed = True
            self._exists[key] = out.returncode == 0
        return self._exists[key]

    def is_blob(self, tag: str, path: str) -> bool:
        return self.kind_at(tag, path) == "blob"

    def is_tree(self, tag: str, path: str) -> bool:
        return self.kind_at(tag, path) == "tree"

    def kind_at(self, tag: str, path: str) -> str:
        key = f"{tag}:{path}"
        if key not in self._kind:
            out = git(self.root, "cat-file", "-t", key)
            if out.returncode != 0:
                self.git_failed = True
            self._kind[key] = out.stdout.strip()
        return self._kind[key]

    def lines_at(self, tag: str, path: str) -> list[str] | None:
        key = (tag, path)
        if key not in self._lines:
            out = git(self.root, "show", f"{tag}:{path}")
            if out.returncode != 0:
                self.git_failed = True
                self._lines[key] = None
            else:
                self._lines[key] = out.stdout.splitlines()
        return self._lines[key]

    # -- the fork's work tree

    @property
    def doc_names(self) -> dict[str, list[Path]]:
        if self._doc_names is None:
            table: dict[str, list[Path]] = {}
            for docs in self.docs:
                for p in sorted(docs.rglob("*")):
                    if p.is_file():
                        table.setdefault(p.name, []).append(p)
            self._doc_names = table
        return self._doc_names

    @property
    def fork_tools_text(self) -> str:
        if self._fork_tools_text is None:
            parts = []
            for p in sorted((self.root / FORK_TOOLS).rglob("*")):
                if p.is_file():
                    parts.append(p.read_text(encoding="utf-8", errors="replace"))
            self._fork_tools_text = "\n".join(parts)
        return self._fork_tools_text

    # -- resolution

    def full(self, path: str) -> Hit | None:
        """Resolve a path with a slash."""
        p = path.strip()
        while p.startswith("./"):
            p = p[2:]
        p = p.rstrip("/")
        ellipsis = p.startswith(("...", "…"))
        if ellipsis:
            p = p[3:] if p.startswith("...") else p[1:]
            p = p.lstrip("/")
        if not p:
            return None
        if not ellipsis and (p in FORK_DIRS or p.startswith(FORK_PREFIXES)):
            target = self.root / p
            return ("fork", None, target) if target.exists() else None
        if not ellipsis and self.exists_at(self.tag, p):
            return ("tag", p, None)
        parts = p.split("/")
        if (
            not ellipsis
            and len(parts) == 2
            and parts[1].rsplit(".", 1)[-1] not in FILE_EXTS
            and not self.exists_at(self.tag, parts[0])
        ):
            return ("skip", None, None)  # a model repository id
        files = sorted({e for e in self.listing if e.endswith("/" + p)})
        dirs = sorted(
            {
                e[: e.rindex("/" + p + "/") + len(p) + 1]
                for e in self.listing
                if "/" + p + "/" in e
            }
        )
        if len(files) == 1 and not dirs:
            return ("tag", files[0], None)
        if len(dirs) == 1 and not files:
            return ("tag", dirs[0], None)
        if files or dirs:
            holders = (
                f"{len(dirs)} "
                f"{'directory' if len(dirs) == 1 else 'directories'} and "
                f"{len(files)} {'file' if len(files) == 1 else 'files'} hold it"
            )
            return ("ambiguous", holders, None)
        return None

    def bare(self, name: str, last: dict[str, str], dirs: list[Hit]) -> Hit:
        """Resolve a bare file name."""
        if name in self.absent:
            if self.bare_exists(name):
                return ("absent-exists", None, None)
            return ("allow", None, None)
        if name in self.allow or (FORK_TOOLS / name).as_posix() in self.allow:
            return ("allow", None, None)
        tool = self.root / FORK_TOOLS / name
        if tool.is_file():
            return ("fork", None, tool)
        docs = self.doc_names.get(name, [])
        if len(docs) == 1:
            return ("fork", None, docs[0])
        if docs:
            return ("ambiguous", f"{len(docs)} fork documents carry it", None)
        if name in last:
            return ("tag", last[name], None)
        for kind, at, fork in dirs:  # a file beside a path named on the line
            if kind == "tag" and at is not None:
                d = at if self.is_tree(self.tag, at) else at.rsplit("/", 1)[0]
                if "/" in d and self.exists_at(self.tag, f"{d}/{name}"):
                    return ("tag", f"{d}/{name}", None)
            elif (
                kind == "fork"
                and fork is not None
                and fork.is_dir()
                and (fork / name).is_file()
            ):
                return ("fork", None, fork / name)
        holders = self.basenames.get(name, [])
        roots = [h for h in holders if "/" not in h]
        if len(roots) == 1:
            return ("tag", roots[0], None)
        if len(holders) == 1:
            return ("tag", holders[0], None)
        if holders:
            return ("ambiguous", f"{len(holders)} files at the tag carry it", None)
        return ("missing", None, None)

    def bare_exists(self, name: str) -> bool:
        """Whether a bare name exists anywhere: the fork's root, tools and
        documents, or any file at the tag."""
        if (self.root / name).exists() or (self.root / FORK_TOOLS / name).is_file():
            return True
        return bool(self.doc_names.get(name) or self.basenames.get(name))

    def line_count(self, hit: Hit) -> int | None:
        kind, at, fork = hit
        if kind == "fork" and fork is not None:
            if not fork.is_file():
                return None
            text = fork.read_text(encoding="utf-8", errors="replace")
            return len(text.splitlines())
        if kind != "tag" or at is None or not self.is_blob(self.tag, at):
            return None
        lines = self.lines_at(self.tag, at)
        return len(lines) if lines is not None else None

    def env_known(self, name: str) -> bool:
        if name in self.allow or name in self.fork_tools_text:
            return True
        if name not in self._env_ok:
            out = git(self.root, "grep", "-q", "-w", "-F", "-e", name, self.tag)
            if out.returncode not in (0, 1):
                self.git_failed = True
            self._env_ok[name] = out.returncode == 0
        return self._env_ok[name]

    def flag_known(self, flag: str) -> bool:
        if flag in self.allow or flag in self.fork_tools_text:
            return True
        if flag not in self._flag_ok:
            out = git(self.root, "grep", "-q", "-w", "-F", "-e", flag, self.tag)
            if out.returncode not in (0, 1):
                self.git_failed = True
            self._flag_ok[flag] = out.returncode == 0
        return self._flag_ok[flag]


def check_lines(
    text_line: str,
    rel: str,
    lineno: int,
    hit: Hit,
    path: str,
    a: int,
    b: int | None,
    r: Resolver,
    f: Findings,
) -> None:
    """Prove a line or line range lies inside the resolved file."""
    span = f"{path}:{a}" + (f"-{b}" if b is not None else "")
    if b is not None and a > b:
        f.err(rel, lineno, f"lines: {span} starts after it ends")
        return
    n = r.line_count(hit)
    if n is None:
        kind, at, _ = hit
        if kind == "tag" and at is not None:
            f.err(rel, lineno, f"lines: {span} is a directory at {r.tag}")
        else:
            f.err(rel, lineno, f"lines: {span} is not a file in the fork")
        return
    if a <= n:
        f.ok(rel, lineno, "lines", span)
        return
    if f"line:{rel}:{span}" in r.line_allow:
        f.ok(rel, lineno, "lines", f"{span} (allowed historical citation)")
        return
    kind, at, _ = hit
    if kind == "tag" and at is not None:
        for other in TAG_ON_LINE_RE.findall(text_line):
            if other == r.tag or not r.exists_at(other, at):
                continue
            lines = r.lines_at(other, at)
            if lines is not None and a <= len(lines):
                f.ok(rel, lineno, "lines", f"{span} at {other}")
                return
    f.err(rel, lineno, f"lines: {span} is beyond the end ({n} lines) at {r.tag}")


def line_dirs(text: str, fenced: bool, r: Resolver) -> Iterator[Hit]:
    """Every path with a slash that the line resolves at the tag."""
    for span in code_spans(text, fenced):
        for m in PATH_RE.finditer(expand_braces(span.split("::", 1)[0])):
            tok = m.group("path")
            if "/" not in tok or "\\" in tok or "://" in tok:
                continue
            hit = r.full(tok)
            if hit is not None and hit[0] in ("tag", "fork"):
                yield hit


def check_doc(path: Path, root: Path, r: Resolver, f: Findings) -> None:
    rel = path.relative_to(root).as_posix()
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()

    for i, text, _ in scannable(lines):
        for m in ENV_RE.finditer(text):
            if text[m.end() : m.end() + 1] == "_":
                continue  # a family prefix, not a name
            if r.env_known(m.group(0)):
                f.ok(rel, i, "env", m.group(0))
            else:
                f.err(rel, i, f"env: {m.group(0)} not found at {r.tag}")

    last_by_name: dict[str, str] = {}
    last_on_line: tuple[Hit, str] | None = None
    dirs_on_line: list[Hit] = []
    last_lineno = 0
    for i, text, fenced in scannable(lines):
        if i != last_lineno:
            last_on_line = None
            last_lineno = i
            # every directory the line names, before or after a bare name
            dirs_on_line = [
                hit for hit in (line_dirs(text, fenced, r)) if hit is not None
            ]
        for span in code_spans(text, fenced):
            body = expand_braces(span.split("::", 1)[0])
            bare = BARE_LINE_RE.match(body.strip())
            if bare and last_on_line is not None:
                hit, tok = last_on_line
                check_lines(
                    text,
                    rel,
                    i,
                    hit,
                    tok,
                    int(bare.group(1)),
                    int(bare.group(2) or bare.group(1)),
                    r,
                    f,
                )
            head, _, _ = body.partition("git ")
            for m in FLAG_RE.finditer(head):
                if r.flag_known(m.group(0)):
                    f.ok(rel, i, "flags", m.group(0))
                else:
                    f.err(rel, i, f"flag: {m.group(0)} not found at {r.tag}")
            for m in PATH_RE.finditer(body):
                tok = m.group("path")
                if "\\" in tok or "://" in tok or tok.startswith(("-", "#")):
                    continue
                a = int(m.group("a")) if m.group("a") else None
                b = int(m.group("b")) if m.group("b") else None
                key = tok.rstrip("/")
                missing = f"path: {tok} not found at {r.tag} or in the fork"
                if "/" in tok:
                    hit = r.full(tok)
                    if key in r.absent:
                        if hit is None:
                            f.ok(rel, i, "paths", f"{tok} (absent, as cited)")
                        else:
                            f.err(rel, i, f"path: {tok} is cited as absent but exists")
                        continue
                    if hit is None and key not in r.allow:
                        f.err(rel, i, missing)
                        continue
                else:
                    hit = r.bare(tok, last_by_name, dirs_on_line)
                    if hit[0] == "absent-exists":
                        f.err(rel, i, f"path: {tok} is cited as absent but exists")
                        continue
                    if hit[0] == "missing":
                        f.err(rel, i, missing)
                        continue
                if hit is None or hit[0] == "allow":
                    f.ok(rel, i, "paths", f"{tok} (allowed)")
                    last_on_line = None
                    continue
                if hit[0] == "skip":
                    continue
                if hit[0] == "ambiguous":
                    f.advise(rel, i, f"path: {tok} is ambiguous: {hit[1]}")
                    continue
                if hit[1]:
                    last_by_name[hit[1].rsplit("/", 1)[-1]] = hit[1]
                if a is None:
                    f.ok(rel, i, "paths", f"{tok} -> {hit[1] or hit[2]}")
                    last_on_line = (hit, tok)
                    continue
                check_lines(text, rel, i, hit, tok, a, b, r, f)
                last_on_line = (hit, tok)


def load_allow(path: Path) -> tuple[set[str], set[str], set[str]] | None:
    """The allow file: a token per line (comments with `#`); a token
    written `!path` is a citation of absence and must not exist. A token
    written `line:source:path:line` is an exact historical-line exemption."""
    if not path.is_file():
        return None
    tokens: set[str] = set()
    absent: set[str] = set()
    line_allow: set[str] = set()
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            token = line.split()[0]
            if token.startswith("!"):
                absent.add(token[1:].rstrip("/"))
            elif token.startswith("line:"):
                line_allow.add(token)
            else:
                tokens.add(token)
    return tokens, absent, line_allow


def default_tag(root: Path) -> str | None:
    out = git(
        root, "describe", "--tags", "--abbrev=0", "--match", "v[0-9]*", "--always"
    )
    if out.returncode != 0 or not out.stdout.strip().startswith("v"):
        return None
    return out.stdout.strip()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", type=Path, default=None)
    ap.add_argument("--tag", default=None)
    ap.add_argument("--docs", type=Path, default=None)
    ap.add_argument("--allow", type=Path, default=None)
    ap.add_argument("-v", "--verbose", action="store_true")
    args = ap.parse_args()

    root = (args.root or Path(__file__).resolve().parents[2]).resolve()
    if args.docs:
        docs_dirs = [args.docs.resolve()]
    else:
        docs_dirs = [(root / DEFAULT_DOCS).resolve()]
        results = (root / DEFAULT_RESULTS).resolve()
        if results.is_dir():
            docs_dirs.append(results)
    docs = docs_dirs[0]
    allow_path = (args.allow or root / DEFAULT_ALLOW).resolve()
    if not (root / ".git").exists():
        print(f"check_citations: {root} is not a git repository; nothing ran")
        return 2
    tag = args.tag or default_tag(root)
    if not tag:
        print("check_citations: no release tag found (git describe); nothing ran")
        return 2
    if not docs.is_dir():
        print(f"check_citations: no docs directory at {docs}; nothing ran")
        return 2
    loaded = load_allow(allow_path)
    if loaded is None:
        print(f"check_citations: allow file unreadable: {allow_path}; nothing ran")
        return 2
    allow, absent, line_allow = loaded
    docs_files = sorted(p for d in docs_dirs for p in d.rglob("*.md"))
    if not docs_files:
        print(f"check_citations: no documents under {docs}; nothing ran")
        return 2

    r = Resolver(root, tag, docs_dirs, allow, absent, line_allow)
    f = Findings(args.verbose)
    for p in docs_files:
        check_doc(p, root, r, f)
    if r.git_failed:
        print("check_citations: a git command failed; a check did not run")
        return 2

    for a in f.advisories:
        print(f"ADVISORY {a}")
    for e in f.errors:
        print(f"ERROR {e}")
    c = f.counts
    print(
        f"check_citations: {len(f.errors)} error(s), "
        f"{len(f.advisories)} advisory(ies), {sum(c.values())} citations checked "
        f"(paths {c['paths']}, lines {c['lines']}, env {c['env']}, "
        f"flags {c['flags']}) across {len(docs_files)} document(s), base {tag}"
    )
    return 1 if f.errors else 0


if __name__ == "__main__":
    sys.exit(main())
