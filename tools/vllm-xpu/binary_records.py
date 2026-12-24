# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project

"""Emit bounded records and batch input for the legacy sweep.

Binary evidence can contain a multi-megabyte record with no newline, and JSON
requests and prompts can be single text lines of similar size.  The sweep's
awk scanner is line-oriented, so feed it bounded records instead of letting it
build a word array for the whole file.  Non-printable bytes become separators;
ASCII names therefore remain whole names, and a 256-byte overlap keeps a name
crossing a record boundary visible to the next record.

The batch mode reads a NUL-separated path list on stdin and writes framed
records for all files to stdout.  A header starts with H; every content line
starts with C.  This lets one awk process scan a whole scope without changing
its matching rules.  Staged input is read as raw index blobs through one
`git cat-file --batch` process, never through checkout filters.
"""

import io
import os
import subprocess
import sys
from collections.abc import Iterator
from typing import BinaryIO

import regex as re

CHUNK = 4096
OVERLAP = 256
MAX_LINE = 65536
FORK_PATHS = ("docs/xpu", "tools/vllm-xpu", "results", "patches")
_PRINTABLE = bytes.maketrans(
    bytes(range(256)),
    bytes(byte if byte == 10 or 32 <= byte <= 126 else 32 for byte in range(256)),
)
_TOKEN_PREFILTER = re.compile(
    rb"(?:^|[^a-z0-9])(?:"
    + b"|".join(
        (
            b"a" + b"rc",
            b"gaud" + b"i",
            b"ie" + b"xp",
            b"ie" + b"xp" + b"erimental",
            b"radian" + b"ce",
            b"tc" + b"cl",
            b"tc" + b"cl" + b"aviger",
            b"w" + b"14",
            b"lmc" + b"int",
            b"flash" + b"next",
            b"ple" + b"fix",
        )
    )
    + rb")(?:[^a-z0-9]|$)",
    re.IGNORECASE | re.MULTILINE,
)
# The remaining compounds are not whole tokens after awk splits on punctuation.
_COMPOUND_PREFILTER = re.compile(
    rb"(?:^| )(?:" + b"|".join((b"esimd" + b"_fa", b"flash" + b"-next")) + rb")(?: |$)",
    re.IGNORECASE | re.MULTILINE,
)
_LEG_PREFILTER = re.compile(
    rb"(^|[^a-z0-9])[rp][0-9][0-9][0-9]?[a-z]?([^a-z0-9]|$)",
    re.IGNORECASE | re.MULTILINE,
)


def records(stream: BinaryIO) -> Iterator[bytes]:
    """Yield overlapping records without holding the whole input in memory."""
    carry = b""
    while True:
        block = stream.read(CHUNK)
        if not block:
            return
        record = carry + block
        yield record
        carry = record[-OVERLAP:]


def _path_list() -> list[bytes]:
    data = sys.stdin.buffer.read()
    paths = data.split(b"\0")
    if paths and paths[-1] == b"":
        paths.pop()
    if any(not path for path in paths):
        raise ValueError("the batch path list contains an empty path")
    return paths


def _encode_path(path: bytes) -> bytes:
    return path.replace(b"\\", b"\\\\").replace(b"\n", b"\\n").replace(b"\r", b"\\r")


def _text_lines(data: bytes) -> Iterator[bytes]:
    if not data:
        return
    lines = data.split(b"\n")
    if data.endswith(b"\n"):
        lines.pop()
    yield from lines


def _bounded(data: bytes) -> bool:
    if b"\0" in data:
        return True
    return max((len(line) for line in data.split(b"\n")), default=0) > MAX_LINE


def _candidate(line: bytes) -> bool:
    return bool(
        _TOKEN_PREFILTER.search(line)
        or _COMPOUND_PREFILTER.search(line)
        or _LEG_PREFILTER.search(line)
    )


def _bounded_lines(data: bytes) -> Iterator[bytes]:
    for record in records(io.BytesIO(data)):
        # The old reader appended a newline after each chunk.  Preserve every
        # physical line, including an empty line after a trailing newline.
        yield from record.translate(_PRINTABLE).split(b"\n")


def _emit_lines(
    out: BinaryIO,
    lines: Iterator[bytes],
    optimize: bool,
    exceptions: list[tuple[re.Pattern[bytes], re.Pattern[bytes]]],
) -> None:
    for ln, line in enumerate(lines, 1):
        if (
            optimize
            and not _candidate(line)
            and not any(rule[1].search(line) for rule in exceptions)
        ):
            continue
        out.write(b"C" + str(ln).encode("ascii") + b":" + line + b"\n")


def _read_worktree(path: bytes) -> bytes:
    with open(path, "rb") as stream:
        return stream.read()


def _index_oids(paths: list[bytes]) -> dict[bytes, bytes]:
    result = subprocess.run(
        ["git", "ls-files", "-s", "-z", "--", *FORK_PATHS],
        capture_output=True,
        check=False,
    )
    if result.returncode:
        detail = result.stderr.decode("utf-8", "replace").strip()
        raise RuntimeError(f"git ls-files failed: {detail}")
    wanted = set(paths)
    found: dict[bytes, bytes] = {}
    for entry in result.stdout.split(b"\0"):
        if not entry:
            continue
        metadata, path = entry.split(b"\t", 1)
        _mode, oid, stage = metadata.split(b" ", 2)
        if path not in wanted:
            continue
        if stage != b"0" or path in found:
            raise RuntimeError(
                f"cannot read an unmerged index path: {os.fsdecode(path)}"
            )
        found[path] = oid
    missing = wanted - found.keys()
    if missing:
        path = min(missing)
        raise RuntimeError(f"path is absent from the index: {os.fsdecode(path)}")
    return found


def _staged_blobs(paths: list[bytes]) -> Iterator[tuple[bytes, bytes]]:
    oids = _index_oids(paths)
    proc = subprocess.Popen(
        ["git", "cat-file", "--batch"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    try:
        for path in paths:
            proc.stdin.write(oids[path] + b"\n")
            proc.stdin.flush()
            header = proc.stdout.readline()
            parts = header.split()
            if len(parts) != 3 or parts[1] != b"blob":
                raise RuntimeError(f"cannot read index blob for {os.fsdecode(path)}")
            size = int(parts[2])
            data = proc.stdout.read(size)
            if len(data) != size or proc.stdout.read(1) != b"\n":
                raise RuntimeError(f"truncated index blob for {os.fsdecode(path)}")
            yield path, data
    except Exception:
        proc.kill()
        proc.wait()
        raise
    else:
        proc.stdin.close()
        rc = proc.wait()
        if rc:
            detail = proc.stderr.read().decode("utf-8", "replace").strip()
            raise RuntimeError(f"git cat-file failed: {detail}")


def _allow_rules() -> tuple[bool, list[tuple[re.Pattern[bytes], re.Pattern[bytes]]]]:
    """Return whether filtering is safe and the line exceptions to retain."""
    exceptions: list[tuple[re.Pattern[bytes], re.Pattern[bytes]]] = []
    optimize = True
    with open("tools/vllm-xpu/legacy_sweep.allow", "rb") as stream:
        for raw in stream:
            line = raw.rstrip(b"\r")
            if b"\t" in line:
                fields = line.split(b"\t")
                if len(fields) < 3:
                    return False, []
                try:
                    exceptions.append((re.compile(fields[0]), re.compile(fields[1])))
                except re.error:
                    # Let awk handle a rule Python cannot express; emit all lines.
                    return False, []
                continue
            line = re.sub(rb"#.*$", b"", line).strip()
            if line and not (
                _TOKEN_PREFILTER.search(line)
                or _COMPOUND_PREFILTER.search(line)
                or _LEG_PREFILTER.search(line)
            ):
                return False, []
    return optimize, exceptions


def _batch(mode: str) -> None:
    paths = _path_list()
    if mode == "staged":
        blobs = _staged_blobs(paths)
    else:
        blobs = ((path, _read_worktree(path)) for path in paths)
    optimize, exceptions = _allow_rules()
    out = sys.stdout.buffer
    for path, data in blobs:
        normalized = data.replace(b"\r", b"") if mode == "worktree" else data
        out.write(b"H" + _encode_path(path) + b"\n")
        file_exceptions = [rule for rule in exceptions if rule[0].search(path)]
        if optimize and not _candidate(normalized) and not file_exceptions:
            # No token, compound, or leg code can occur after phrase removal:
            # every allowed phrase is itself covered by the prefilter.
            continue
        bounded = _bounded(data)
        if bounded:
            _emit_lines(out, _bounded_lines(normalized), optimize, file_exceptions)
        else:
            _emit_lines(out, _text_lines(normalized), optimize, file_exceptions)


def main() -> int:
    """Run the stdin reader or the framed whole-scope batch reader."""
    args = sys.argv[1:]
    if not args:
        for record in records(sys.stdin.buffer):
            sys.stdout.buffer.write(record.translate(_PRINTABLE))
            sys.stdout.buffer.write(b"\n")
        return 0
    if len(args) == 2 and args[0] == "--batch" and args[1] in {"worktree", "staged"}:
        try:
            _batch(args[1])
        except (OSError, RuntimeError, ValueError) as exc:
            print(f"legacy_sweep: {exc}", file=sys.stderr)
            return 2
        return 0
    print("usage: binary_records.py [--batch worktree|staged]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
