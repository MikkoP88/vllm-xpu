#!/bin/bash
# Run the five landing gates at once, each in its own log (D-37: the static
# gates share nothing). Read-only on the tree. The hooks are not here: a
# fixer hook rewrites bytes, so the hook set never runs beside a twin.
# Usage: tools/vllm-xpu/gates_parallel.sh [outdir] [base-tag]
# <outdir> (default: a new temporary directory, named on the GATES_DIR line)
# receives <gate>.log per gate and rc, the gate results; a directory that
# already holds results is refused. <base-tag> (default: the latest release
# tag git describe finds) is patch_series.sh's base. Prints one `<gate> <rc>`
# line per gate and GATES_SUMMARY; exits 1 when any gate did, 2 when the
# gates could not run.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$(mktemp -d)}
BASE=${2:-$(git -C "$(cd "$HERE/../.." && pwd)" describe --tags --abbrev=0 --match 'v[0-9]*' HEAD)}
cd "$HERE/../.." || { echo "GATES_ABORT no repo cwd"; exit 2; }
case $BASE in v*) ;; *) echo "GATES_ABORT no release tag: '$BASE'"; exit 2 ;; esac
[ -e "$OUT/rc" ] && { echo "GATES_ABORT $OUT/rc exists: a run's results are there, pass a new directory"; exit 2; }
mkdir -p "$OUT" || { echo "GATES_ABORT no outdir $OUT"; exit 2; }
PY=$(command -v python || command -v python3) || { echo "GATES_ABORT no python"; exit 2; }
echo "GATES_DIR $OUT base=$BASE"
gate() {  # gate <name> <command...>
  local name=$1
  shift
  ( "$@" > "$OUT/$name.log" 2>&1
    r=$?
    echo "$name $r" >> "$OUT/rc" ) &
}
gate validate_docs "$PY" tools/vllm-xpu/validate_docs.py
gate check_citations "$PY" tools/vllm-xpu/check_citations.py
gate leak_sweep bash tools/vllm-xpu/leak_sweep.sh
gate legacy_sweep bash tools/vllm-xpu/legacy_sweep.sh
gate patch_series bash tools/vllm-xpu/patch_series.sh verify "$BASE"
wait
date -u +"GATES_END %FT%TZ"
[ -f "$OUT/rc" ] || { echo "GATES_ABORT no gate finished"; exit 2; }
sort "$OUT/rc"
bad=$(grep -c -v -E ' 0$' "$OUT/rc") || bad=0
echo "GATES_SUMMARY gates=$(wc -l < "$OUT/rc") red=$bad"
[ "$bad" -eq 0 ]
