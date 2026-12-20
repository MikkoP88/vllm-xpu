#!/bin/bash
# tools/vllm-xpu/leak_sweep_twin.sh -- whole-runner twin of leak_sweep.sh.
#
# Runs the real sweep (a byte-identical copy of it, with its allow file) end
# to end over scratch repositories, so every pass it makes is exercised clean
# and with a hit, and its exit status is checked each time. The probe values
# are built at run time from fragments, so this file carries none of the
# patterns the sweep matches: in the repository the sweep runs over this
# twin as over any other tracked fork file. Scratch repositories live in a
# temporary directory and are removed on exit; nothing here touches this
# repository's files or index.
#
#   tools/vllm-xpu/leak_sweep_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one proof removed,
# to show that the twin sees the defect); the default is the repository's own
# tools/vllm-xpu/leak_sweep.sh. The allow file is always the repository's.
#
# Arms (each on a fresh scratch repository with the copied sweep):
#   POS_CLEAN        a committed fork document, nothing to find: clean
#   NEG_UNTRACKED    a private address in an untracked file: one untracked hit
#   NEG_TRACKED      the address in a committed fork document: a tracked and
#                    a staged hit
#   NEG_STAGED_ONLY  the address only in the index: a staged hit alone
#   NEG_LOCAL        a site pattern in leak_sweep.local: a hit under `local`
#   POS_LOCAL_CLEAN  the same pattern file, the probe removed: clean
#   POS_ALLOW        an allow entry for the file: ALLOWED, clean
#   NEG_ALLOW_OTHER  another pattern in the allowed file: still a hit
#   NEG_SCANERR      an invalid site pattern: SCAN ERROR, exit 2
#   NEG_NOBASE       no release tag, the probe untracked: a hit, base <none>
#   POS_NOBASE       no release tag, nothing to find: clean, base <none>
#   NEG_MANYFILES    a committed fork scope longer than one command line, the
#                    probe in its last file: a tracked and a staged hit
#   POS_MANYFILES_CLEAN  the same scope, the probe removed: clean
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of a
# green run is deterministic (no path outside the scratch repository and no
# hash is printed), so two runs are compared byte for byte before the sweep
# or this twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/leak_sweep.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
ALLOW=tools/vllm-xpu/leak_sweep.allow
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
# Built from fragments so that no pattern of the sweep matches this file.
PROBE="192.168.$((20 + 30)).$((7))"
X=W
PASSLINE="PASS${X}ORD=twin-secret"
SITE=twinprobe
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
  # The site pattern file is untracked and excluded, as in this repository.
  echo '/tools/vllm-xpu/leak_sweep.local' >>"$R/.git/info/exclude"
  echo 'VERSION = "0.0.0"' >"$R/vllm/version.py"
  echo '# docs' >"$R/docs/index.md"
  git -C "$R" add vllm/version.py docs/index.md
  git -C "$R" commit -q -m "Base"
  [ "${1:-}" = notag ] || git -C "$R" tag "$TAG"
  cp "$SCRIPT" "$R/tools/vllm-xpu/leak_sweep.sh"
  cp "$ALLOW" "$R/tools/vllm-xpu/leak_sweep.allow"
  if ! cmp -s "$SCRIPT" "$R/tools/vllm-xpu/leak_sweep.sh" ||
    ! cmp -s "$ALLOW" "$R/tools/vllm-xpu/leak_sweep.allow"; then
    echo "SCRIPT: FAIL -- the copied sweep or allow file differs from the repository's"
    exit 2
  fi
}

write_doc() {  # write_doc <line>...: the fork document docs/xpu/README.md
  mkdir -p "$R/docs/xpu"
  printf '%s\n' "$@" >"$R/docs/xpu/README.md"
}

commit_doc() {  # commit_doc <line>...: the fork document, committed on top of the base
  write_doc "$@"
  git -C "$R" add docs/xpu/README.md
  git -C "$R" commit -q -m "Twin fork commit"
}

allow_doc() {  # allow_doc: an allow entry for the fork document, in the scratch copy of the allow file
  printf 'rfc1918\t^docs/xpu/README\\.md$\ttwin fixture: the address is built at run time\n' \
    >>"$R/tools/vllm-xpu/leak_sweep.allow"
}

# A fork scope longer than one command line: 520 committed documents with
# 70-character paths (36,400 characters; Windows caps a command line at
# 32,767). The probe goes into the last document by sort order, so a sweep
# that scanned only its first batch would miss it.
MANY=docs/xpu/bank/results-2026-12-19-p0-build-spike-launch5
many_files() {  # many_files [probe]: 520 committed documents, the probe in the last one when asked
  local i
  mkdir -p "$R/$MANY"
  for i in $(seq -f '%03g' 0 519); do
    echo "a document" >"$R/$MANY/posture-$i.json"
  done
  [ -z "${1:-}" ] || printf 'host %s\n' "$PROBE" >"$R/$MANY/posture-519.json"
  git -C "$R" add "$MANY"
  git -C "$R" commit -q -m "Twin bank"
}

show_out() {  # the captured output, indented, under a failing arm's verdict line
  local l
  while IFS= read -r l; do
    echo "    | $l"
  done <<<"$OUT"
}

run() {  # run: the copied sweep's output in $OUT, its status in $RC (run from inside the scratch repository)
  OUT=$(cd "$R" && bash tools/vllm-xpu/leak_sweep.sh 2>&1)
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
commit_doc "A fork document with nothing to find."
run
expect POS_CLEAN 0 \
  "leak_sweep: clean (tracked + untracked + staged passes; base $TAG)." \
  "!HIT" "!SCAN ERROR"

mk_repo
commit_doc "A fork document with nothing to find."
printf 'host %s\n' "$PROBE" >"$R/docs/xpu/notes.md"
run
expect NEG_UNTRACKED 1 \
  "HIT     [untracked:rfc1918] docs/xpu/notes.md:1:host $PROBE" \
  "!HIT     [tracked:" \
  "!HIT     [staged:" \
  "leak_sweep: 1 hit(s) -- scrub, or allowlist with a reason; do not push."

mk_repo
commit_doc "host $PROBE"
run
expect NEG_TRACKED 1 \
  "HIT     [tracked:rfc1918] docs/xpu/README.md:1:host $PROBE" \
  "HIT     [staged:rfc1918] docs/xpu/README.md:1:host $PROBE" \
  "!HIT     [untracked:" \
  "leak_sweep: 2 hit(s) -- scrub, or allowlist with a reason; do not push."

# NEG_STAGED_ONLY: the probe is staged, then the working-tree copy is cleaned,
# so only the index still carries it -- the pushable truth at commit time.
mk_repo
commit_doc "A fork document with nothing to find."
printf 'host %s\n' "$PROBE" >"$R/docs/xpu/notes.md"
git -C "$R" add docs/xpu/notes.md
echo "clean again" >"$R/docs/xpu/notes.md"
run
expect NEG_STAGED_ONLY 1 \
  "HIT     [staged:rfc1918] docs/xpu/notes.md:1:host $PROBE" \
  "!HIT     [tracked:" \
  "!HIT     [untracked:" \
  "leak_sweep: 1 hit(s) -- scrub, or allowlist with a reason; do not push."

mk_repo
commit_doc "A fork document with nothing to find."
echo "$SITE" >"$R/tools/vllm-xpu/leak_sweep.local"
printf 'see %s\n' "$SITE" >"$R/docs/xpu/notes.md"
run
expect NEG_LOCAL 1 \
  "HIT     [untracked:local] docs/xpu/notes.md:1:see $SITE" \
  "!HIT     [tracked:" \
  "!HIT     [staged:" \
  "leak_sweep: 1 hit(s) -- scrub, or allowlist with a reason; do not push."

# POS_LOCAL_CLEAN continues on the repository NEG_LOCAL just used: the
# pattern file stays, the probe is removed, and a pattern with nothing to
# find is a clean pass.
rm "$R/docs/xpu/notes.md"
run
expect POS_LOCAL_CLEAN 0 \
  "leak_sweep: clean (tracked + untracked + staged passes; base $TAG)." \
  "!HIT" "!SCAN ERROR"

mk_repo
commit_doc "host $PROBE"
allow_doc
run
expect POS_ALLOW 0 \
  "ALLOWED [rfc1918] docs/xpu/README.md:1:host $PROBE" \
  "!HIT"

# NEG_ALLOW_OTHER: the same allow entry, and a second pattern in the same
# file. One pattern, one file: the entry covers the first pattern only.
mk_repo
commit_doc "host $PROBE" "$PASSLINE"
allow_doc
run
expect NEG_ALLOW_OTHER 1 \
  "ALLOWED [rfc1918] docs/xpu/README.md:1:host $PROBE" \
  "HIT     [tracked:password-assign] docs/xpu/README.md:2:$PASSLINE" \
  "HIT     [staged:password-assign] docs/xpu/README.md:2:$PASSLINE" \
  "leak_sweep: 2 hit(s) -- scrub, or allowlist with a reason; do not push."

# NEG_SCANERR: a site pattern the scanner cannot compile. Every pass that has
# a file to scan fails to run, and a pass that did not run is never clean.
mk_repo
commit_doc "A fork document with nothing to find."
echo "untracked, so the untracked pass has a file to scan" >"$R/docs/xpu/notes.md"
echo '(' >"$R/tools/vllm-xpu/leak_sweep.local"
run
expect NEG_SCANERR 2 \
  "leak_sweep: SCAN ERROR [tracked:local] rc=128 -- this pass did not run; do not push." \
  "leak_sweep: SCAN ERROR [untracked:local]" \
  "leak_sweep: SCAN ERROR [staged:local]" \
  "the result is not a result. Fix the sweep." \
  "!leak_sweep: clean"

# No release tag: the scope is every tracked file and the banner says so.
mk_repo notag
commit_doc "A fork document with nothing to find."
printf 'host %s\n' "$PROBE" >"$R/docs/xpu/notes.md"
run
expect NEG_NOBASE 1 \
  "HIT     [untracked:rfc1918] docs/xpu/notes.md:1:host $PROBE" \
  "leak_sweep: 1 hit(s) -- scrub, or allowlist with a reason; do not push."
rm "$R/docs/xpu/notes.md"
run
expect POS_NOBASE 0 \
  "leak_sweep: clean (tracked + untracked + staged passes; base <none>)." \
  "!HIT" "!SCAN ERROR"

# NEG_MANYFILES: the scope of the first bank, longer than one command line.
# The bytes that handed the whole list to one git grep could not run it at all
# on Windows (exit 126, SCAN ERROR, exit 2). A host without the cap passes
# those bytes here too, so the arm is proven both ways on Windows.
mk_repo
many_files probe
run
expect NEG_MANYFILES 1 \
  "HIT     [tracked:rfc1918] $MANY/posture-519.json:1:host $PROBE" \
  "HIT     [staged:rfc1918] $MANY/posture-519.json:1:host $PROBE" \
  "!HIT     [untracked:" \
  "!SCAN ERROR" \
  "leak_sweep: 2 hit(s) -- scrub, or allowlist with a reason; do not push."

# POS_MANYFILES_CLEAN continues on that repository: the probe removed from the
# last document and committed, a long scope with nothing to find is clean.
echo "a document" >"$R/$MANY/posture-519.json"
git -C "$R" add "$MANY"
git -C "$R" commit -q -m "Twin bank, clean"
run
expect POS_MANYFILES_CLEAN 0 \
  "leak_sweep: clean (tracked + untracked + staged passes; base $TAG)." \
  "!HIT" "!SCAN ERROR"

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
