#!/bin/bash
# Twin of tools/vllm-xpu/run_ci_tests.sh: the container runtime is a stub that
# records its argument vector, one argument per tab-separated field; the arms
# census the vector the tool actually passes, so an invocation that folds the
# suite name into the script path (one argument holding a space) goes red even
# though every call "ran". Exit 0 = every arm as expected; exit 1 = a deviation.
# The output of a green run is deterministic; two runs are compared byte for
# byte before the tool or this twin is committed.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/run_ci_tests.sh
if [ "${1:-}" = "--script" ]; then
  SCRIPT="${2:?--script needs a path}"
fi
REPO_RUNNER=$SCRIPT

ok=0
bad=0
WORK=$(mktemp -d "${TMPDIR:-/tmp}/ci-tests-twin.XXXXXX")
BIN=$WORK/bin
ST=$WORK/state
mkdir -p "$BIN" "$ST"
trap 'rm -rf "$WORK"' EXIT

# The stub runtime: record the argument vector, then answer from the knobs.
cat >"$BIN/docker" <<'EOF'
#!/bin/bash
{
  printf 'CALL'
  for a in "$@"; do printf '\t%s' "$a"; done
  printf '\n'
} >>"$DOCKER_LOG"
rc=0
if [ -n "${DOCKER_FAIL_SUITE:-}" ]; then
  case " $* " in *" $DOCKER_FAIL_SUITE "*) rc=1 ;; esac
fi
exit "$rc"
EOF
chmod +x "$BIN/docker"

run() {  # run [image] [suite...]: the tool's output in $OUT, its status in $RC; the stub log in $ST/docker.log
  : >"$ST/docker.log"
  local env=(env PATH="$BIN:$PATH" DOCKER_LOG="$ST/docker.log")
  [ -n "${DOCKER_FAIL_SUITE:-}" ] && env+=(DOCKER_FAIL_SUITE="$DOCKER_FAIL_SUITE")
  [ -n "${WORKTREE:-}" ] && env+=(WORKTREE="$WORKTREE")
  OUT=$("${env[@]}" bash "$SCRIPT" "$@" 2>&1)
  RC=$?
}

# The exact tail the runtime must receive: bash, the suite script's path and
# the suite name as THREE separate arguments (a single argument holding a
# space is the defect this twin exists for).
tail_ok() {  # tail_ok <suite>: the stub log holds that exact tail
  local suite=$1
  grep -qF "$(printf 'bash\t.buildkite/scripts/hardware_ci/run-intel-ci-test.sh\t%s' "$suite")" "$ST/docker.log"
}
n_calls() {  # the number of suite calls the stub recorded
  grep -c 'run-intel-ci-test.sh' "$ST/docker.log"
}
n_deselect() {  # the suite calls that carried the deselect in PYTEST_ADDOPTS
  grep -c -F "$(printf -- '-e\tPYTEST_ADDOPTS=%s' "$DESELECT")" "$ST/docker.log"
}
# The deselect the runner carries, read from its own bytes (never retyped),
# and the same node id in upstream's engine job at the base tag.
DESELECT=$(grep -o -E -- '--deselect=[^ "]+' "$REPO_RUNNER" | head -1)

echo "== POS_ARGV: the suite reaches the runtime as its own argument"
run twin-image:stub example v1
if [ "$RC" -eq 0 ] && grep -qF 'run_ci_tests.sh: all suites passed' <<<"$OUT" \
    && tail_ok example && tail_ok v1 && [ "$(n_calls)" -eq 2 ]; then
  echo "POS_ARGV: _OK"
  ok=$((ok + 1))
else
  echo "POS_ARGV: FAIL -- rc=$RC calls=$(n_calls); the output:"
  while IFS= read -r l; do echo "    | $l"; done <<<"$OUT"
  bad=$((bad + 1))
fi

echo "== POS_DESELECT: upstream's engine-job deselect reaches every suite's runtime"
TAG=$(git describe --tags --abbrev=0 2>/dev/null)
n_yaml=0
if [ -n "$DESELECT" ] && [ -n "$TAG" ]; then
  n_yaml=$( { MSYS2_ARG_CONV_EXCL='*' git show "$TAG:.buildkite/intel_jobs/engine_intel.yaml"; } 2>/dev/null \
    | grep -c -F -- "${DESELECT#--deselect=}")
fi
run twin-image:stub example v1
n_des=$(n_deselect)
if [ "$RC" -eq 0 ] && [ -n "$DESELECT" ] && [ "$n_yaml" -eq 1 ] \
    && [ "$n_des" -eq 2 ] && [ "$(n_calls)" -eq 2 ]; then
  echo "POS_DESELECT: _OK tag=$TAG yaml=1"
  ok=$((ok + 1))
else
  echo "POS_DESELECT: FAIL -- rc=$RC deselect=${DESELECT:-none} yaml=$n_yaml deselect_calls=$n_des calls=$(n_calls); the output:"
  while IFS= read -r l; do echo "    | $l"; done <<<"$OUT"
  bad=$((bad + 1))
fi

echo "== POS_WORKTREE: the working-tree mount and PYTHONPATH reach the runtime"
WORKTREE=1
run twin-image:stub graph
WORKTREE=
if [ "$RC" -eq 0 ] && tail_ok graph \
    && grep -qF "$(printf -- '-e\tPYTHONPATH=/vllm-workspace')" "$ST/docker.log" \
    && grep -qF ':/vllm-workspace' "$ST/docker.log"; then
  echo "POS_WORKTREE: _OK"
  ok=$((ok + 1))
else
  echo "POS_WORKTREE: FAIL -- rc=$RC; the output:"
  while IFS= read -r l; do echo "    | $l"; done <<<"$OUT"
  bad=$((bad + 1))
fi

echo "== NEG_SUITE_FAIL: one suite's failure is the tool's failure, the loop continues"
DOCKER_FAIL_SUITE=v1
run twin-image:stub example v1
DOCKER_FAIL_SUITE=
if [ "$RC" -eq 1 ] && grep -qF 'run_ci_tests.sh: at least one suite FAILED' <<<"$OUT" \
    && [ "$(n_calls)" -eq 2 ]; then
  echo "NEG_SUITE_FAIL: _OK"
  ok=$((ok + 1))
else
  echo "NEG_SUITE_FAIL: FAIL -- rc=$RC calls=$(n_calls); the output:"
  while IFS= read -r l; do echo "    | $l"; done <<<"$OUT"
  bad=$((bad + 1))
fi

echo "== NEG_NO_SUITE: the image alone is refused before the device is touched"
run twin-image:stub
if [ "$RC" -eq 2 ] && grep -qF 'name at least one suite' <<<"$OUT" && [ ! -s "$ST/docker.log" ]; then
  echo "NEG_NO_SUITE: _OK"
  ok=$((ok + 1))
else
  echo "NEG_NO_SUITE: FAIL -- rc=$RC; the output:"
  while IFS= read -r l; do echo "    | $l"; done <<<"$OUT"
  bad=$((bad + 1))
fi

echo "== NEG_NO_IMAGE: no image at all is refused with the usage line"
run
if [ "$RC" -ne 0 ] && grep -qF 'usage: run_ci_tests.sh IMAGE SUITE' <<<"$OUT" && [ ! -s "$ST/docker.log" ]; then
  echo "NEG_NO_IMAGE: _OK"
  ok=$((ok + 1))
else
  echo "NEG_NO_IMAGE: FAIL -- rc=$RC; the output:"
  while IFS= read -r l; do echo "    | $l"; done <<<"$OUT"
  bad=$((bad + 1))
fi

echo "== DEFECT_SINGLE_ARG: a tool that folds the suite into the script path is seen"
# The copy restores the single-argument invocation; the count assertion pins
# the substitution to exactly that line. The calls still happen and the tool
# still exits 0 over the stubs -- the argument census alone sees the defect.
# shellcheck disable=SC2016
sed -e 's#^    bash .buildkite/scripts/hardware_ci/run-intel-ci-test.sh "\$SUITE" || rc=1$#    bash ".buildkite/scripts/hardware_ci/run-intel-ci-test.sh $SUITE" || rc=1#' \
  "$REPO_RUNNER" >"$WORK/single_arg.sh"
# shellcheck disable=SC2016
n_single=$(grep -cF 'bash ".buildkite/scripts/hardware_ci/run-intel-ci-test.sh $SUITE"' "$WORK/single_arg.sh")
if cmp -s "$REPO_RUNNER" "$WORK/single_arg.sh" || [ "$n_single" -ne 1 ]; then
  echo "DEFECT_SINGLE_ARG: FAIL -- the copy carries the single-argument form $n_single times, expected 1"
  bad=$((bad + 1))
else
  SCRIPT="$WORK/single_arg.sh"
  run twin-image:stub example v1
  SCRIPT=$REPO_RUNNER
  if [ "$RC" -eq 0 ] && [ "$(n_calls)" -eq 2 ] && ! tail_ok example; then
    echo "DEFECT_SINGLE_ARG_CENSUS: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_SINGLE_ARG_CENSUS: FAIL -- rc=$RC calls=$(n_calls); the census did not see the folded argument"
    bad=$((bad + 1))
  fi
fi

echo "== DEFECT_NO_DESELECT: a runner without the passthrough is seen"
# The copy drops the explicit PYTEST_ADDOPTS argument; the count assertion
# pins the deletion to exactly that line. The tool still exits 0 over the
# stubs -- the argument census alone sees the defect.
# shellcheck disable=SC2016
passthrough='    -e "PYTEST_ADDOPTS=$PYTEST_ADDOPTS"'
grep -v -F -x -- "$passthrough \\" "$REPO_RUNNER" >"$WORK/no_deselect.sh"
n_dropped=$(( $(grep -c '' "$REPO_RUNNER") - $(grep -c '' "$WORK/no_deselect.sh") ))
if cmp -s "$REPO_RUNNER" "$WORK/no_deselect.sh" || [ "$n_dropped" -ne 1 ]; then
  echo "DEFECT_NO_DESELECT: FAIL -- the copy differs by $n_dropped lines, expected 1"
  bad=$((bad + 1))
else
  SCRIPT="$WORK/no_deselect.sh"
  run twin-image:stub example v1
  SCRIPT=$REPO_RUNNER
  n_des=$(n_deselect)
  if [ "$RC" -eq 0 ] && [ "$(n_calls)" -eq 2 ] && [ "$n_des" -eq 0 ]; then
    echo "DEFECT_NO_DESELECT_CENSUS: _OK"
    ok=$((ok + 1))
  else
    echo "DEFECT_NO_DESELECT_CENSUS: FAIL -- rc=$RC calls=$(n_calls) deselect_calls=$n_des; the census did not see the missing passthrough"
    bad=$((bad + 1))
  fi
fi

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
