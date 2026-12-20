#!/bin/bash
# tools/vllm-xpu/leak_sweep.sh -- publishing-hygiene gate for this fork.
#
# Scans the bytes that can be pushed for material that must never reach
# a remote: private host addresses, credentials, private identities.
# Exit 0 = clean; exit 1 = hits (each printed); exit 2 = a pass did not
# run (a scan error: the gate proves nothing, fix it first). Run before
# every push and again after every `git add -f` of ignored files.
#
# SCOPE: only this fork's own bytes -- files that differ from the
# nearest upstream release tag (the base of the patch series) plus every
# untracked non-ignored file. The upstream tree is public already and
# is not re-swept (its placeholder addresses would only add noise).
#
# Three passes:
#   tracked   -- fork-changed tracked files in the working tree
#   untracked -- untracked, non-ignored files (the next commit)
#   staged    -- the index: the pushable truth at commit time
#
# PATTERNS: the generic set lives below (RFC1918, root@host, private
# keys, sshpass, password assignments, token prefixes). Site-specific
# patterns (a lab subnet, names, host names) NEVER live in a tracked
# file: put them in tools/vllm-xpu/leak_sweep.local (untracked, excluded
# from git), one extended regex per line; `#` starts a comment.
# False positives with a reason go in tools/vllm-xpu/leak_sweep.allow
# (pattern name <TAB> path ERE <TAB> reason per line: one pattern, one
# file, so a real leak under any other pattern still fires).
#
# Notes:
# - Private addresses are matched with numeric octets only, so a
#   redaction token such as 10.0.0.REDACTED does not self-trigger.
# - Generic public IPv4 is NOT matched: dotted-quad version strings
#   are indistinguishable from it by shape; check one explicitly if
#   the need ever arises.
# - The fork scope can outrun one command line (Windows caps it at
#   32,767 characters): every pass scans it in batches of paths
#   (BATCH_CHARS below), and a batch that fails to run is a scan error.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2

ALLOW=tools/vllm-xpu/leak_sweep.allow
LOCAL=tools/vllm-xpu/leak_sweep.local
# A fork release tag (rel/xpu-...) is never the base: the scope stays
# "everything since the upstream tag".
BASE=$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null || true)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fail=0
scanerr=0
total=0

NAMES=(rfc1918 root-at-host private-key sshpass password-assign token-prefix)
ERES=(
  '(^|[^0-9.])(10\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}|192\.168\.[0-9]{1,3}\.[0-9]{1,3}|172\.(1[6-9]|2[0-9]|3[01])\.[0-9]{1,3}\.[0-9]{1,3})'
  'root@[0-9]{1,3}\.'
  'BEGIN [A-Z0-9 ]*PRIVATE KEY'
  'sshpass'
  '(PASSWORD|PASSWD)=[^ "$]+'
  '(ghp_|gho_|AKIA|ASIA)[A-Za-z0-9]{16,}'
)
if [ -f "$LOCAL" ]; then
  while IFS= read -r line; do
    case "$line" in ''|'#'*) continue ;; esac
    NAMES+=("local")
    ERES+=("$line")
  done < "$LOCAL"
fi

scope_file() {  # $1 = tracked|staged -> NUL-separated fork-changed pathspec in $TMP/paths
  if [ -n "$BASE" ]; then
    if [ "$1" = staged ]; then
      git diff --cached --name-only "$BASE" --
    else
      git diff --name-only "$BASE" --
    fi | LC_ALL=C sort >"$TMP/changed"
    git ls-files | LC_ALL=C sort >"$TMP/present"
    comm -12 "$TMP/changed" "$TMP/present" | tr '\n' '\0' >"$TMP/paths"
  else
    git ls-files -z >"$TMP/paths"
  fi
}

# One git grep takes its pathspecs on the command line only (it has no
# --pathspec-from-file option), and Windows caps one command line at 32,767
# characters. The first bank put the fork scope over it: 439 files, 32.6 KiB
# of paths, and the longest pattern made bash refuse the command (exit 126) --
# a scan error and never "clean", but a gate that could not read its own bank.
# The list is read here and walked in batches of at most BATCH_CHARS
# characters of paths: half the cap, room for any pattern.
BATCH_CHARS=16000

scan() {  # scan <mode> <ERE> -> emits path:line:match; exit 0 a match, 1 none, 2+ an error
  local -a paths=() batch=()
  local batched=0 status=1 p
  case "$1" in
    untracked) git ls-files --others --exclude-standard -z >"$TMP/paths" ;;
    staged | tracked) scope_file "$1" ;;
  esac
  [ -s "$TMP/paths" ] || return 1
  mapfile -d '' -t paths <"$TMP/paths"
  for p in "${paths[@]}"; do
    batch+=("$p") batched=$((batched + ${#p} + 1))
    [ "$batched" -lt "$BATCH_CHARS" ] || scan_batch "$1" "$2" || return "$?"
  done
  [ "${#batch[@]}" -eq 0 ] || scan_batch "$1" "$2" || return "$?"
  return "$status"
}

scan_batch() {  # scan_batch <mode> <ERE>: one git grep over the paths held in `batch`, then empties it; a match records status 0, a failed scan returns its status
  local rc=0
  case "$1" in
    staged) git grep --cached -nI -E -e "$2" -- "${batch[@]}" ;;
    tracked) git grep -nI -E -e "$2" -- "${batch[@]}" ;;
    untracked) git grep --no-index -nI -E -e "$2" -- "${batch[@]}" ;;
  esac || rc=$?
  batch=() batched=0
  [ "$rc" -le 1 ] || return "$rc"
  [ "$rc" -eq 0 ] && status=0
  return 0
}

sweep() {  # sweep <name> <ERE> <mode>
  local name="$1" pat="$2" mode="$3" hit allowed path rc aname
  scan "$mode" "$pat" >"$TMP/hits"; rc=$?
  if [ "$rc" -gt 1 ]; then
    # git grep: 0 a match, 1 no match, anything higher a failed scan. A
    # failed scan is never "clean".
    echo "leak_sweep: SCAN ERROR [$mode:$name] rc=$rc -- this pass did not run; do not push."
    scanerr=1
    return
  fi
  while IFS= read -r hit; do
    [ -z "$hit" ] && continue
    path="${hit%%:*}"
    allowed=""
    if [ -f "$ALLOW" ]; then
      while IFS=$'\t' read -r aname are reason; do
        case "$aname" in ''|'#'*) continue ;; esac
        if [[ "$aname" == "$name" && "$path" =~ $are ]]; then allowed="$reason"; break; fi
      done <"$ALLOW"
    fi
    if [ -n "$allowed" ]; then
      echo "ALLOWED [$name] $hit   # $allowed"
    else
      echo "HIT     [$mode:$name] $hit"
      fail=1
      total=$((total + 1))
    fi
  done <"$TMP/hits"
}

for mode in tracked untracked staged; do
  for i in "${!NAMES[@]}"; do
    sweep "${NAMES[$i]}" "${ERES[$i]}" "$mode"
  done
done

if [ "$scanerr" -ne 0 ]; then
  echo "leak_sweep: a pass did not run (${total} hit(s) seen before that); the result is not a result. Fix the sweep."
  exit 2
fi
if [ "$fail" -ne 0 ]; then
  echo "leak_sweep: $total hit(s) -- scrub, or allowlist with a reason; do not push."
  exit 1
fi
echo "leak_sweep: clean (tracked + untracked + staged passes; base ${BASE:-<none>})."
