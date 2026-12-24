#!/bin/bash
# Run a twin's K group scripts (tools/vllm-xpu/twin_split.py) at once and
# prove the run against the serial log (D-37). Read-only on the tree: the
# group scripts and the logs live in <outdir>, a scratch directory. Before
# anything runs, the twin, its subject and every group script are checked
# against the md5s in the manifest, so a group set derived from other bytes
# never launches. Each group writes its own log; its exit lands in the rc
# file and on its own PTWIN_GROUP_END stamp (a group's wall = its stamp -
# PTWIN_START). The exit is 0 only when every group exited 0 AND
# twin_aggregate.py proved the run green against the serial log.
# Runs on MSYS or on a Linux host (WSL2: pass the repository path in REPO;
# PTWIN_JQ_DIR, optional, puts a jq first on PATH). The substrate facts
# print on the PTWIN_ENV line.
# Usage: tools/vllm-xpu/twin_parallel.sh <outdir> [serial log] [tag]
# A tag names the run's own log set (group_<n>.<tag>.log, groups.<tag>.rc,
# all.<tag>.log); no tag is the plain set. A set whose rc file exists is
# never launched over: set its logs aside (or pass a new tag) first.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=${REPO:-$(cd "$HERE/../.." && pwd)}
OUT=${1:-}
SERIAL=${2:-}
TAG=${3:-}
abort() { echo "PTWIN_ABORT $*"; exit 2; }
[ -n "$OUT" ] || abort "usage: twin_parallel.sh <outdir> [serial log] [tag]"
case $TAG in *[!A-Za-z0-9_]*) abort "a tag is [A-Za-z0-9_]*: $TAG" ;; esac
S=""
[ -n "$TAG" ] && S=".$TAG"
MAN="$OUT/twin_manifest.json"
[ -f "$MAN" ] || abort "no manifest $MAN"
[ -e "$OUT/groups$S.rc" ] && abort "$OUT/groups$S.rc exists: a run's logs are there, set them aside first"
cd "$REPO" || abort "no repo cwd $REPO"
field() { sed -n "s/^ *\"$1\": \"\([^\"]*\)\".*/\1/p" "$MAN"; }
TWIN=$(field twin)
TWIN_MD5=$(field twin_md5)
SUBJECT=$(field subject)
SUBJECT_MD5=$(field subject_md5)
K=$(grep -c '"script": ' "$MAN") || K=0
[ -n "$TWIN" ] && [ -n "$TWIN_MD5" ] && [ "$K" -gt 1 ] || abort "manifest twin=$TWIN k=$K"
md5_of() { md5sum "$1" | cut -c1-32; }
[ "$(md5_of "$TWIN")" = "$TWIN_MD5" ] || abort "twin $TWIN is not the split's bytes"
if [ -n "$SUBJECT" ]; then
  [ "$(md5_of "$SUBJECT")" = "$SUBJECT_MD5" ] || abort "subject $SUBJECT is not the split's bytes"
fi
mapfile -t GROUP_MD5 < <(sed -n 's/^ *"md5": "\([0-9a-f]\{32\}\)".*/\1/p' "$MAN")
[ "${#GROUP_MD5[@]}" -eq "$K" ] || abort "manifest group md5s ${#GROUP_MD5[@]} for k=$K"
for ((g = 0; g < K; g++)); do
  [ -f "$OUT/group_$g.sh" ] || abort "no group script $OUT/group_$g.sh"
  [ "$(md5_of "$OUT/group_$g.sh")" = "${GROUP_MD5[g]}" ] || abort "group_$g.sh is not the split's bytes"
done
[ -n "${PTWIN_JQ_DIR:-}" ] && PATH="$PTWIN_JQ_DIR:$PATH"
PY=$(command -v python || command -v python3) || abort "no python"
JQ=$(command -v jq) || abort "no jq"
echo "PTWIN_ENV bash=$BASH_VERSION jq=$("$JQ" --version) jq_path=$JQ kernel=$(uname -r) nproc=$(nproc) repo_fs=$(stat -f -c %T .) py=$("$PY" --version 2>&1) twin=$TWIN twin_md5=$TWIN_MD5 subject_md5=${SUBJECT_MD5:-none} k=$K"
date -u +"PTWIN_START %FT%TZ epoch=$(date +%s) K=$K"
: > "$OUT/groups$S.rc"
pids=()
for ((g = 0; g < K; g++)); do
  (
    bash "$OUT/group_$g.sh" > "$OUT/group_$g$S.log" 2>&1 < /dev/null
    r=$?
    echo "$g $r" >> "$OUT/groups$S.rc"
    echo "PTWIN_GROUP_END g=$g rc=$r epoch=$(date +%s)"
  ) &
  pids+=($!)
done
echo "PTWIN_PIDS ${pids[*]}"
for p in "${pids[@]}"; do wait "$p" || :; done
rc=0
[ "$(wc -l < "$OUT/groups$S.rc")" -eq "$K" ] || rc=1
grep -q -v -E '^[0-9]+ 0$' "$OUT/groups$S.rc" && rc=1
date -u +"PTWIN_END %FT%TZ rc=$rc"
"$PY" "$HERE/twin_aggregate.py" "$OUT" "$SERIAL" "$TAG"
agg=$?
echo "PTWIN_AGG_RC=$agg"
[ "$rc" -eq 0 ] && [ "$agg" -eq 0 ] && exit 0
exit 1
