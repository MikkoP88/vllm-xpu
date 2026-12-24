#!/bin/bash
# tools/vllm-xpu/legacy_sweep.sh -- the gate for rule L12 (docs/xpu/rules.md):
# no predecessor-project name in anything this fork adds or tracks.
# Exit 0 = clean; exit 1 = hits (each printed as path:line: name);
# exit 2 = cannot run. Run before every push.
#
# Two scopes:
#   series  -- every line the fork adds to an upstream file (the working-tree
#              diff against the nearest upstream release tag, product paths)
#   fork    -- every file under the fork's own paths (docs/xpu,
#              tools/vllm-xpu, results, patches), tracked or about to be
#              added, in the working tree and in the index, except the
#              places that record provenance on purpose: docs/xpu/registry/,
#              docs/xpu/naming.md, docs/xpu/directives.md, and this script.
#
# A hit is a whole name, never a substring: "search" is not "arc". Names are
# the tokens below, split on non-alphanumerics (vllm-arc, ARC_TRACE_FLIP and
# r435_w14_restore each contain one), a few compound names, and the
# predecessor's leg-code shapes (r417, p74t: a lowercase r or p, two or three
# digits, an optional letter). A phrase in tools/vllm-xpu/legacy_sweep.allow
# is removed from the line before the test ("Intel Arc" is the hardware's
# name, "arc_pro_b70" is upstream's recipe key).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2

ALLOW=tools/vllm-xpu/legacy_sweep.allow
# D-27 (2026-12-23): the predecessor's reference model and its derivative
# suffix are tokens; its hyphenated name is a compound.
TOKENS="arc gaudi iexp iexperimental radiance tccl tcclaviger w14 lmcint flashnext plefix"
COMPOUNDS="vllm-arc vllm_gaudi esimd_fa iexp_host_view flash-next"
FORK_PATHS=(docs/xpu tools/vllm-xpu results patches)
RECORDING=(docs/xpu/registry docs/xpu/naming.md docs/xpu/directives.md tools/vllm-xpu/legacy_sweep.sh)
BINARY_READER=tools/vllm-xpu/binary_records.py

BASE=$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null) || {
  echo "legacy_sweep: no upstream release tag reachable from HEAD; fetch them first" >&2
  exit 2
}
[ -f "$ALLOW" ] || { echo "legacy_sweep: $ALLOW missing" >&2; exit 2; }
[ -f "$BINARY_READER" ] || { echo "legacy_sweep: $BINARY_READER missing" >&2; exit 2; }

# MODE=diff: added lines of a unified diff on stdin. MODE=file: a file on stdin,
# its path in `name`. A line-level exception in the allow file applies to
# MODE=file only.
# shellcheck disable=SC2016  # the awk program is literal by design
AWK='
  function find(text, where, ln,    lc, pad, n, w, k, m) {
    lc = tolower(text)
    if (phrase != "") gsub(phrase, " ", lc)
    # Necessary-condition prefilter: the full checks below remain authoritative.
    if (lc !~ /arc|gaudi|iexp|radiance|tccl|w14|lmcint|flash|plefix|esimd/ &&
        lc !~ /(^|[^a-z0-9])[rp][0-9][0-9][0-9]?[a-z]?([^a-z0-9]|$)/) return
    n = split(lc, w, /[^a-z0-9]+/)
    for (i = 1; i <= n; i++) if (w[i] in want) { print where ":" ln ": " w[i]; return }
    pad = " " lc " "
    for (k in compound) if (index(pad, " " k " ") > 0) { print where ":" ln ": " k; return }
    if (match(text, /(^|[^A-Za-z0-9])[rp][0-9][0-9][0-9]?[a-z]?([^A-Za-z0-9]|$)/)) {
      m = substr(text, RSTART, RLENGTH)
      gsub(/^[^A-Za-z0-9]|[^A-Za-z0-9]$/, "", m)
      print where ":" ln ": leg code " m
    }
  }
  function decode_path(s,    out, i, c) {
    out = ""
    for (i = 1; i <= length(s); i++) {
      c = substr(s, i, 1)
      if (c == "\\") {
        i++
        c = substr(s, i, 1)
        if (c == "n") c = "\n"
        else if (c == "r") c = "\r"
      }
      out = out c
    }
    return out
  }
  BEGIN {
    nt = split(TOK, t, " "); for (i = 1; i <= nt; i++) want[t[i]] = 1
    nc = split(CMP, c, " "); for (i = 1; i <= nc; i++) compound[c[i]] = 1
    phrase = ""
    while ((getline line < ALLOWF) > 0) {
      sub(/\r$/, "", line)
      if (index(line, "\t") > 0) {
        ne++; split(line, e, "\t")
        ex_path[ne] = e[1]; ex_line[ne] = e[2]; ex_reason[ne] = e[3]
        continue
      }
      sub(/#.*$/, "", line); gsub(/^[ \t]+|[ \t]+$/, "", line)
      if (line == "") continue
      line = tolower(line)
      phrase = (phrase == "" ? line : phrase "|" line)
    }
    close(ALLOWF)
  }
  MODE == "batch" && substr($0, 1, 1) == "H" {
    name = decode_path(substr($0, 2)); ln = 0; next
  }
  MODE == "batch" && substr($0, 1, 1) == "C" {
    text = substr($0, 2)
    separator = index(text, ":")
    if (!separator) {
      print "legacy_sweep: malformed batch record" > "/dev/stderr"
      exit 2
    }
    ln = substr(text, 1, separator - 1) + 0
    text = substr(text, separator + 1)
    for (j = 1; j <= ne; j++) {
      if (name !~ ex_path[j]) continue
      if (text ~ ex_line[j]) {
        print "ALLOWED " name ":" ln ": " ex_reason[j]
        next
      }
    }
    find(text, name, ln)
    next
  }
  MODE == "diff" && /^diff --git / { file = ""; next }
  MODE == "diff" && /^\+\+\+ / { file = $0; sub(/^\+\+\+ [ab]\//, "", file); next }
  MODE == "diff" && /^@@ / { if (match($0, /\+[0-9]+/)) ln = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
  MODE == "diff" && /^\+/ && file != "" && file != "/dev/null" { find(substr($0, 2), file, ln); ln++ }
  MODE == "file" {
    for (j = 1; j <= ne; j++) {
      if (name !~ ex_path[j]) continue
      if ($0 ~ ex_line[j]) { print "ALLOWED " name ":" FNR ": " ex_reason[j]; next }
    }
    find($0, name, FNR)
  }'
run_awk() { awk -v MODE="$1" -v name="${2:-}" -v TOK="$TOKENS" -v CMP="$COMPOUNDS" -v ALLOWF="$ALLOW" "$AWK"; }

fork_files() {  # fork_files <worktree|staged> -> NUL-separated paths under fork paths
  local mode="$1" p ok
  # Temporary files avoid the MSYS nested-pipeline deadlock seen with the
  # real index; every producer failure is fatal rather than a clean result.
  {
    git ls-files -- "${FORK_PATHS[@]}" || exit 2
    if [ "$mode" != staged ]; then
      git ls-files --others --exclude-standard -- "${FORK_PATHS[@]}" || exit 2
    fi
  } >"$TMP/file_list_unsorted" || exit 2
  LC_ALL=C sort -u "$TMP/file_list_unsorted" >"$TMP/file_list" || exit 2
  while IFS= read -r p; do
    ok=1
    for r in "${RECORDING[@]}"; do
      case "$p" in "$r"|"$r"/*) ok=0 ;; esac
    done
    if [ "$ok" = 1 ]; then
      printf '%s\0' "$p" || exit 2
    fi
  done <"$TMP/file_list"
}

hits=0
out=$(mktemp)
TMP=$(mktemp -d)
trap 'rm -f "$out"; rm -rf "$TMP"' EXIT

batch_scan() {  # batch_scan <worktree|staged>: one reader and one awk process
  local mode="$1"
  if ! python "$BINARY_READER" --batch "$mode" \
    <"$TMP/fork_files" >"$TMP/batch_stream"; then
    echo "legacy_sweep: the $mode batch reader failed; the sweep did not run." >&2
    exit 2
  fi
  LC_ALL=C run_awk batch <"$TMP/batch_stream" >"$out" || exit 2
}

# --- series scope: the lines the fork adds to upstream files -------------------
# A failed producer is never "clean": with pipefail the pipeline's status is
# the first non-zero exit, so a failing git diff ends the run here.
git diff -U0 "$BASE" -- . \
  ':(exclude)docs/xpu' ':(exclude)tools/vllm-xpu' ':(exclude)results' ':(exclude)patches' |
  run_awk diff | tee "$out" >/dev/null || {
  echo "legacy_sweep: the series-scope diff against $BASE failed; the sweep did not run." >&2
  exit 2
}
n=$(grep -c . "$out" || true)
if [ "$n" -gt 0 ]; then
  echo "legacy_sweep: series scope (lines added to upstream files since $BASE):"
  cat "$out"
  hits=$((hits + n))
else
  echo "legacy_sweep: series scope clean (lines added to upstream files since $BASE)"
fi

# --- fork scope: the working tree, then the index --------------------------------
for mode in worktree staged; do
  : >"$out"
  fork_files "$mode" >"$TMP/fork_files" || exit 2
  batch_scan "$mode" || exit 2
  grep '^ALLOWED' "$out" || true
  n=$(grep -c '^docs/\|^tools/\|^results/\|^patches/' "$out" || true)
  if [ "$n" -gt 0 ]; then
    echo "legacy_sweep: fork scope ($mode):"
    grep -v '^ALLOWED' "$out"
    hits=$((hits + n))
  else
    echo "legacy_sweep: fork scope clean ($mode; provenance sites excluded)"
  fi
done

if [ "$hits" -ne 0 ]; then
  echo "legacy_sweep: $hits hit(s) -- rename, or record provenance in the registry; do not push."
  exit 1
fi
echo "legacy_sweep: clean (series + fork worktree + fork staged; base $BASE)."
