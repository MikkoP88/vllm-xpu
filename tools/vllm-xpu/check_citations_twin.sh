#!/bin/bash
# tools/vllm-xpu/check_citations_twin.sh -- whole-runner twin of
# check_citations.py.
#
# Runs the real gate (the repository's bytes of it, through --root) end to
# end over a scratch git repository, so every resolution it makes is
# exercised clean and with the one defect it exists for, and its exit status
# is checked each time. The scratch repository lives in a temporary
# directory and is removed on exit; nothing here touches this repository's
# files or its git state.
#
#   tools/vllm-xpu/check_citations_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one check missing,
# to show that the twin sees the defect); the default is the repository's own
# tools/vllm-xpu/check_citations.py. PYTHON names the interpreter (default:
# python); it needs the `regex` module the gate imports.
#
# The scratch repository: vllm/config/cache.py (120 lines at tag v0.0.1,
# 200 at tag v0.0.2), vllm/envs.py (two variable names),
# vllm/engine/arg_utils.py (one flag), vllm/a/xpu_attn.py (80 lines),
# docs/upstream.md (one flag), tools/vllm-xpu/tool.py (a fork flag), and an
# empty allow file. Each arm writes its own page under docs/xpu, or its bank
# page under results/bank, as a quoted heredoc (the text is literal
# markdown: its backticks open code spans).
# Arms:
#   POS_CLEAN        a full path with a line, a bare name after it, a fork
#                    tool, a flag in a span and in a fence, two variables
#   NEG_PATH         a path that is not in the tree
#   NEG_PATH_ONDISK  a path staged in the work tree but absent at the tag:
#                    absent, never a git failure of the check
#   NEG_LINE         a line beyond the end of the file
#   NEG_LINE_START   a range that starts after it ends
#   NEG_BARE         a bare name nothing holds
#   NEG_ENV          a variable nothing defines
#   NEG_FLAG         a flag nothing defines
#   POS_FORK         fork paths resolve in the work tree (full and bare)
#   POS_RESULTS      a bank page under results/ is checked by default
#   NEG_RESULTS      a bad citation in a bank page fails
#   POS_RESULTS_ONE  an explicit --docs checks that directory alone
#   POS_ALLOW        the allow file accepts a planned path, a planned bare
#                    tool name, a variable and a flag
#   NEG_ALLOW_OTHER  the allow file is per token
#   POS_LINE_ALLOW   an exact source and historical span is exempt
#   NEG_LINE_ALLOW_SOURCE  the same span from another source still fails
#   NEG_LINE_ALLOW_SPAN    another span in the same source still fails
#   POS_TAGLINE      a line that fits only at a release tag named on the line
#   NEG_TAGLINE      the same when the named tag does not hold it either
#   NEG_TAGLINE_NOTAG  the same when the version named on the line is not a
#                    repository tag: the line error stands, never "did not run"
#   POS_PREDCOL      a provenance column is not scanned
#   NEG_PREDCOL      the same cell under another header is scanned
#   POS_ABSENT       an allowed absence holds
#   NEG_ABSENT       a citation of absence that exists
#   POS_FENCED       flags inside a fence; a git command's flags skipped
#   NEG_FENCED       a bogus flag inside a fence
#   POS_DIRLINE      a bare name inside a directory the line names, and
#                    beside a file the line names
#   POS_MODELID      a model repository id is not a path
#   POS_BRACE        a brace list and a pytest node id
#   ADV_AMBIG        two files of one name: an advisory, exit 0
#   DEFAULTTAG       no --tag: the latest release tag git describe finds
#   NOTAG            a tag that does not exist: exit 2
#   BADOPTION        an unknown option: exit 2
#   NOALLOW          a missing allow file: exit 2
#   NODOCS           a missing docs directory: exit 2
# Before the arms, a static gate over this script's own bytes: no `doc` call
# takes an argument (every page is a heredoc, so no arm reads stdin).
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of a
# green run is deterministic, so two runs are compared byte for byte before
# the gate or this twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/check_citations.py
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

mk_repo() {  # the scratch repository at $WORK/repo, tagged v0.0.1 then v0.0.2
  R="$WORK/repo"
  rm -rf "$R"
  mkdir -p "$R/vllm/config" "$R/vllm/engine" "$R/vllm/a" "$R/docs/xpu" \
    "$R/tools/vllm-xpu"
  git -C "$R" init -q
  git -C "$R" config user.name twin
  git -C "$R" config user.email twin@example.invalid
  git -C "$R" config core.autocrlf false
  seq 1 120 >"$R/vllm/config/cache.py"
  printf 'VLLM_XPU_PP_MICROBATCH\nVLLM_USE_BREAKABLE_CUDAGRAPH\n' >"$R/vllm/envs.py"
  printf '"--kv-cache-dtype"\n' >"$R/vllm/engine/arg_utils.py"
  seq 1 80 >"$R/vllm/a/xpu_attn.py"
  printf 'the flag "--enforce-eager"\n' >"$R/docs/upstream.md"
  : >"$R/tools/vllm-xpu/check_citations.allow"
  printf 'FORK = "--fork-flag"\n' >"$R/tools/vllm-xpu/tool.py"
  git -C "$R" add vllm docs tools >/dev/null
  git -C "$R" commit -qm base
  git -C "$R" tag v0.0.1
  seq 1 200 >"$R/vllm/config/cache.py"
  git -C "$R" commit -qam longer
  git -C "$R" tag v0.0.2
  doc <<'EOF'  # the empty page every arm then overwrites

EOF
}

doc() {  # doc: docs/xpu/doc.md, the page title then the text from stdin
  { printf '# Doc\n\n'; cat; } >"$R/docs/xpu/doc.md"
}

bank() {  # bank: results/bank/VERDICT.md, the page title then the text from stdin
  mkdir -p "$R/results/bank"
  { printf '# Verdict\n\n'; cat; } >"$R/results/bank/VERDICT.md"
}

allow() {  # allow <lines>: the scratch allow file
  printf '%s\n' "$1" >"$R/tools/vllm-xpu/check_citations.allow"
}

show_out() {  # the captured output, indented, under a failing arm's verdict line
  local l
  while IFS= read -r l; do
    echo "    | $l"
  done <<<"$OUT"
}

run() {  # run [gate args...]: the gate's output in $OUT, its status in $RC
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

T=v0.0.1

# A static gate over this script's own bytes: every page is fed to `doc` or
# `bank` as a heredoc. A call with an argument would leave `cat` reading this
# script's stdin, and under a terminal or a live pipe the twin would wait on
# it. (The patterns' bracketed letters keep the gate's own lines from
# matching themselves.)
[ "$(grep -c -E "(^|[^<])(do[c]|ban[k])[[:space:]]*'" "$0")" -eq 0 ] || {
  echo "SELF: FAIL -- a doc or bank call takes an argument; feed it a heredoc"
  exit 2
}

mk_repo
doc <<'EOF'
At `vllm/config/cache.py:119` the registry; `cache.py:120` after it;
`vllm/envs.py` holds `VLLM_XPU_PP_MICROBATCH` and `VLLM_USE_BREAKABLE_CUDAGRAPH`;
serve with `--kv-cache-dtype fp8`; see `tools/vllm-xpu/tool.py` and `--fork-flag`.
EOF
run --tag "$T"
expect POS_CLEAN 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 8 citations checked (paths 2, lines 2, env 2, flags 2) across 1 document(s), base v0.0.1" \
  "!ERROR" "!ADVISORY"

mk_repo
doc <<'EOF'
`vllm/config/missing.py`
EOF
run --tag "$T"
expect NEG_PATH 1 \
  "ERROR docs/xpu/doc.md:3: path: vllm/config/missing.py not found at v0.0.1 or in the fork" \
  "check_citations: 1 error(s)"

# NEG_PATH_ONDISK: the path is staged in the work tree but absent at the
# tag; git names the disk copy in its error, and the finding is the
# absent path, never a git failure of the check.
mk_repo
printf 'on disk only\n' >"$R/vllm/config/ondisk.py"
git -C "$R" add vllm/config/ondisk.py
doc <<'EOF'
`vllm/config/ondisk.py`
EOF
run --tag "$T"
expect NEG_PATH_ONDISK 1 \
  "ERROR docs/xpu/doc.md:3: path: vllm/config/ondisk.py not found at v0.0.1 or in the fork" \
  "!a git command failed"

mk_repo
doc <<'EOF'
`vllm/config/cache.py:999`
EOF
run --tag "$T"
expect NEG_LINE 1 \
  "ERROR docs/xpu/doc.md:3: lines: vllm/config/cache.py:999 is beyond the end (120 lines) at v0.0.1" \
  "check_citations: 1 error(s)"

mk_repo
doc <<'EOF'
`vllm/config/cache.py:30-20`
EOF
run --tag "$T"
expect NEG_LINE_START 1 \
  "ERROR docs/xpu/doc.md:3: lines: vllm/config/cache.py:30-20 starts after it ends"

mk_repo
doc <<'EOF'
`nowhere.py`
EOF
run --tag "$T"
expect NEG_BARE 1 \
  "ERROR docs/xpu/doc.md:3: path: nowhere.py not found at v0.0.1 or in the fork"

mk_repo
doc <<'EOF'
`VLLM_XPU_NOPE_NOT_REAL`
EOF
run --tag "$T"
expect NEG_ENV 1 \
  "ERROR docs/xpu/doc.md:3: env: VLLM_XPU_NOPE_NOT_REAL not found at v0.0.1"

mk_repo
doc <<'EOF'
`--definitely-not-a-flag`
EOF
run --tag "$T"
expect NEG_FLAG 1 \
  "ERROR docs/xpu/doc.md:3: flag: --definitely-not-a-flag not found at v0.0.1"

mk_repo
doc <<'EOF'
`tools/vllm-xpu/tool.py`, `tools/vllm-xpu/`, `docs/xpu/doc.md`, and bare `tool.py`.
EOF
run --tag "$T"
expect POS_FORK 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 4 citations checked (paths 4, lines 0, env 0, flags 0)" \
  "!ERROR"

# The banks: a page under results/ is a fork document, checked by default.
mk_repo
bank <<'EOF'
At `vllm/config/cache.py:119` the registry; the fork's `tools/vllm-xpu/tool.py`.
EOF
run --tag "$T"
expect POS_RESULTS 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 2 citations checked (paths 1, lines 1, env 0, flags 0) across 2 document(s), base v0.0.1" \
  "!ERROR"

mk_repo
bank <<'EOF'
`vllm/config/missing.py`
EOF
run --tag "$T"
expect NEG_RESULTS 1 \
  "ERROR results/bank/VERDICT.md:3: path: vllm/config/missing.py not found at v0.0.1 or in the fork" \
  "check_citations: 1 error(s)"

mk_repo
bank <<'EOF'
`vllm/config/missing.py`
EOF
run --tag "$T" --docs "$R/docs/xpu"
expect POS_RESULTS_ONE 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 0 citations checked (paths 0, lines 0, env 0, flags 0) across 1 document(s), base v0.0.1" \
  "!ERROR"

mk_repo
allow 'vllm/config/planned.py
VLLM_XPU_PLANNED
--planned-flag
tools/vllm-xpu/run_battery.sh'
doc <<'EOF'
`vllm/config/planned.py`, `VLLM_XPU_PLANNED`, `--planned-flag`, and bare `run_battery.sh`.
EOF
run --tag "$T"
expect POS_ALLOW 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 4 citations checked (paths 2, lines 0, env 1, flags 1)" \
  "!ERROR"

mk_repo
allow 'vllm/config/planned.py'
doc <<'EOF'
`vllm/config/other.py`
EOF
run --tag "$T"
expect NEG_ALLOW_OTHER 1 \
  "ERROR docs/xpu/doc.md:3: path: vllm/config/other.py not found at v0.0.1 or in the fork"

# A historical-line exemption is bound to both the citing document and the
# exact span. It does not hide a missing path or another citation.
mk_repo
seq 1 10 >"$R/docs/xpu/status.md"
allow 'line:results/bank/VERDICT.md:docs/xpu/status.md:999'
bank <<'EOF'
`docs/xpu/status.md:999`
EOF
run --tag "$T"
expect POS_LINE_ALLOW 0 \
  "check_citations: 0 error(s)" "!ERROR"

mk_repo
seq 1 10 >"$R/docs/xpu/status.md"
allow 'line:docs/xpu/doc.md:docs/xpu/status.md:999'
bank <<'EOF'
`docs/xpu/status.md:999`
EOF
run --tag "$T"
expect NEG_LINE_ALLOW_SOURCE 1 \
  "ERROR results/bank/VERDICT.md:3: lines: docs/xpu/status.md:999 is beyond the end (10 lines) at v0.0.1"

mk_repo
seq 1 10 >"$R/docs/xpu/status.md"
allow 'line:results/bank/VERDICT.md:docs/xpu/status.md:998'
bank <<'EOF'
`docs/xpu/status.md:999`
EOF
run --tag "$T"
expect NEG_LINE_ALLOW_SPAN 1 \
  "ERROR results/bank/VERDICT.md:3: lines: docs/xpu/status.md:999 is beyond the end (10 lines) at v0.0.1"

mk_repo
doc <<'EOF'
`vllm/config/cache.py:150` at `v0.0.2`.
EOF
run --tag "$T"
expect POS_TAGLINE 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 1 citations checked (paths 0, lines 1, env 0, flags 0) across 1 document(s), base v0.0.1" \
  "!ERROR"

mk_repo
doc <<'EOF'
`vllm/config/cache.py:250` at `v0.0.2`.
EOF
run --tag "$T"
expect NEG_TAGLINE 1 \
  "ERROR docs/xpu/doc.md:3: lines: vllm/config/cache.py:250 is beyond the end (120 lines) at v0.0.1"

# NEG_TAGLINE_NOTAG: a version token that is not a repository tag beside a
# line beyond the end; the finding is the line, never a git failure.
mk_repo
doc <<'EOF'
`vllm/config/cache.py:150` at `v0.9.9` (the kernels package).
EOF
run --tag "$T"
expect NEG_TAGLINE_NOTAG 1 \
  "ERROR docs/xpu/doc.md:3: lines: vllm/config/cache.py:150 is beyond the end (120 lines) at v0.0.1" \
  "!a git command failed"

# POS_PREDCOL: the second column sits under a header naming the predecessor.
mk_repo
doc <<'EOF'
| Unit | Provenance (predecessor unit) | Gap |
| --- | --- | --- |
| a | `legacy/unit.py`, `VLLM_OLD_NAME` | `vllm/config/cache.py` |
EOF
run --tag "$T"
expect POS_PREDCOL 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 1 citations checked (paths 1, lines 0, env 0, flags 0)" \
  "!ERROR" "!ADVISORY"

mk_repo
doc <<'EOF'
| Unit | Gap | Note |
| --- | --- | --- |
| a | `legacy/unit.py`, `VLLM_OLD_NAME` | `vllm/config/cache.py` |
EOF
run --tag "$T"
expect NEG_PREDCOL 1 \
  "ERROR docs/xpu/doc.md:5: path: legacy/unit.py not found at v0.0.1 or in the fork" \
  "ERROR docs/xpu/doc.md:5: env: VLLM_OLD_NAME not found at v0.0.1" \
  "check_citations: 2 error(s)"

mk_repo
allow '!vllm/config/ghost.py
!old_root.toml'
doc <<'EOF'
`vllm/config/ghost.py` and `old_root.toml` are absent.
EOF
run --tag "$T"
expect POS_ABSENT 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 2 citations checked (paths 2, lines 0, env 0, flags 0)" \
  "!ERROR"

mk_repo
allow '!vllm/config/cache.py
!tool.py'
doc <<'EOF'
`vllm/config/cache.py` and `tool.py` are absent.
EOF
run --tag "$T"
expect NEG_ABSENT 1 \
  "ERROR docs/xpu/doc.md:3: path: vllm/config/cache.py is cited as absent but exists" \
  "ERROR docs/xpu/doc.md:3: path: tool.py is cited as absent but exists"

mk_repo
doc <<'EOF'
```bash
vllm serve --kv-cache-dtype fp8 --fork-flag
git describe --tags --abbrev=0 --match "v[0-9]*"
```
EOF
run --tag "$T"
expect POS_FENCED 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 2 citations checked (paths 0, lines 0, env 0, flags 2)" \
  "!ERROR"

mk_repo
doc <<'EOF'
```bash
vllm serve --bogus-flag
```
EOF
run --tag "$T"
expect NEG_FENCED 1 \
  "ERROR docs/xpu/doc.md:4: flag: --bogus-flag not found at v0.0.1"

mk_repo
doc <<'EOF'
In `vllm/a/` the backend `xpu_attn.py:71`; `arg_utils.py` beside `vllm/engine/arg_utils.py`.
EOF
run --tag "$T"
expect POS_DIRLINE 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 4 citations checked (paths 3, lines 1, env 0, flags 0)" \
  "!ERROR" "!ADVISORY"

mk_repo
doc <<'EOF'
`Qwen/Qwen3.8-27B` and `google/gemma-4-31B-it`
EOF
run --tag "$T"
expect POS_MODELID 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 0 citations checked (paths 0, lines 0, env 0, flags 0)" \
  "!ERROR"

mk_repo
doc <<'EOF'
`vllm/{config,engine}/cache.py:119` and `vllm/config/cache.py::test_x`
EOF
run --tag "$T"
expect POS_BRACE 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 2 citations checked (paths 1, lines 1, env 0, flags 0)" \
  "!ERROR"

mk_repo
mkdir -p "$R/vllm/b"
seq 1 80 >"$R/vllm/b/xpu_attn.py"
git -C "$R" add vllm/b >/dev/null
git -C "$R" commit -qm second
git -C "$R" tag v0.0.3
doc <<'EOF'
`xpu_attn.py`
EOF
run --tag v0.0.3
expect ADV_AMBIG 0 \
  "ADVISORY docs/xpu/doc.md:3: path: xpu_attn.py is ambiguous: 2 files at the tag carry it" \
  "check_citations: 0 error(s), 1 advisory(ies)" "!ERROR"

# DEFAULTTAG: no --tag; HEAD carries v0.0.2, where the file has 200 lines.
mk_repo
doc <<'EOF'
`vllm/config/cache.py:150`
EOF
run
expect DEFAULTTAG 0 \
  "check_citations: 0 error(s), 0 advisory(ies), 1 citations checked (paths 0, lines 1, env 0, flags 0) across 1 document(s), base v0.0.2" \
  "!ERROR"

mk_repo
doc <<'EOF'
`vllm/config/cache.py:119`
EOF
run --tag v9.9.9
expect NOTAG 2 "check_citations: a git command failed; a check did not run"

mk_repo
doc <<'EOF'
`vllm/config/cache.py:119`
EOF
run --nope
expect BADOPTION 2 "usage:"

mk_repo
doc <<'EOF'
`vllm/config/cache.py:119`
EOF
run --tag "$T" --allow "$R/none.allow"
expect NOALLOW 2 "check_citations: allow file unreadable:"

mk_repo
doc <<'EOF'
`vllm/config/cache.py:119`
EOF
run --tag "$T" --docs "$R/none"
expect NODOCS 2 "check_citations: no docs directory at"

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
