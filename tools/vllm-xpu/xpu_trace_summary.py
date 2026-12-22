# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Summarize one vLLM worker trace: the torch profiler's Chrome JSON.

P2.2 reads where a serving step's time goes around the graph. The tag's
own profiler writes one trace per worker (the tensorboard trace handler's
Chrome JSON, gzipped by default); this tool reads a trace with the
standard library and `regex`, vLLM's runtime dependency at the tag
(`requirements/common.txt`), so it runs on the image's own python inside
the image under test (the trace's format is that image's torch's), and
writes a JSON record and a Markdown table beside the trace.

What it reads:

census
    Every complete event by category, and the top names per category:
    counts and total durations. The `python_function` count is the
    stack census (frames appear only under `with_stack`).

device
    The events of a device process: the kineto metadata names a process
    "GPU 0" or the like (its labels too); a process without such a name
    is a device process when its events carry a device category (the
    kernel and memcpy categories). Both counts are recorded, so the
    classification of a trace is visible, never assumed.

steps
    The engine's own step annotations
    (`vllm/v1/worker/gpu_worker.py`, `annotate_profile`: a
    `record_function` named
    `execute_context_<n>(<tokens>)_generation_<m>(<tokens>)`, entered
    before the model runs and left after it), in order: the host span,
    the device events that start inside the span, their busy time (the
    union of their intervals), and the gap to the next step's start --
    the time the engine core spends on scheduling and output processing
    between two steps.

Usage::

    python3 xpu_trace_summary.py <trace> --out <json> --md <markdown>

Exit: 0 the summary is written; 1 the trace holds no step annotation
(nothing to read a step from); 2 the trace could not be read.
"""

import argparse
import bisect
import gzip
import json
import statistics
import sys
from collections import Counter
from pathlib import Path
from typing import Any

import regex as re

# The step annotation (gpu_worker.py at the tag): the simple form
# execute_context_<n>(<tokens>)_generation_<m>(<tokens>); the detailed form
# prefixes the scheduled total and fills the parentheses with its metrics,
# where the token counts are not plain numbers (read as zero).
STEP_RE = re.compile(
    r"^execute_(?:\d+_)?context_(\d+)\(([^()]*)\)_generation_(\d+)\(([^()]*)\)$"
)


def token_count(text: str) -> int:
    return int(text) if text.isdigit() else 0


# A process whose kineto name or label carries one of these is a device.
DEVICE_PROCESS_RE = re.compile(r"GPU|XPU|Device|NPU|ACC", re.IGNORECASE)
# The device categories of a trace whose process metadata names no device.
DEVICE_CATS = frozenset(
    {"kernel", "xpu_kernel", "gpu_memcpy", "gpu_memset", "Memcpy", "Memset"}
)
TOP_NAMES = 20
TABLE_HEAD = "| Category | Name | Count | Duration (ms) |"
TABLE_RULE = "| --- | --- | --- | --- |"
# Profiler identifiers contain underscores that Markdown reads as emphasis
# (MD037); the name cell is therefore a code span, while JSON stays raw.


def load_trace(path: Path) -> dict[str, Any]:
    if path.name.endswith(".gz"):
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            return json.load(handle)
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def union_length(intervals: list[tuple[float, float]]) -> float:
    """The length of the union of intervals (sorted by start, half open)."""
    total = 0.0
    start = end = None
    for begin, stop in intervals:
        if start is None:
            start, end = begin, stop
        elif begin <= end:
            end = max(end, stop)
        else:
            total += end - start
            start, end = begin, stop
    if start is not None:
        total += end - start
    return total


def top(counter: Counter, durations: Counter, n: int) -> list[dict[str, Any]]:
    rows = [
        {
            "key": list(key) if isinstance(key, tuple) else key,
            "count": count,
            "dur_us": round(durations[key], 1),
        }
        for key, count in counter.items()
    ]
    rows.sort(key=lambda r: (-r["dur_us"], -r["count"], str(r["key"])))
    return rows[:n]


def summarize(trace: dict[str, Any], name: str) -> dict[str, Any]:
    events = trace.get("traceEvents", [])
    process_names: dict[Any, str] = {}
    process_labels: dict[Any, str] = {}
    complete: list[dict[str, Any]] = []
    for event in events:
        phase = event.get("ph")
        if phase == "M":
            args = event.get("args") or {}
            if event.get("name") == "process_name":
                process_names[event.get("pid")] = str(args.get("name", ""))
            elif event.get("name") == "process_labels":
                process_labels[event.get("pid")] = str(args.get("labels", ""))
        elif phase == "X":
            complete.append(event)

    def is_device_process(pid: Any) -> bool:
        text = process_names.get(pid, "") + " " + process_labels.get(pid, "")
        return bool(DEVICE_PROCESS_RE.search(text))

    by_cat: Counter = Counter()
    by_name: Counter = Counter()
    dur_cat: Counter = Counter()
    dur_name: Counter = Counter()
    device_by_meta = 0
    device_by_cat = 0
    device_cats: Counter = Counter()
    device: list[dict[str, Any]] = []
    host: list[dict[str, Any]] = []
    steps: list[dict[str, Any]] = []
    sample_annotations = 0
    for event in complete:
        cat = str(event.get("cat", ""))
        ename = str(event.get("name", ""))
        dur = float(event.get("dur") or 0)
        key = (cat, ename)
        by_cat[cat] += 1
        dur_cat[cat] += dur
        by_name[key] += 1
        dur_name[key] += dur
        if cat == "user_annotation":
            if STEP_RE.match(ename):
                steps.append(event)
            elif ename.startswith("sample"):
                sample_annotations += 1
        if is_device_process(event.get("pid")):
            device_by_meta += 1
            device_cats[cat] += 1
            device.append(event)
        elif cat in DEVICE_CATS:
            device_by_cat += 1
            device_cats[cat] += 1
            device.append(event)
        else:
            host.append(event)
    steps.sort(key=lambda e: (e.get("ts"), e.get("name")))
    device.sort(key=lambda e: e.get("ts"))
    device_ts = [float(e.get("ts")) for e in device]

    table: list[dict[str, Any]] = []
    periods: list[float] = []
    for i, step in enumerate(steps):
        match = STEP_RE.match(str(step.get("name")))
        assert match is not None
        begin = float(step.get("ts"))
        dur = float(step.get("dur") or 0)
        end = begin + dur
        lo = bisect.bisect_left(device_ts, begin)
        hi = bisect.bisect_left(device_ts, end)
        inside = device[lo:hi]
        intervals = [
            (float(e.get("ts")), float(e.get("ts")) + float(e.get("dur") or 0))
            for e in inside
        ]
        intervals.sort()
        busy = union_length(intervals) if intervals else 0.0
        row = {
            "i": i + 1,
            "ts": begin,
            "dur_us": round(dur, 1),
            "ctx_req": int(match.group(1)),
            "ctx_tok": token_count(match.group(2)),
            "gen_req": int(match.group(3)),
            "gen_tok": token_count(match.group(4)),
            "device_events": len(inside),
            "device_dur_us": round(sum(stop - start for start, stop in intervals), 1),
            "device_busy_us": round(busy, 1),
        }
        if i + 1 < len(steps):
            period = float(steps[i + 1].get("ts")) - begin
            periods.append(period)
            row["gap_us"] = round(period - dur, 1)
        else:
            row["gap_us"] = None
        table.append(row)

    def mean(values: list[float]) -> float | None:
        return round(statistics.fmean(values), 1) if values else None

    def median(values: list[float]) -> float | None:
        return round(statistics.median(values), 1) if values else None

    host_dur: Counter = Counter()
    device_dur: Counter = Counter()
    host_count: Counter = Counter()
    device_count: Counter = Counter()
    for event in host:
        key = (str(event.get("cat", "")), str(event.get("name", "")))
        host_count[key] += 1
        host_dur[key] += float(event.get("dur") or 0)
    for event in device:
        key = (str(event.get("cat", "")), str(event.get("name", "")))
        device_count[key] += 1
        device_dur[key] += float(event.get("dur") or 0)

    spans = [float(s.get("dur") or 0) for s in steps]
    busy_all = [row["device_busy_us"] for row in table]
    gaps = [row["gap_us"] for row in table if row["gap_us"] is not None]
    mean_period = mean(periods)
    mean_busy = mean(busy_all)
    totals = {
        "mean_period_us": mean_period,
        "median_period_us": median(periods),
        "min_period_us": round(min(periods), 1) if periods else None,
        "max_period_us": round(max(periods), 1) if periods else None,
        "mean_span_us": mean(spans),
        "mean_device_busy_us": mean_busy,
        "busy_fraction_of_period": (
            round(mean_busy / mean_period, 4)
            if mean_period and mean_busy is not None
            else None
        ),
        "mean_gap_us": mean(gaps),
        "max_gap_us": round(max(gaps), 1) if gaps else None,
        "device_events_per_step": (
            round(statistics.fmean([row["device_events"] for row in table]), 1)
            if table
            else None
        ),
    }
    return {
        "trace": name,
        "events": {"total": len(events), "complete": len(complete)},
        "steps": len(steps),
        "census": {
            "by_cat": {
                cat: {"count": by_cat[cat], "dur_us": round(dur_cat[cat], 1)}
                for cat in sorted(by_cat)
            },
            "python_function": by_cat.get("python_function", 0),
            "top_names": top(by_name, dur_name, TOP_NAMES),
        },
        "device": {
            "by_metadata": device_by_meta,
            "by_cat_only": device_by_cat,
            "cats": {cat: device_cats[cat] for cat in sorted(device_cats)},
        },
        "sample_annotations": sample_annotations,
        "step_table": table,
        "totals": totals,
        "top_host": top(host_count, host_dur, TOP_NAMES),
        "top_device": top(device_count, device_dur, TOP_NAMES),
    }


def to_markdown(summary: dict[str, Any]) -> str:
    lines = [f"# Trace {summary['trace']}", ""]
    lines += [
        (
            f"Events: {summary['events']['total']} total, "
            f"{summary['events']['complete']} complete; "
            f"steps: {summary['steps']}; "
            f"sample annotations: {summary['sample_annotations']}."
        ),
        "",
    ]
    dev = summary["device"]
    lines += [
        "## Device events",
        "",
        f"By process metadata: {dev['by_metadata']}; by category alone: "
        f"{dev['by_cat_only']}; categories: "
        + (", ".join(f"{c}={n}" for c, n in dev["cats"].items()) or "none")
        + ".",
        "",
        "## Census by category",
        "",
        "| Category | Count | Duration (ms) |",
        "| --- | --- | --- |",
    ]
    for cat, row in summary["census"]["by_cat"].items():
        ms = row["dur_us"] / 1000
        lines.append(f"| {cat or '(none)'} | {row['count']} | {ms:.1f} |")
    pf = summary["census"]["python_function"]
    lines += ["", f"python_function events: {pf}.", ""]
    lines += [
        "## Top names",
        "",
        TABLE_HEAD,
        TABLE_RULE,
    ]
    for row in summary["census"]["top_names"]:
        lines.append(
            f"| {row['key'][0] or '(none)'} | `{row['key'][1]}` | "
            f"{row['count']} | {row['dur_us'] / 1000:.1f} |"
        )
    lines += ["", "## Totals", ""]
    for key, value in summary["totals"].items():
        lines.append(f"- {key}: {value}")
    lines += [
        "",
        "## Steps",
        "",
        (
            "| # | ts (us) | span (us) | ctx req | ctx tok | gen req | gen tok "
            "| device events | device dur (us) | device busy (us) | gap (us) |"
        ),
        "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |",
    ]
    for row in summary["step_table"]:
        lines.append(
            f"| {row['i']} | {row['ts']:.1f} | {row['dur_us']} | "
            f"{row['ctx_req']} | {row['ctx_tok']} | {row['gen_req']} | "
            f"{row['gen_tok']} | {row['device_events']} | "
            f"{row['device_dur_us']} | {row['device_busy_us']} | "
            f"{row['gap_us'] if row['gap_us'] is not None else 'last'} |"
        )
    for title, key in (("Host", "top_host"), ("Device", "top_device")):
        lines += ["", f"## Top {title.lower()} names", "", TABLE_HEAD, TABLE_RULE]
        for row in summary[key]:
            lines.append(
                f"| {row['key'][0] or '(none)'} | `{row['key'][1]}` | "
                f"{row['count']} | {row['dur_us'] / 1000:.1f} |"
            )
    lines.append("")
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument(
        "trace", type=Path, help="the Chrome JSON trace, plain or gzipped"
    )
    parser.add_argument("--out", type=Path, required=True, help="the JSON record")
    parser.add_argument("--md", type=Path, required=True, help="the Markdown table")
    args = parser.parse_args(argv)
    try:
        trace = load_trace(args.trace)
    except (OSError, ValueError, EOFError) as exc:
        print(f"unreadable {args.trace.name}: {exc}", file=sys.stderr)
        return 2
    summary = summarize(trace, args.trace.name)
    record = json.dumps(summary, indent=1, sort_keys=True) + "\n"
    args.out.write_text(record, encoding="utf-8")
    args.md.write_text(to_markdown(summary), encoding="utf-8")
    if summary["steps"] == 0:
        print(f"{args.trace.name}: no step annotation", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
