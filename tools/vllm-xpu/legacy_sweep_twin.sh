#!/bin/bash
# tools/vllm-xpu/legacy_sweep_twin.sh -- whole-runner twin of legacy_sweep.sh.
#
# Runs the real sweep (a byte-identical copy of it, with its allow file) end
# to end over scratch repositories, so both scopes it reads are exercised
# clean and with a hit, and its exit status is checked each time. The
# predecessor names the negative arms plant are built at run time from
# fragments, so this file carries none of them: in the repository the sweep
# runs over this twin as over any other tracked fork file. Scratch
# repositories live in a temporary directory and are removed on exit; nothing
# here touches this repository's files or index.
#
#   tools/vllm-xpu/legacy_sweep_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one proof removed,
# to show that the twin sees the defect); the default is the repository's own
# tools/vllm-xpu/legacy_sweep.sh. The allow file is always the repository's.
#
# Arms (each on a fresh scratch repository with the copied sweep):
#   POS_CLEAN        a fork document and a line added to an upstream file,
#                    no name to find: clean
#   POS_PHRASE       the hardware's name on a line, a phrase the allow file
#                    removes: clean
#   POS_RECORDING    a name inside a provenance site: clean
#   POS_LINE_ALLOW   a line exception in the allow file: one ALLOWED line,
#                    clean
#   POS_BINARY       a clean NUL-containing binary file: clean
#   NEG_BINARY       a predecessor name in a binary file: exit 1
#   NEG_BINARY_BOUNDARY a name crossing a binary record boundary: exit 1
#   NEG_LONG_RECORD  a name in a single oversized text line: exit 1
#   NEG_FORK         a predecessor name in a tracked fork document: exit 1
#   NEG_UNTRACKED    the name in an untracked fork file: exit 1
#   NEG_STAGED_ONLY  the name only in the staged copy of a file: a staged
#                    hit alone
#   NEG_SERIES       the name on a line added to an upstream file: exit 1
#   NEG_COMPOUND     a compound predecessor name: exit 1
#   NEG_D27_NAME     the predecessor's reference model as a whole name (D-27): exit 1
#   NEG_D27_PLE      its derivative suffix as a whole name (D-27): exit 1
#   NEG_D27_COMPOUND its hyphenated name as a compound (D-27): exit 1
#   NEG_LEGCODE      a predecessor leg code: exit 1
#   NO_TAG           no release tag reachable from HEAD: exit 2
#   NO_ALLOW         the allow file missing: exit 2
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of a
# green run is deterministic (no path outside the scratch repository and no
# hash is printed), so two runs are compared byte for byte before the sweep
# or this twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/legacy_sweep.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
ALLOW=tools/vllm-xpu/legacy_sweep.allow
[ -f "$SCRIPT" ] && [ -f "$ALLOW" ] || {
  echo "SCRIPT: FAIL -- $SCRIPT or $ALLOW not found"
  exit 2
}
TAG=v0.0.0-twin
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
# A scratch identity and fixed dates: the commits of every run are the same
# bytes, so the shas never differ between two runs.
export GIT_AUTHOR_NAME="Twin Runner" GIT_AUTHOR_EMAIL="twin@example.invalid"
export GIT_COMMITTER_NAME="Twin Runner" GIT_COMMITTER_EMAIL="twin@example.invalid"
export GIT_AUTHOR_DATE="2026-01-01T00:00:00Z" GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"
# Built from fragments so that no token of the sweep matches this file.
NAME=rad
NAME="${NAME}iance"   # a token of the sweep's list
HOSTIMG=w
HOSTIMG="${HOSTIMG}14"   # another token of the list
COMPOUND=esimd_
COMPOUND="${COMPOUND}fa"   # a compound of the list
D27NAME=flash
D27NAME="${D27NAME}next"   # the reference model's name (D-27), a token of the list
D27PLE=ple
D27PLE="${D27PLE}fix"      # its derivative suffix, a token of the list
D27COMPOUND=flash-
D27COMPOUND="${D27COMPOUND}next"   # its hyphenated name, a compound of the list
LEG=r
LEG="${LEG}417"   # a leg-code shape
ok=0
bad=0

mk_repo() {  # mk_repo [notag]: a scratch repository at $WORK/repo with the copied sweep and its allow file
  R="$WORK/repo"
  rm -rf "$R"
  mkdir -p "$R/vllm" "$R/docs" "$R/tools/vllm-xpu"
  git init -q -b trunk "$R"
  git -C "$R" config core.autocrlf false
  git -C "$R" config commit.gpgsign false
  git -C "$R" config tag.gpgsign false
  echo 'VERSION = "0.0.0"' >"$R/vllm/version.py"
  echo '# docs' >"$R/docs/index.md"
  git -C "$R" add vllm/version.py docs/index.md
  git -C "$R" commit -q -m "Base"
  [ "${1:-}" = notag ] || git -C "$R" tag "$TAG"
  cp "$SCRIPT" "$R/tools/vllm-xpu/legacy_sweep.sh"
  cp "$ALLOW" "$R/tools/vllm-xpu/legacy_sweep.allow"
  cp tools/vllm-xpu/binary_records.py "$R/tools/vllm-xpu/binary_records.py"
  if ! cmp -s "$SCRIPT" "$R/tools/vllm-xpu/legacy_sweep.sh" ||
    ! cmp -s "$ALLOW" "$R/tools/vllm-xpu/legacy_sweep.allow" ||
    ! cmp -s tools/vllm-xpu/binary_records.py "$R/tools/vllm-xpu/binary_records.py"; then
    echo "SCRIPT: FAIL -- the copied sweep, allow file, or binary reader differs from the repository's"
    exit 2
  fi
}

commit_doc() {  # commit_doc <line>...: the fork document, committed on top of the base
  mkdir -p "$R/docs/xpu"
  printf '%s\n' "$@" >"$R/docs/xpu/README.md"
  git -C "$R" add docs/xpu/README.md
  git -C "$R" commit -q -m "Twin fork commit"
}

series_line() {  # series_line <line>: a line added to an upstream file, uncommitted (the series scope reads the diff)
  echo "$1" >>"$R/vllm/version.py"
}

show_out() {  # the captured output, indented, under a failing arm's verdict line
  local l
  while IFS= read -r l; do
    echo "    | $l"
  done <<<"$OUT"
}

run() {  # run: the copied sweep's output in $OUT, its status in $RC (run from inside the scratch repository)
  OUT=$(cd "$R" && bash tools/vllm-xpu/legacy_sweep.sh 2>&1)
  RC=$?
}

expect() {  # expect <label> <status> <line>...: the status matches; each fixed line is in $OUT; a line that starts with `!` is not
  local label="$1" want="$2" line miss=0
  shift 2
  if [ "$RC" != "$want" ]; then
    echo "$label: FAIL -- exit $RC, expected $want"
    show_out
    bad=$((bad + 1))
    return
  fi
  for line in "$@"; do
    if [ "${line#!}" != "$line" ]; then
      line="${line#!}"
      if grep -qF -- "$line" <<<"$OUT"; then
        echo "$label: FAIL -- output must not contain: $line"
        miss=1
      fi
    elif ! grep -qF -- "$line" <<<"$OUT"; then
      echo "$label: FAIL -- output lacks: $line"
      show_out
      miss=1
    fi
  done
  if [ "$miss" -eq 0 ]; then
    echo "$label: _OK"
    ok=$((ok + 1))
  else
    bad=$((bad + 1))
  fi
}

mk_repo
commit_doc "A fork document with no name to find."
series_line "# a twin series line"
run
expect POS_CLEAN 0 \
  "legacy_sweep: series scope clean (lines added to upstream files since $TAG)" \
  "legacy_sweep: fork scope clean (worktree; provenance sites excluded)" \
  "legacy_sweep: fork scope clean (staged; provenance sites excluded)" \
  "legacy_sweep: clean (series + fork worktree + fork staged; base $TAG)." \
  "!leg code" "!ALLOWED"

# POS_PHRASE: the hardware's own name carries a token of the list inside a
# phrase; the allow file removes the phrase before the test.
mk_repo
commit_doc "Serving the target models on two Intel Arc Pro B70 cards."
run
expect POS_PHRASE 0 \
  "legacy_sweep: clean (series + fork worktree + fork staged; base $TAG)." \
  "!B70:" "!b70"

# POS_RECORDING: the registry directory records provenance on purpose.
mk_repo
mkdir -p "$R/docs/xpu/registry"
printf 'imported from %s\n' "$NAME" >"$R/docs/xpu/registry/twin.md"
run
expect POS_RECORDING 0 \
  "legacy_sweep: fork scope clean (worktree; provenance sites excluded)" \
  "legacy_sweep: clean (series + fork worktree + fork staged; base $TAG)." \
  "!$NAME"

# POS_LINE_ALLOW: a line exception, one path, one line pattern, one reason.
# The pattern spells the name as a bracket expression: the allow file is a
# swept fork file itself, so an exception that spelled the name out would be
# a hit in the allow file (the first run of this arm was exactly that).
mk_repo
printf 'docs/xpu/README\\.md\trad[i]ance\ttwin fixture reason\n' >>"$R/tools/vllm-xpu/legacy_sweep.allow"
commit_doc "imported from $NAME"
run
expect POS_LINE_ALLOW 0 \
  "ALLOWED docs/xpu/README.md:1: twin fixture reason" \
  "legacy_sweep: fork scope clean (worktree; provenance sites excluded)" \
  "legacy_sweep: clean (series + fork worktree + fork staged; base $TAG)." \
  "!hit(s)"

# POS_ALLOWED_NO_CANDIDATE: an allow exception can name a line with no token;
# the informational ALLOWED record is still printed.
mk_repo
printf 'docs/xpu/README\\.md\tordinary\ttwin fixture reason\n' >>"$R/tools/vllm-xpu/legacy_sweep.allow"
commit_doc "ordinary line"
run
expect POS_ALLOWED_NO_CANDIDATE 0 \
  "ALLOWED docs/xpu/README.md:1: twin fixture reason" \
  "legacy_sweep: clean (series + fork worktree + fork staged; base $TAG)."

# POS_BINARY: a NUL-containing file without a name stays clean.
mk_repo
mkdir -p "$R/results/binary"
printf 'prefix\000suffix\n' >"$R/results/binary/clean.bin"
run
expect POS_BINARY 0 \
  "legacy_sweep: clean (series + fork worktree + fork staged; base $TAG)." \
  "!results/binary/clean.bin:"

# NEG_BINARY: the same name in a binary file is found in both scopes.
mk_repo
mkdir -p "$R/results/binary"
printf 'prefix\000%s\000suffix\n' "$NAME" >"$R/results/binary/hit.bin"
git -C "$R" add results/binary/hit.bin
run
expect NEG_BINARY 1 \
  "results/binary/hit.bin:" \
  "$NAME" \
  "legacy_sweep: 2 hit(s) -- rename, or record provenance in the registry; do not push."

# NEG_BINARY_BOUNDARY: the name starts four bytes before the first 4096-byte
# record boundary; the overlap must carry all of it into the next record.
mk_repo
mkdir -p "$R/results/binary"
dd if=/dev/zero of="$R/results/binary/boundary.bin" bs=4096 count=1 2>/dev/null
printf '%s' "$NAME" | dd of="$R/results/binary/boundary.bin" bs=1 seek=4092 conv=notrunc 2>/dev/null
run
expect NEG_BINARY_BOUNDARY 1 \
  "results/binary/boundary.bin:" \
  "$NAME" \
  "legacy_sweep: 1 hit(s) -- rename, or record provenance in the registry; do not push."

# NEG_LONG_RECORD: a printable 70,000-byte line takes the same bounded path.
mk_repo
mkdir -p "$R/results/binary"
printf '%70000s' '' | tr ' ' x >"$R/results/binary/long.txt"
printf ' %s ' "$NAME" | dd of="$R/results/binary/long.txt" bs=1 seek=65532 conv=notrunc 2>/dev/null
run
expect NEG_LONG_RECORD 1 \
  "results/binary/long.txt:" \
  "$NAME" \
  "legacy_sweep: 1 hit(s) -- rename, or record provenance in the registry; do not push."

mk_repo
commit_doc "imported from $NAME"
run
expect NEG_FORK 1 \
  "legacy_sweep: series scope clean (lines added to upstream files since $TAG)" \
  "legacy_sweep: fork scope (worktree):" \
  "docs/xpu/README.md:1: $NAME" \
  "legacy_sweep: fork scope (staged):" \
  "legacy_sweep: 2 hit(s) -- rename, or record provenance in the registry; do not push."

mk_repo
commit_doc "A fork document with no name to find."
printf 'imported from %s\n' "$NAME" >"$R/docs/xpu/notes.md"
run
expect NEG_UNTRACKED 1 \
  "legacy_sweep: fork scope (worktree):" \
  "docs/xpu/notes.md:1: $NAME" \
  "!legacy_sweep: fork scope (staged):" \
  "legacy_sweep: 1 hit(s) -- rename, or record provenance in the registry; do not push."

# NEG_STAGED_ONLY: the name is staged, then the working-tree copy is cleaned,
# so only the index still carries it -- the pushable truth at commit time.
mk_repo
commit_doc "A fork document with no name to find."
printf 'imported from %s\n' "$NAME" >"$R/docs/xpu/notes.md"
git -C "$R" add docs/xpu/notes.md
echo "clean again" >"$R/docs/xpu/notes.md"
run
expect NEG_STAGED_ONLY 1 \
  "!legacy_sweep: fork scope (worktree):" \
  "legacy_sweep: fork scope (staged):" \
  "docs/xpu/notes.md:1: $NAME" \
  "legacy_sweep: 1 hit(s) -- rename, or record provenance in the registry; do not push."

# NEG_SERIES: the name on a line the fork adds to an upstream file (the
# second line of the file: the base commit holds the first).
mk_repo
commit_doc "A fork document with no name to find."
series_line "# twin line $HOSTIMG"
run
expect NEG_SERIES 1 \
  "legacy_sweep: series scope (lines added to upstream files since $TAG):" \
  "vllm/version.py:2: $HOSTIMG" \
  "legacy_sweep: fork scope clean (worktree; provenance sites excluded)" \
  "legacy_sweep: 1 hit(s) -- rename, or record provenance in the registry; do not push."

mk_repo
commit_doc "ported from $COMPOUND"
run
expect NEG_COMPOUND 1 \
  "docs/xpu/README.md:1: $COMPOUND" \
  "legacy_sweep: 2 hit(s) -- rename, or record provenance in the registry; do not push."

# NEG_D27_NAME / NEG_D27_PLE / NEG_D27_COMPOUND: the reference model's names
# (D-27) hit as a token, a token, and a compound.
mk_repo
commit_doc "served from $D27NAME"
run
expect NEG_D27_NAME 1 \
  "docs/xpu/README.md:1: $D27NAME" \
  "legacy_sweep: 2 hit(s) -- rename, or record provenance in the registry; do not push."

mk_repo
commit_doc "the $D27PLE recipe"
run
expect NEG_D27_PLE 1 \
  "docs/xpu/README.md:1: $D27PLE" \
  "legacy_sweep: 2 hit(s) -- rename, or record provenance in the registry; do not push."

mk_repo
commit_doc "the $D27COMPOUND lane"
run
expect NEG_D27_COMPOUND 1 \
  "docs/xpu/README.md:1: $D27COMPOUND" \
  "legacy_sweep: 2 hit(s) -- rename, or record provenance in the registry; do not push."

mk_repo
commit_doc "the leg $LEG banked"
run
expect NEG_LEGCODE 1 \
  "docs/xpu/README.md:1: leg code $LEG" \
  "legacy_sweep: 2 hit(s) -- rename, or record provenance in the registry; do not push."

mk_repo notag
run
expect NO_TAG 2 "legacy_sweep: no upstream release tag reachable from HEAD; fetch them first"

mk_repo
rm "$R/tools/vllm-xpu/legacy_sweep.allow"
run
expect NO_ALLOW 2 "legacy_sweep: tools/vllm-xpu/legacy_sweep.allow missing"

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
