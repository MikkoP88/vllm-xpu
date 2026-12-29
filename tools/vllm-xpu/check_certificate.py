#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Enumerate and gate the P10 dual-B70 certificate evidence.

The gate is deliberately a consumer of banked evidence, not a launcher.  A
JSON-lines record names one model and one required lane.  Green records carry
the checkpoint, argv, image, boot, oracle/canary and evidence fields for a
posture; LMCache records additionally carry the connector configuration and
store/lookup/hit and warm-equals-cold proofs.  A refusal or retirement still
needs an evidence path, but never counts as green.

Usage:
    python tools/vllm-xpu/check_certificate.py --matrix
    python tools/vllm-xpu/check_certificate.py --root . \
        --evidence results/<bank>/certificate.jsonl --image sha256:<digest>

The matrix is the ten P5 postures for each of the three target models and the
same ten LMCache seats.  MTP is required for the two Qwen targets; gemma base
has no target draft head and is reported as not applicable.  Unknown lanes,
duplicate lanes, malformed records, missing evidence and image mismatches are
blockers.  CERT_CUT_ALLOWED is printed only when every required lane is green,
all green records satisfy their field contract, and --image names the digest
carried by every green record.  Otherwise CERT_HOLD is printed and the exit
status is nonzero.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

MODELS = (
    "qwen3.8-27b-fp8",
    "qwen4-35b-a3b-fp8",
    "gemma-4-31b",
)
POSTURES = (
    "fp8_checkpoint",
    "fp8_online",
    "mxfp8_online",
    "mxfp4_online",
    "fp8_kv",
    "mxfp8_kv",
    "mxfp4_kv",
    "fp8_checkpoint_fp8_kv",
    "mxfp8_online_mxfp8_kv",
    "mxfp4_online_mxfp4_kv",
)
BASE_LANES = (
    "boot",
    "serve",
    "output_battery",
    "prefill_decode",
    "nontext",
    "guided",
    "resource_proof",
)
STATUSES = frozenset({"green", "red", "refused", "retired"})
POSTURE_FIELDS = (
    "checkpoint",
    "argv",
    "image",
    "boot",
    "oracle",
    "canary",
    "evidence",
)
LMCACHE_FIELDS = POSTURE_FIELDS + (
    "kv_transfer_config",
    "connector",
    "store",
    "lookup",
    "hit",
    "warm_equals_cold",
)
BASE_FIELDS = {
    "boot": ("image", "identity", "evidence"),
    "serve": ("image", "generation", "evidence"),
    "output_battery": ("image", "repeat", "greedy_reference", "evidence"),
    "prefill_decode": (
        "image",
        "prefill8k",
        "prefill32k",
        "solo",
        "aggregate",
        "evidence",
    ),
    "nontext": (
        "image",
        "image_generation",
        "video_generation",
        "textonly_control",
        "evidence",
    ),
    "guided": (
        "image",
        "json_schema",
        "regex",
        "choice_list",
        "compact_whitespace",
        "evidence",
    ),
    "resource_proof": ("image", "kernel_events", "gpu_memory", "evidence"),
    "mtp": (
        "image",
        "draft_tokens",
        "acceptance",
        "greedy_byte_identical",
        "evidence",
    ),
}


def required_lanes(model: str) -> tuple[str, ...]:
    """Return the complete, ordered certificate lane set for one model."""
    lanes = [f"posture:{posture}" for posture in POSTURES]
    lanes += [f"lmcache:{posture}" for posture in POSTURES]
    lanes += list(BASE_LANES)
    if model != "gemma-4-31b":
        lanes.append("mtp")
    return tuple(lanes)


def all_required_lanes() -> tuple[tuple[str, str], ...]:
    """Return every required (model, lane) pair in stable order."""
    return tuple((model, lane) for model in MODELS for lane in required_lanes(model))


def present(value: Any) -> bool:
    """Whether a required JSON value is present and non-empty."""
    if value is None or value is False:
        return False
    if isinstance(value, str):
        return bool(value.strip())
    if isinstance(value, (list, dict)):
        return bool(value)
    return True


def positive_int(value: Any) -> bool:
    """Whether a counter is a positive integer, not a boolean."""
    return isinstance(value, int) and not isinstance(value, bool) and value > 0


def evidence_path(root: Path, value: Any) -> Path | None:
    """Resolve a relative bank path without permitting escape from root."""
    if not isinstance(value, str) or not value.strip():
        return None
    relative = Path(value)
    if relative.is_absolute() or ".." in relative.parts:
        return None
    candidate = (root / relative).resolve()
    try:
        candidate.relative_to(root.resolve())
    except ValueError:
        return None
    return candidate if candidate.is_file() else None


def lane_fields(model: str, lane: str) -> tuple[str, ...]:
    """Return the green-record field contract for a lane."""
    if lane.startswith("posture:"):
        return POSTURE_FIELDS
    if lane.startswith("lmcache:"):
        return LMCACHE_FIELDS
    return BASE_FIELDS[lane]


def validate_record(
    root: Path, model: str, lane: str, record: dict[str, Any], image: str | None
) -> list[str]:
    """Return all contract violations in one record."""
    errors: list[str] = []
    status = record.get("status")
    if not isinstance(status, str) or status not in STATUSES:
        return [f"status must be one of {sorted(STATUSES)}"]
    path = evidence_path(root, record.get("evidence"))
    if path is None:
        errors.append("evidence must name an existing file below root")
    if status != "green":
        return errors
    for field in lane_fields(model, lane):
        if not present(record.get(field)):
            errors.append(f"green record lacks {field}")
    if image is not None and record.get("image") != image:
        errors.append(f"image {record.get('image')!r} does not match {image!r}")
    if lane.startswith("posture:") or lane.startswith("lmcache:"):
        if not isinstance(record.get("argv"), list) or not all(
            isinstance(arg, str) for arg in record["argv"]
        ):
            errors.append("argv must be a list of strings")
        if record.get("boot") != "green":
            errors.append("boot must be green")
    if lane.startswith("lmcache:"):
        for field in ("store", "lookup", "hit"):
            if not positive_int(record.get(field)):
                errors.append(f"{field} must be a positive integer")
        if record.get("warm_equals_cold") is not True:
            errors.append("warm_equals_cold must be true")
    if lane == "mtp" and record.get("greedy_byte_identical") is not True:
        errors.append("greedy_byte_identical must be true")
    return errors


def read_records(
    root: Path, path: Path, image: str | None
) -> tuple[dict[tuple[str, str], dict[str, Any]], list[str]]:
    """Read and validate a JSON-lines evidence file."""
    records: dict[tuple[str, str], dict[str, Any]] = {}
    errors: list[str] = []
    required = set(all_required_lanes())
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except OSError as exc:
        return records, [f"evidence file unreadable: {exc}"]
    for lineno, line in enumerate(lines, 1):
        if not line.strip():
            continue
        try:
            record = json.loads(line)
        except json.JSONDecodeError as exc:
            errors.append(f"line {lineno}: invalid JSON: {exc.msg}")
            continue
        if not isinstance(record, dict):
            errors.append(f"line {lineno}: record is not an object")
            continue
        model = record.get("model")
        lane = record.get("lane")
        if not isinstance(model, str) or not isinstance(lane, str):
            errors.append(f"line {lineno}: model and lane must be strings")
            continue
        if model not in MODELS or (model, lane) not in required:
            errors.append(f"line {lineno}: unknown model/lane {model!r}/{lane!r}")
            continue
        status = record.get("status")
        if not isinstance(status, str) or status not in STATUSES:
            errors.append(f"line {lineno}: {model}/{lane}: invalid status")
            continue
        key = (model, lane)
        if key in records:
            errors.append(f"line {lineno}: duplicate {model}/{lane}")
            continue
        records[key] = record
        for error in validate_record(root, model, lane, record, image):
            errors.append(f"line {lineno}: {model}/{lane}: {error}")
    return records, errors


def print_matrix() -> None:
    """Print the complete required matrix without claiming any result."""
    for model in MODELS:
        for posture in POSTURES:
            fields = ",".join(POSTURE_FIELDS)
            print(f"POSTURE {model} {posture} required_fields={fields}")
            fields = ",".join(LMCACHE_FIELDS)
            print(f"LMCACHE {model} {posture} required_fields={fields}")
        for lane in BASE_LANES:
            print(f"LANE {model} {lane} required_fields={','.join(BASE_FIELDS[lane])}")
        if model == "gemma-4-31b":
            print("MTP gemma-4-31b not_applicable no_target_draft_head")
        else:
            print(f"MTP {model} mtp required_fields={','.join(BASE_FIELDS['mtp'])}")


def main(argv: list[str] | None = None) -> int:
    """Run the certificate enumeration and evidence gate."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root", type=Path, default=Path(__file__).resolve().parents[2]
    )
    parser.add_argument("--evidence", type=Path)
    parser.add_argument("--image", help="required candidate image digest")
    parser.add_argument(
        "--matrix", action="store_true", help="print the required matrix"
    )
    args = parser.parse_args(argv)
    if args.matrix:
        print_matrix()
        return 0
    if args.evidence is None:
        parser.error("--evidence is required unless --matrix is used")

    root = args.root.resolve()
    evidence = args.evidence
    if not evidence.is_absolute():
        evidence = root / evidence
    records, errors = read_records(root, evidence, args.image)
    counts = {status: 0 for status in (*STATUSES, "missing")}
    blockers: list[str] = list(errors)
    for model, lane in all_required_lanes():
        record = records.get((model, lane))
        status = record.get("status") if record is not None else "missing"
        counts[status] += 1
        evidence = record.get("evidence", "-") if record is not None else "-"
        print(f"LANE {model} {lane} {status} evidence={evidence}")
        if status != "green":
            blockers.append(f"{model}/{lane}: {status}")
    if args.image is None:
        blockers.append("image: --image is required")
    for error in errors:
        print(f"ERROR {error}")
    for blocker in blockers:
        print(f"BLOCKER {blocker}")
    print(
        "CERT_LANES={} CERT_GREEN={} CERT_RED={} CERT_REFUSED={} "
        "CERT_RETIRED={} CERT_MISSING={}".format(
            len(all_required_lanes()),
            counts["green"],
            counts["red"],
            counts["refused"],
            counts["retired"],
            counts["missing"],
        )
    )
    if not blockers and counts["green"] == len(all_required_lanes()):
        print("CERT_CUT_ALLOWED")
        return 0
    print("CERT_HOLD")
    return 1


if __name__ == "__main__":
    sys.exit(main())
