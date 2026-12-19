#!/bin/bash
# tools/vllm-xpu/validate_docs_twin.sh -- whole-runner twin of
# validate_docs.py.
#
# Runs the real validator (the repository's bytes of it, through --root) end
# to end over scratch documentation roots, so every check it makes is
# exercised clean and with the one defect it exists for, and its exit status
# is checked each time. Scratch roots live in a temporary directory and are
# removed on exit; nothing here touches this repository's files.
#
#   tools/vllm-xpu/validate_docs_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one check missing,
# to show that the twin sees the defect); the default is the repository's own
# tools/vllm-xpu/validate_docs.py. PYTHON names the interpreter (default:
# python); it needs the `regex` module the validator imports.
#
# Arms (each on a fresh scratch root: a two-page set under docs/xpu with
# a nav that lists both pages, a link between them, and a two-column table):
#   POS_CLEAN          the set as written: 0 errors, exit 0
#   POS_ALL            --all over a root with a broken link in an upstream
#                      page: one advisory, still exit 0
#   NEG_LINK           a link to a missing file
#   NEG_ANCHOR         a link to an anchor the target lacks
#   NEG_SITE_ABSOLUTE  a site-absolute link
#   NEG_TABLE          a row with a third cell
#   NEG_PIPE           an escaped pipe inside a cell (still a separator)
#   NEG_HEADING        h1 followed by h3
#   NEG_H1             two top-level headings
#   NEG_FENCE          a code fence never closed
#   NEG_TAB            a tab character
#   NEG_TRAILING       trailing whitespace
#   NEG_BLANK3         three blank lines in a row
#   NEG_NAV_MISSING    a nav entry whose file does not exist
#   NEG_NAV_ABSENT     no nav file
#   NEG_NODOCS         no page under docs/xpu
#   NEG_BUDGET_FORK    the fork's AGENTS.md one line over 300
#   NEG_BUDGET_ROOT    the root AGENTS.md one line over 200
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of a
# green run is deterministic (the validator prints repository-relative paths
# only), so two runs are compared byte for byte before the validator or this
# twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/validate_docs.py
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
PYTHON=${PYTHON:-python}
[ -f "$SCRIPT" ] || {
  echo "SCRIPT: FAIL -- $SCRIPT not found"
  exit 2
}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
ok=0
bad=0

mk_root() {  # a scratch documentation root at $WORK/root: the two-page set and its nav
  R="$WORK/root"
  rm -rf "$R"
  mkdir -p "$R/docs/xpu"
  printf '# Status\n\n## Details\n\nText.\n' >"$R/docs/xpu/status.md"
  printf 'nav:\n  - README.md\n  - status.md\n' >"$R/docs/xpu/.nav.yml"
  readme 'A paragraph with a [link](status.md) and an [anchor](status.md#details).'
}

readme() {  # readme <paragraph>: docs/xpu/README.md as a heading, the paragraph (line 3), a two-column table
  printf '# Twin\n\n%s\n\n| A | B |\n| - | - |\n| 1 | 2 |\n' "$1" >"$R/docs/xpu/README.md"
}

show_out() {  # the captured output, indented, under a failing arm's verdict line
  local l
  while IFS= read -r l; do
    echo "    | $l"
  done <<<"$OUT"
}

run() {  # run [validator args...]: the validator's output in $OUT, its status in $RC
  OUT=$("$PYTHON" "$SCRIPT" --root "$R" "$@" 2>&1)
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

mk_root
run
expect POS_CLEAN 0 \
  "validate_docs: 0 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)" \
  "!ERROR" "!ADVISORY"

mk_root
printf '# Upstream\n\nSee [the ghost](ghost.md).\n' >"$R/docs/upstream.md"
run --all
expect POS_ALL 0 \
  "ADVISORY docs/upstream.md:3: link target missing: ghost.md" \
  "validate_docs: 0 error(s), 1 advisory(ies) across 3 file(s) (2 nav entries)"

mk_root
readme 'See [the ghost](ghost.md).'
run
expect NEG_LINK 1 \
  "ERROR docs/xpu/README.md:3: link target missing: ghost.md" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)"

mk_root
readme 'See [the anchor](status.md#nowhere).'
run
expect NEG_ANCHOR 1 \
  "ERROR docs/xpu/README.md:3: anchor #nowhere not found in status.md" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)"

mk_root
readme 'See [the page](/docs/xpu/status.md).'
run
expect NEG_SITE_ABSOLUTE 1 \
  "ERROR docs/xpu/README.md:3: site-absolute link '/docs/xpu/status.md' (use a relative path)" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)"

mk_root
echo '| 1 | 2 | 3 |' >>"$R/docs/xpu/README.md"
run
expect NEG_TABLE 1 \
  "ERROR docs/xpu/README.md:8: table column count 3 != header 2 (header at line 5)" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)"

# NEG_PIPE: the renderer-visible law. An escaped pipe is written by hand in
# a cell and still splits the row, so the rule is "no pipes in cells".
mk_root
printf '| a \\| b | c |\n' >>"$R/docs/xpu/README.md"
run
expect NEG_PIPE 1 \
  "ERROR docs/xpu/README.md:8: table column count 3 != header 2 (header at line 5)" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)"

mk_root
printf '# Twin\n\n### Deep\n\nText.\n' >"$R/docs/xpu/README.md"
run
expect NEG_HEADING 1 \
  "ERROR docs/xpu/README.md:3: heading level jump h1 -> h3" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)"

mk_root
printf '# Twin\n\nText.\n\n# Again\n' >"$R/docs/xpu/README.md"
run
expect NEG_H1 1 "ERROR docs/xpu/README.md:0: 2 top-level headings (max 1)"

mk_root
printf '# Twin\n\n```bash\necho x\n' >"$R/docs/xpu/README.md"
run
expect NEG_FENCE 1 "ERROR docs/xpu/README.md:4: unbalanced code fence at end of file"

mk_root
printf '# Twin\n\n\tTabbed line.\n' >"$R/docs/xpu/README.md"
run
expect NEG_TAB 1 "ERROR docs/xpu/README.md:0: tab characters present (use spaces)"

mk_root
printf '# Twin\n\nTrailing. \n' >"$R/docs/xpu/README.md"
run
expect NEG_TRAILING 1 "ERROR docs/xpu/README.md:3: trailing whitespace"

mk_root
printf '# Twin\n\n\n\n\nText.\n' >"$R/docs/xpu/README.md"
run
expect NEG_BLANK3 1 "ERROR docs/xpu/README.md:4: three or more consecutive blank lines"

# NEG_NAV_MISSING: the entry is listed (the count says 3) and its file is not
# there.
mk_root
printf 'nav:\n  - README.md\n  - status.md\n  - ghost.md\n' >"$R/docs/xpu/.nav.yml"
run
expect NEG_NAV_MISSING 1 \
  "ERROR docs/xpu/.nav.yml:4: nav entry does not exist: ghost.md" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (3 nav entries)"

mk_root
rm "$R/docs/xpu/.nav.yml"
run
expect NEG_NAV_ABSENT 1 \
  "ERROR docs/xpu/.nav.yml: missing (the docs/xpu nav)" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (0 nav entries)"

mk_root
rm -rf "$R/docs/xpu"
run
expect NEG_NODOCS 1 "validate_docs: no docs under docs/xpu"

mk_root
seq 1 301 >"$R/docs/xpu/AGENTS.md"
run
expect NEG_BUDGET_FORK 1 \
  "ERROR docs/xpu/AGENTS.md:0: 301 lines > 300 budget" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 3 file(s) (2 nav entries)"

# NEG_BUDGET_ROOT: the upstream root guide, which the fork's wiring commit
# adds one line to. Its content is never checked here; its budget is.
mk_root
seq 1 201 >"$R/AGENTS.md"
run
expect NEG_BUDGET_ROOT 1 \
  "ERROR AGENTS.md:0: 201 lines > 200 budget" \
  "validate_docs: 1 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)"

# POS_ROOT_UNDER: the same root one line under the budget: clean.
mk_root
seq 1 200 >"$R/AGENTS.md"
run
expect POS_ROOT_UNDER 0 \
  "validate_docs: 0 error(s), 0 advisory(ies) across 2 file(s) (2 nav entries)" \
  "!ERROR"

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
