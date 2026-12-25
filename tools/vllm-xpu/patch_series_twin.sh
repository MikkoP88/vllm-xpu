#!/bin/bash
# tools/vllm-xpu/patch_series_twin.sh -- whole-runner twin of patch_series.sh.
#
# Runs the real script (a byte-identical copy of it) end to end over scratch
# repositories, so every proof the verify gate makes is exercised in its
# passing state and broken once, and the gate's exit status is checked each
# time. Scratch repositories live in a temporary directory and are removed
# on exit; nothing here touches this repository's history or its worktrees.
#
#   tools/vllm-xpu/patch_series_twin.sh [--script <path>]
#
# --script points the twin at other bytes (the pre-fix script, for the proof
# that the twin itself sees the defect); the default is the repository's own
# tools/vllm-xpu/patch_series.sh.
#
# Arms (each on a fresh scratch repository with the copied script):
#   POS_TWO_TAGS   a two-tag series commit and a fork commit: VERIFY OK
#   POS_SLASH_TAG  a `[CI/Build]` subject: VERIFY OK
#   POS_EMPTY      no commit on the base tag: VERIFY OK
#   POS_GEN        `gen` then `verify`: the series is reproducible
#   NEG_STALE      a stale patches/ directory: FAIL reproducible
#   NEG_SUBJECT    an untagged series subject: FAIL subject, exit 1
#   NEG_COLON      a `Docs:` subject: FAIL subject, exit 1
#   NEG_MIXED      a commit touching a product and a fork path: FAIL mixed
#   POS_MIXED_KNOWN a mixed commit whose full sha the scratch allow file
#                     pins: VERIFY OK, the known line printed, never silent
#   POS_ALLOW_INERT an allow file naming a pure product commit's sha:
#                     inert, the ordinary no-mixed line, no known line
#   NEG_MERGE      a merge commit in the range: FAIL history
#   USAGE, BADTAG, BADCMD   exit 2 with the usage line
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of a
# green run is deterministic (fixed commit dates, no path printed, and the
# one sha the known-exception arm prints is fixed by those same dates), so
# two runs are compared byte for byte before the script or this twin is
# committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/patch_series.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
[ -f "$SCRIPT" ] || {
  echo "SCRIPT: FAIL -- $SCRIPT not found"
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
ok=0
bad=0

mk_repo() {  # a scratch repository at $WORK/repo: base commit, base tag, the copied script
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
  git -C "$R" tag "$TAG"
  cp "$SCRIPT" "$R/tools/vllm-xpu/patch_series.sh"
  cmp -s "$SCRIPT" "$R/tools/vllm-xpu/patch_series.sh" || {
    echo "SCRIPT: FAIL -- the copied script differs from $SCRIPT"
    exit 2
  }
}

commit() {  # commit <subject> <path>...: appends a line to each path and commits them
  local s="$1" f
  shift
  for f in "$@"; do
    mkdir -p "$R/$(dirname "$f")"
    echo x >>"$R/$f"
  done
  git -C "$R" add -- "$@"
  git -C "$R" commit -q -m "$s"
}

show_out() {  # the captured output, indented, under a failing arm's verdict line
  local l
  while IFS= read -r l; do
    echo "    | $l"
  done <<<"$OUT"
}

run() {  # run <args...>: the copied script's output in $OUT, its status in $RC
  OUT=$(bash "$R/tools/vllm-xpu/patch_series.sh" "$@" 2>&1)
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
commit "[Perf][XPU] Twin series commit" vllm/version.py
commit "[Docs][XPU-Fork] Twin fork commit" docs/xpu/README.md
run verify "$TAG"
expect POS_TWO_TAGS 0 \
  "ok   history: linear, 2 commit(s) on $TAG" \
  "ok   commits: no mixed commit, every series subject tagged" \
  "skip reproducible: no patches/ directory" \
  "ok   applicable: series applies on $TAG and reproduces HEAD on product paths" \
  "patch_series.sh: VERIFY OK ($TAG..HEAD)" \
  "!FAIL"

mk_repo
commit "[CI/Build] Twin series commit" vllm/version.py
run verify "$TAG"
expect POS_SLASH_TAG 0 \
  "ok   commits: no mixed commit, every series subject tagged" \
  "patch_series.sh: VERIFY OK ($TAG..HEAD)" \
  "!FAIL"

mk_repo
run verify "$TAG"
expect POS_EMPTY 0 \
  "ok   history: linear, 0 commit(s) on $TAG" \
  "ok   commits: no mixed commit, every series subject tagged" \
  "skip reproducible: no patches/ directory" \
  "ok   applicable: empty series (no product commits on $TAG)" \
  "patch_series.sh: VERIFY OK ($TAG..HEAD)" \
  "!FAIL"

mk_repo
commit "[Perf][XPU] Twin series commit" vllm/version.py
run gen "$TAG"
expect POS_GEN 0 "patch_series.sh: 1 patch(es) -> patches/ (base $TAG)"
run verify "$TAG"
expect POS_GEN_VERIFY 0 \
  "ok   reproducible: patches/ matches a fresh generation" \
  "patch_series.sh: VERIFY OK ($TAG..HEAD)" \
  "!FAIL"

# NEG_STALE continues on the repository POS_GEN just generated: the series
# is edited after generation, so the directory no longer matches a fresh one.
echo stale >>"$R"/patches/0001-*.patch
run verify "$TAG"
expect NEG_STALE 1 \
  "FAIL reproducible: patches/ is stale; regenerate it" \
  "!ok   reproducible:" \
  "patch_series.sh: VERIFY FAILED ($TAG..HEAD)"

mk_repo
commit "Twin series commit" vllm/version.py
commit "[Docs][XPU-Fork] Twin fork commit" docs/xpu/README.md
run verify "$TAG"
expect NEG_SUBJECT 1 \
  "ok   history: linear, 2 commit(s) on $TAG" \
  "FAIL subject:" \
  "'Twin series commit' lacks a bracketed tag" \
  "!ok   commits:" \
  "ok   applicable: series applies on $TAG and reproduces HEAD on product paths" \
  "patch_series.sh: VERIFY FAILED ($TAG..HEAD)"

mk_repo
commit "Docs: twin series commit" vllm/version.py
run verify "$TAG"
expect NEG_COLON 1 \
  "FAIL subject:" \
  "'Docs: twin series commit' lacks a bracketed tag" \
  "patch_series.sh: VERIFY FAILED ($TAG..HEAD)"

mk_repo
commit "[Perf][XPU] Twin mixed commit" vllm/version.py docs/xpu/README.md
run verify "$TAG"
expect NEG_MIXED 1 \
  "FAIL mixed:" \
  "Twin mixed commit" \
  "!ok   commits:" \
  "!FAIL subject:" \
  "patch_series.sh: VERIFY FAILED ($TAG..HEAD)"

# The one mixed commit the rule allows, pinned by its full sha in the
# scratch repository's own allow file: the verify passes, the known line
# names it (never silent), and the summary line carries the count. The
# scratch sha is fixed by the fixed dates and content, so two green runs
# print the same bytes.
mk_repo
commit "[Perf][XPU] Twin mixed commit" vllm/version.py docs/xpu/README.md
git -C "$R" rev-parse HEAD >"$R/tools/vllm-xpu/patch_series.allow"
run verify "$TAG"
expect POS_MIXED_KNOWN 0 \
  "known mixed:" \
  "Twin mixed commit" \
  "ok   commits: no unallowed mixed commit (1 known), every series subject tagged" \
  "patch_series.sh: VERIFY OK ($TAG..HEAD)" \
  "!FAIL"

# The allow file naming a sha the mixed rule never caught: inert. No known
# line, the ordinary no-mixed summary, byte for byte the pre-allow form.
mk_repo
commit "[Perf][XPU] Twin series commit" vllm/version.py
git -C "$R" rev-parse HEAD >"$R/tools/vllm-xpu/patch_series.allow"
run verify "$TAG"
expect POS_ALLOW_INERT 0 \
  "ok   commits: no mixed commit, every series subject tagged" \
  "patch_series.sh: VERIFY OK ($TAG..HEAD)" \
  "!known mixed:"

mk_repo
commit "[Perf][XPU] Twin trunk commit" vllm/version.py
git -C "$R" checkout -q -b side "refs/tags/$TAG"
commit "[Perf][XPU] Twin side commit" vllm/side.py
git -C "$R" checkout -q trunk
git -C "$R" merge -q --no-ff -m "Merge side" side
run verify "$TAG"
expect NEG_MERGE 1 \
  "FAIL history: 1 merge commit(s) in $TAG..HEAD; keep the series linear" \
  "patch_series.sh: VERIFY FAILED ($TAG..HEAD)"

mk_repo
run
expect USAGE 2 "usage: patch_series.sh gen|verify <base-tag>"

mk_repo
run verify v9.9.9
expect BADTAG 2 "patch_series.sh: tag v9.9.9 not found"

mk_repo
run frobnicate "$TAG"
expect BADCMD 2 "patch_series.sh: unknown command 'frobnicate' (gen|verify)"

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
