#!/bin/bash
# tools/vllm-xpu/xpu_trace_summary_twin.sh -- twin of xpu_trace_summary.py.
#
# Runs the real summarizer end to end over synthetic Chrome JSON traces,
# plain and gzipped, so every reading it makes is exercised on bytes whose
# numbers are known, and with the defects it exists for (a trace without
# a step annotation, a trace it cannot read); its exit status is checked
# each time. The traces live in a temporary directory and are removed on
# exit; nothing here touches this repository's files.
#
#   tools/vllm-xpu/xpu_trace_summary_twin.sh [--script <path>]
#
# --script points the twin at other bytes (a variant with one reading
# missing, to show that the twin sees the defect); the default is the
# repository's own tools/vllm-xpu/xpu_trace_summary.py. PYTHON names the
# interpreter (default: python). The summarizer needs the standard library
# only, and so does the twin.
#
# Every arm's verdict reads the same projection of the JSON record (the
# trace's name is not part of it: the plain and the gzipped forms of one
# trace must project identically), written by a small reader the twin runs
# beside the traces:
#   POS_GZ           three steps over a device process kineto names: the
#                    spans, the device busy (the union of the intervals),
#                    the device duration (their sum), the gaps, the sample
#                    annotation, the census, the top names
#   POS_PLAIN        the plain form of the same trace: the same projection
#   POS_CATFALL      the same events without the device process's metadata:
#                    the device events classed by category alone, the
#                    readings unchanged
#   POS_UNION        overlapping device intervals: busy is the union, never
#                    the sum
#   POS_BOUNDS       a device event at the span's end is outside it
#   POS_DETAILED     the detailed annotation form is a step
#   POS_STACKED      python_function events are the stack census
#   POS_FORTY        forty steps: the decode budget, every row in the table
#   POS_MD           the Markdown carries the step rows and the tables
#   NEG_NOSTEPS      a trace without a step annotation: exit 1, the record
#                    still written
#   NEG_SAMPLE_ONLY  a sample annotation alone is no step: exit 1
#   NEG_ABSENT       a missing trace: exit 2
#   NEG_BADGZ        a file that is not gzip: exit 2
#   NEG_BADJSON      a file that is not JSON: exit 2
# Before the arms, a static gate over this script's own bytes: the default
# script path is the repository's summarizer, named once; and the twin's
# projection reader parses.
# Exit 0 = every arm as expected; exit 1 = an arm deviated. The output of
# a green run is deterministic, so two runs are compared byte for byte
# before the summarizer or this twin is committed (L19).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
SCRIPT=tools/vllm-xpu/xpu_trace_summary.py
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

# the projection reader: the JSON record's readings as fixed lines
cat >"$WORK/project.py" <<'PY'
import json
import sys

d = json.load(open(sys.argv[1], encoding="utf-8"))
print("steps=%d" % d["steps"])
print("events=%d/%d" % (d["events"]["complete"], d["events"]["total"]))
print("python_function=%d" % d["census"]["python_function"])
print("device=%d/%d" % (d["device"]["by_metadata"], d["device"]["by_cat_only"]))
print("device_cats=%s" % ",".join("%s:%d" % (k, v) for k, v in sorted(d["device"]["cats"].items())))
print("cats=%s" % ",".join("%s:%d" % (k, v["count"]) for k, v in sorted(d["census"]["by_cat"].items())))
print("sample_annotations=%d" % d["sample_annotations"])
for key in sorted(d["totals"]):
    print("totals.%s=%s" % (key, d["totals"][key]))
for row in d["step_table"]:
    print("step %d dur=%s ctx=%s/%s gen=%s/%s dev=%s dur=%s busy=%s gap=%s" % (
        row["i"], row["dur_us"], row["ctx_req"], row["ctx_tok"], row["gen_req"], row["gen_tok"],
        row["device_events"], row["device_dur_us"], row["device_busy_us"], row["gap_us"]))
for row in d["census"]["top_names"][:6] + d["top_device"][:3] + d["top_host"][:2]:
    print("top %s|%s|%d|%s" % (row["key"][0], row["key"][1], row["count"], row["dur_us"]))
PY
"$PYTHON" -m py_compile "$WORK/project.py" || {
  echo "READER: FAIL -- the projection reader does not parse"
  exit 2
}

# the synthetic traces, written by one builder: mk_trace <file> <form> [gz]
#   meta     a device process kineto names (GPU 0), three steps
#   catfall  the same events, the device process unnamed
#   union    one step, overlapping device intervals
#   bounds   one step, a device event at the span's end
#   detailed one step in the detailed annotation form
#   stacked  one step with python_function events
#   forty    forty steps
#   nosteps  device events and host ops, no step annotation
#   sample   one sample annotation, no step
mk_trace() {  # mk_trace <file> <form> [gz]
  "$PYTHON" - "$1" "$2" "${3:-}" <<'PY'
import gzip
import json
import sys

path, form, gz = sys.argv[1], sys.argv[2], sys.argv[3]
ev = []


def meta(pid, name, labels):
    ev.append({"ph": "M", "name": "process_name", "pid": pid, "args": {"name": name}})
    ev.append({"ph": "M", "name": "process_labels", "pid": pid, "args": {"labels": labels}})


def x(cat, name, pid, tid, ts, dur):
    ev.append({"ph": "X", "cat": cat, "name": name, "pid": pid, "tid": tid, "ts": ts, "dur": dur})


meta(1, "python", "CPU")
if form in ("meta", "union", "bounds", "detailed", "stacked", "forty"):
    meta(7, "GPU 0", "GPU 0")
else:
    # the unnamed device process: its events class by category alone
    meta(7, "python", "CPU")


def step(t, span, c, g, form_="simple"):
    if form_ == "detailed":
        name = ("execute_%d_context_%d(sq10sk100sqsq100sqsk1000)"
                "_generation_%d(sq4sk40sqsq16sqsk160)") % (c * 10, c, g)
    else:
        name = "execute_context_%d(%d)_generation_%d(%d)" % (c, c * 80, g, g)
    x("user_annotation", name, 1, 1, t, span)
    x("cpu_op", "aten::mm", 1, 1, t + 10, 200)
    x("cpu_op", "aten::linear", 1, 1, t + 20, 100)
    x("kernel", "graph replay", 7, 1, t + 50, 600)
    x("kernel", "allreduce", 7, 2, t + 650, 100)
    x("kernel", "copy", 7, 2, t + 700, 50)


if form in ("meta", "catfall"):
    t = 100
    for c, g in [(0, 4), (0, 4), (1, 8)]:
        step(t, 900, c, g)
        t += 1000
    x("user_annotation", "sample_tokens", 1, 1, t + 10, 5)
elif form == "union":
    x("user_annotation", "execute_context_0(0)_generation_4(4)", 1, 1, 0, 1000)
    x("kernel", "a", 7, 1, 0, 600)
    x("kernel", "b", 7, 2, 500, 300)
    x("kernel", "c", 7, 2, 800, 50)
elif form == "bounds":
    x("user_annotation", "execute_context_0(0)_generation_4(4)", 1, 1, 1000, 900)
    x("kernel", "before", 7, 1, 900, 50)      # ends inside, starts before: outside
    x("kernel", "last", 7, 1, 1899.5, 1)      # starts inside
    x("kernel", "at end", 7, 1, 1900, 50)     # at the span's end: outside
    x("kernel", "after", 7, 1, 1950, 10)
elif form == "detailed":
    step(0, 900, 2, 4, "detailed")
elif form == "stacked":
    x("user_annotation", "execute_context_0(0)_generation_4(4)", 1, 1, 0, 1000)
    x("cpu_op", "aten::mm", 1, 1, 10, 100)
    x("python_function", "forward", 1, 2, 5, 300)
    x("python_function", "execute_model", 1, 2, 2, 990)
    x("kernel", "graph replay", 7, 1, 50, 600)
elif form == "forty":
    for i in range(40):
        x("user_annotation", "execute_context_0(0)_generation_1(4)", 1, 1, 1000 * i, 900)
        x("kernel", "graph replay", 7, 1, 1000 * i + 50, 600 + 10 * i)
elif form == "nosteps":
    x("cpu_op", "aten::mm", 1, 1, 10, 100)
    x("kernel", "graph replay", 7, 1, 50, 600)
elif form == "sample":
    x("user_annotation", "sample_tokens", 1, 1, 10, 5)
    x("kernel", "k", 7, 1, 20, 5)

data = json.dumps({"traceEvents": ev, "otherData": {"with_profile": "vllm"}})
if gz:
    with gzip.open(path, "wt", encoding="utf-8") as handle:
        handle.write(data)
else:
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(data)
PY
}

show_out() {  # the captured output, indented, under a failing arm's verdict line
  local l
  while IFS= read -r l; do
    echo "    | $l"
  done <<<"$OUT"
}

run() {  # run <trace file>: the summarizer's output and the record's projection in $OUT, its status in $RC
  local out_json="$WORK/out.json" out_md="$WORK/out.md"
  rm -f "$out_json" "$out_md"
  OUT=$("$PYTHON" "$SCRIPT" "$1" --out "$out_json" --md "$out_md" 2>&1)
  RC=$?
  if [ -s "$out_json" ]; then
    OUT+=$'\n'"$("$PYTHON" "$WORK/project.py" "$out_json" 2>&1)"
    OUT+=$'\n'"$(grep -E '^\| (1|40) \|' "$out_md" | head -2)"
    OUT+=$'\n'"md_tables=$(grep -c -E '^\| --- ' "$out_md")"
  fi
  OUT+=$'\n'"exists=$([ -s "$out_json" ] && echo json || echo none)/$([ -s "$out_md" ] && echo md || echo none)"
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
    if [ "${line:0:1}" = '!' ]; then
      if grep -q -F -- "${line:1}" <<<"$OUT"; then
        echo "$label: FAIL -- holds the forbidden line: ${line:1}"
        show_out
        miss=1
      fi
    elif ! grep -q -F -- "$line" <<<"$OUT"; then
      echo "$label: FAIL -- missing the line: $line"
      show_out
      miss=1
    fi
  done
  if [ "$miss" -eq 0 ]; then
    echo "$label: ok"
    ok=$((ok + 1))
  else
    bad=$((bad + 1))
  fi
}

# the static gates over this script's own bytes
if grep -q -E '^SCRIPT=tools/vllm-xpu/xpu_trace_summary\.py$' "$0" \
  && [ "$(grep -c -E '^SCRIPT=' "$0")" -eq 1 ]; then
  echo "STATIC_DEFAULT: ok"
  ok=$((ok + 1))
else
  echo "STATIC_DEFAULT: FAIL -- the default script path"
  bad=$((bad + 1))
fi

# ---- the arms ---------------------------------------------------------------
T="$WORK/traces"
mkdir -p "$T"

mk_trace "$T/meta.pt.trace.json.gz" meta gz
run "$T/meta.pt.trace.json.gz"
expect POS_GZ 0 \
  "steps=3" "events=19/23" "python_function=0" "device=9/0" "device_cats=kernel:9" \
  "cats=cpu_op:6,kernel:9,user_annotation:4" "sample_annotations=1" \
  "step 1 dur=900.0 ctx=0/0 gen=4/4 dev=3 dur=750.0 busy=700.0 gap=100.0" \
  "step 2 dur=900.0 ctx=0/0 gen=4/4 dev=3 dur=750.0 busy=700.0 gap=100.0" \
  "step 3 dur=900.0 ctx=1/80 gen=8/8 dev=3 dur=750.0 busy=700.0 gap=None" \
  "totals.mean_period_us=1000.0" "totals.median_period_us=1000.0" \
  "totals.min_period_us=1000.0" "totals.max_period_us=1000.0" \
  "totals.mean_span_us=900.0" "totals.mean_device_busy_us=700.0" \
  "totals.busy_fraction_of_period=0.7" "totals.mean_gap_us=100.0" \
  "totals.max_gap_us=100.0" "totals.device_events_per_step=3.0" \
  "top kernel|graph replay|3|1800.0" \
  "top user_annotation|execute_context_0(0)_generation_4(4)|2|1800.0" \
  "top user_annotation|execute_context_1(80)_generation_8(8)|1|900.0" \
  "top cpu_op|aten::mm|3|600.0" "top cpu_op|aten::linear|3|300.0" \
  "top kernel|allreduce|3|300.0" "top kernel|copy|3|150.0" \
  "| 1 | 100.0 | 900.0 | 0 | 0 | 4 | 4 | 3 | 750.0 | 700.0 | 100.0 |" \
  "md_tables=5" "exists=json/md"

mk_trace "$T/meta.json" meta
run "$T/meta.json"
expect POS_PLAIN 0 \
  "steps=3" "events=19/23" "device=9/0" \
  "step 1 dur=900.0 ctx=0/0 gen=4/4 dev=3 dur=750.0 busy=700.0 gap=100.0" \
  "step 3 dur=900.0 ctx=1/80 gen=8/8 dev=3 dur=750.0 busy=700.0 gap=None" \
  "totals.busy_fraction_of_period=0.7" "top kernel|graph replay|3|1800.0" \
  "md_tables=5" "exists=json/md"

mk_trace "$T/catfall.pt.trace.json" catfall
run "$T/catfall.pt.trace.json"
expect POS_CATFALL 0 \
  "steps=3" "device=0/9" "device_cats=kernel:9" \
  "step 1 dur=900.0 ctx=0/0 gen=4/4 dev=3 dur=750.0 busy=700.0 gap=100.0" \
  "top kernel|graph replay|3|1800.0" "top cpu_op|aten::mm|3|600.0"

mk_trace "$T/union.pt.trace.json" union
run "$T/union.pt.trace.json"
expect POS_UNION 0 \
  "steps=1" "step 1 dur=1000.0 ctx=0/0 gen=4/4 dev=3 dur=950.0 busy=850.0 gap=None" \
  "totals.mean_device_busy_us=850.0" "totals.busy_fraction_of_period=None" \
  "totals.mean_period_us=None"

mk_trace "$T/bounds.pt.trace.json" bounds
run "$T/bounds.pt.trace.json"
expect POS_BOUNDS 0 \
  "steps=1" "step 1 dur=900.0 ctx=0/0 gen=4/4 dev=1 dur=1.0 busy=1.0 gap=None"

mk_trace "$T/detailed.pt.trace.json" detailed
run "$T/detailed.pt.trace.json"
expect POS_DETAILED 0 \
  "steps=1" "step 1 dur=900.0 ctx=2/0 gen=4/0 dev=3 dur=750.0 busy=700.0 gap=None"

mk_trace "$T/stacked.pt.trace.json" stacked
run "$T/stacked.pt.trace.json"
expect POS_STACKED 0 \
  "steps=1" "python_function=2" "cats=cpu_op:1,kernel:1,python_function:2,user_annotation:1" \
  "step 1 dur=1000.0 ctx=0/0 gen=4/4 dev=1 dur=600.0 busy=600.0 gap=None" \
  "top user_annotation|execute_context_0(0)_generation_4(4)|1|1000.0" \
  "top python_function|execute_model|1|990.0" "top python_function|forward|1|300.0"

# The Markdown code span is literal: its backticks must not expand.
# shellcheck disable=SC2016
if [ "$(grep -cF '| python_function | `execute_model` | 1 |' "$WORK/out.md" || true)" -eq 2 ]; then
  echo "POS_MD_CODE_SPAN: ok"
  ok=$((ok + 1))
else
  echo "POS_MD_CODE_SPAN: FAIL -- identifier cells are not code spans in both name tables"
  bad=$((bad + 1))
fi

mk_trace "$T/forty.pt.trace.json.gz" forty gz
run "$T/forty.pt.trace.json.gz"
expect POS_FORTY 0 \
  "steps=40" "sample_annotations=0" "device=40/0" \
  "step 1 dur=900.0 ctx=0/0 gen=1/4 dev=1 dur=600.0 busy=600.0 gap=100.0" \
  "step 39 dur=900.0 ctx=0/0 gen=1/4 dev=1 dur=980.0 busy=980.0 gap=100.0" \
  "step 40 dur=900.0 ctx=0/0 gen=1/4 dev=1 dur=990.0 busy=990.0 gap=None" \
  "totals.mean_period_us=1000.0" "totals.max_gap_us=100.0" \
  "totals.mean_device_busy_us=795.0" \
  "| 1 | 0.0 | 900.0 | 0 | 0 | 1 | 4 | 1 | 600.0 | 600.0 | 100.0 |" \
  "| 40 | 39000.0 | 900.0 | 0 | 0 | 1 | 4 | 1 | 990.0 | 990.0 | last |" \
  "md_tables=5"

if grep -q -E '^## Steps$' "$WORK/out.md" \
  && grep -q -E '^\| Category \| Name \| Count \| Duration \(ms\) \|$' "$WORK/out.md" \
  && grep -q -E '^python_function events: 0\.$' "$WORK/out.md" \
  && [ "$(grep -c -E '^\| [0-9]+ \| [0-9.]+ \| ' "$WORK/out.md")" -eq 40 ] \
  && [ "$(grep -c -E '^\| [0-9]+ \|.*\| last \|$' "$WORK/out.md")" -eq 1 ] \
  && [ "$(grep -c -E '\| 100\.0 \|$' "$WORK/out.md")" -eq 39 ]; then
  echo "POS_MD: ok"
  ok=$((ok + 1))
else
  echo "POS_MD: FAIL -- the Markdown of the forty-step record"
  bad=$((bad + 1))
fi

mk_trace "$T/nosteps.pt.trace.json" nosteps
run "$T/nosteps.pt.trace.json"
expect NEG_NOSTEPS 1 "no step annotation" "steps=0" "device=0/1" "exists=json/md"

mk_trace "$T/sample.pt.trace.json" sample
run "$T/sample.pt.trace.json"
expect NEG_SAMPLE_ONLY 1 "no step annotation" "steps=0" "sample_annotations=1" '!step 1'

run "$T/absent.pt.trace.json"
expect NEG_ABSENT 2 "unreadable absent.pt.trace.json:" "exists=none/none"

printf 'not gzip\n' >"$T/bad.pt.trace.json.gz"
run "$T/bad.pt.trace.json.gz"
expect NEG_BADGZ 2 "unreadable bad.pt.trace.json.gz: Not a gzipped file" "exists=none/none"

printf '{"traceEvents": [\n' >"$T/badjson.pt.trace.json"
run "$T/badjson.pt.trace.json"
expect NEG_BADJSON 2 "unreadable badjson.pt.trace.json" "exists=none/none"

echo "TWIN: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
