#!/bin/bash
# Manage the fork's patch series: the commits on top of an upstream release
# tag that change upstream code -- the whole delta a clean upstream checkout
# needs in order to become this fork.
#
#   tools/vllm-xpu/patch_series.sh gen <base-tag>     write patches/*.patch
#   tools/vllm-xpu/patch_series.sh verify <base-tag>  prove the series
#
# gen: `git format-patch` of <base-tag>..HEAD restricted to the product paths
#   (everything except the fork's own directories), so governance-only commits
#   are left out. One numbered patch per commit, in commit order.
#
# verify: each proof fails the run when it does not hold.
#   1. history: <base-tag>..HEAD is linear (no merge commits);
#   2. no mixed commit: every commit touches either only fork paths or only
#      product paths -- a mixed commit cannot be split, so the series would
#      carry governance or the repository would lose it. The one historical
#      mixed commit is pinned by full sha in patch_series.allow (the file's
#      own record holds the cause); an allowed sha is still reported, on the
#      known line, and only a commit the mixed rule already caught can be
#      allowed. A future mixed commit is still a defect, reported and red;
#   3. subjects: every series commit starts with a bracketed tag, the
#      convention upstream's PR titles and commits follow;
#   4. reproducibility: regenerating the series reproduces patches/ byte for
#      byte (skipped when patches/ is absent);
#   5. applicability: the series applies with `git am` onto <base-tag> in a
#      temporary worktree, and the result equals HEAD on the product paths.
#
# Fork paths (never part of the series): docs/xpu/, tools/vllm-xpu/, results/,
# patches/.
set -euo pipefail
REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$REPO_ROOT"
# The mixed rule's pinned exceptions, resolved before any cd changes the
# relative path BASH_SOURCE was invoked under.
ALLOW_FILE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/patch_series.allow

if [ $# -lt 2 ]; then
  echo "usage: patch_series.sh gen|verify <base-tag> (an upstream release tag, e.g. v0.36.0)" >&2
  exit 2
fi
CMD="$1"
BASE="$2"
SERIES_DIR=patches
FORK_PATHS=(docs/xpu tools/vllm-xpu results patches)
EXCLUDES=()
for p in "${FORK_PATHS[@]}"; do
  EXCLUDES+=(":(exclude)$p")
done

git rev-parse -q --verify "refs/tags/$BASE" >/dev/null || {
  echo "patch_series.sh: tag $BASE not found" >&2
  exit 2
}

is_fork_path() {
  local p
  for p in "${FORK_PATHS[@]}"; do
    case "$1" in
      "$p"/*) return 0 ;;
    esac
  done
  return 1
}

series_files() {  # product paths a commit touches -> "fork" or "product" classification
  local f
  git diff-tree --no-commit-id --name-only -r --no-renames "$1" |
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      if is_fork_path "$f"; then echo fork; else echo product; fi
    done | LC_ALL=C sort -u
}

format_series() {  # format_series <out-dir>
  # --no-signature drops the git-version footer so the bytes do not depend on
  # the git that generated them.
  git format-patch --quiet --no-signature -o "$1" "$BASE"..HEAD -- . "${EXCLUDES[@]}"
}

check_history() {
  local merges
  merges=$(git rev-list --merges "$BASE"..HEAD | wc -l)
  if [ "$merges" -ne 0 ]; then
    echo "FAIL history: $merges merge commit(s) in $BASE..HEAD; keep the series linear"
    return 1
  fi
  echo "ok   history: linear, $(git rev-list --count "$BASE"..HEAD) commit(s) on $BASE"
}

allowed_mixed() {  # allowed_mixed <commit>: the commit's full sha is pinned in patch_series.allow
  local full line
  [ -f "$ALLOW_FILE" ] || return 1
  full=$(git rev-parse "$1") || return 1
  while IFS= read -r line; do
    case "$line" in '' | \#*) continue ;; esac
    if [ "$line" = "$full" ]; then return 0; fi
  done <"$ALLOW_FILE"
  return 1
}

check_mixed_and_subjects() {
  local c kinds subject bad=0 known=0
  while IFS= read -r c; do
    kinds=$(series_files "$c")
    case "$kinds" in
      *fork*product* | *product*fork*)
        if allowed_mixed "$c"; then
          known=$((known + 1))
          echo "known mixed: $c $(git log -1 --format=%s "$c")"
        else
          echo "FAIL mixed:   $c $(git log -1 --format=%s "$c")"
          bad=1
        fi
        ;;
    esac
    if [ "$kinds" = product ]; then
      subject=$(git log -1 --format=%s "$c")
      # The tag is matched with bracket expressions. Bash consumes the
      # backslash of `\]` in an unquoted `[[ =~ ]]` pattern word, so
      # an escaped bracket is not written the way it is processed; `[[]` and
      # `[]]` are, and a mistyped bracket in a pattern fails every subject.
      if ! [[ "$subject" =~ ^[[][A-Za-z0-9/]+[]] ]]; then
        echo "FAIL subject: $c '$subject' lacks a bracketed tag"
        bad=1
      fi
    fi
  done < <(git rev-list --reverse "$BASE"..HEAD)
  if [ "$bad" -eq 0 ]; then
    if [ "$known" -gt 0 ]; then
      echo "ok   commits: no unallowed mixed commit ($known known), every series subject tagged"
    else
      echo "ok   commits: no mixed commit, every series subject tagged"
    fi
  fi
  return "$bad"
}

check_reproducible() {
  local tmp
  [ -d "$SERIES_DIR" ] || {
    echo "skip reproducible: no $SERIES_DIR/ directory"
    return 0
  }
  tmp=$(mktemp -d)
  format_series "$tmp"
  if diff -r "$tmp" "$SERIES_DIR"; then
    echo "ok   reproducible: $SERIES_DIR/ matches a fresh generation"
    rm -rf "$tmp"
    return 0
  fi
  rm -rf "$tmp"
  echo "FAIL reproducible: $SERIES_DIR/ is stale; regenerate it"
  return 1
}

check_applicable() {
  local tmp wt
  tmp=$(mktemp -d)
  wt="$tmp/worktree"
  trap 'git worktree remove --force "$wt" >/dev/null 2>&1 || true; rm -rf "$tmp"' RETURN
  format_series "$tmp/series"
  if ! ls "$tmp/series"/*.patch >/dev/null 2>&1; then
    echo "ok   applicable: empty series (no product commits on $BASE)"
    return 0
  fi
  git worktree add --detach --quiet "$wt" "refs/tags/$BASE"
  if ! git -C "$wt" am --quiet "$tmp/series"/*.patch; then
    git -C "$wt" am --abort || true
    echo "FAIL applicable: git am did not apply the series onto $BASE"
    return 1
  fi
  # The fork tree also carries fork-only files; compare the product paths.
  local wt_tree diffout
  wt_tree=$(git -C "$wt" rev-parse 'HEAD^{tree}')
  diffout=$(git diff --name-only "$wt_tree" HEAD -- . "${EXCLUDES[@]}")
  if [ -z "$diffout" ]; then
    echo "ok   applicable: series applies on $BASE and reproduces HEAD on product paths"
    return 0
  fi
  echo "FAIL applicable: product paths differ after git am:"
  echo "$diffout"
  return 1
}

case "$CMD" in
  gen)
    mkdir -p "$SERIES_DIR"
    rm -f "$SERIES_DIR"/*.patch
    format_series "$SERIES_DIR"
    echo "patch_series.sh: $(find "$SERIES_DIR" -maxdepth 1 -name '*.patch' | wc -l) patch(es) -> $SERIES_DIR/ (base $BASE)"
    ;;
  verify)
    rc=0
    check_history || rc=1
    check_mixed_and_subjects || rc=1
    check_reproducible || rc=1
    check_applicable || rc=1
    if [ "$rc" -eq 0 ]; then
      echo "patch_series.sh: VERIFY OK ($BASE..HEAD)"
    else
      echo "patch_series.sh: VERIFY FAILED ($BASE..HEAD)" >&2
    fi
    exit "$rc"
    ;;
  *)
    echo "patch_series.sh: unknown command '$CMD' (gen|verify)" >&2
    exit 2
    ;;
esac
