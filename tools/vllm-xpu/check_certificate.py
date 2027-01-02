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

The matrix is the ten P5 postures for each of the two Qwen targets, the same
ten LMCache seats, and eight postures for gemma-4-31b.  Upstream lists Gemma 4
only as BF16/Online FP8 and no FP8 Gemma checkpoint exists, so the two Gemma
FP8-checkpoint postures and their LMCache seats are not applicable: the
enumeration names every one of them with that reason instead of silently
dropping them.  MTP is required for the two Qwen targets; gemma base
has no target draft head and is reported as not applicable.  Unknown lanes,
duplicate lanes, malformed records, missing evidence and image mismatches are
blockers.  Green posture records also carry the checkpoint quant method, an
upstream dispatch proof, and resolved runtime quantization (including explicit
null for both the KV-only model method and the runtime model quantization);
green LMCache records carry the resolved connector and its HMA
compatibility.  CERT_CUT_ALLOWED is printed only when every
required lane is green, all green records satisfy their field contract, and
--image names the digest carried by every green record.  Otherwise CERT_HOLD
is printed and the exit status is nonzero.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

GEMMA = "gemma-4-31b"
MODELS = (
    "qwen3.8-27b-fp8",
    "qwen4-35b-a3b-fp8",
    GEMMA,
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
ONLINE_POSTURES = {
    "fp8_online": "fp8_per_tensor",
    "mxfp8_online": "mxfp8",
    "mxfp4_online": "mxfp4",
    "mxfp8_online_mxfp8_kv": "mxfp8",
    "mxfp4_online_mxfp4_kv": "mxfp4",
}
ONLINE_SHORTHANDS = frozenset(ONLINE_POSTURES.values())
CHECKPOINT_POSTURES = frozenset({"fp8_checkpoint", "fp8_checkpoint_fp8_kv"})
KV_ONLY_POSTURES = frozenset({"fp8_kv", "mxfp8_kv", "mxfp4_kv"})
KV_POSTURES = {
    "fp8_kv": "fp8",
    "mxfp8_kv": "mxfp8",
    "mxfp4_kv": "mxfp4",
    "fp8_checkpoint_fp8_kv": "fp8",
    "mxfp8_online_mxfp8_kv": "mxfp8",
    "mxfp4_online_mxfp4_kv": "mxfp4",
}
# Upstream lists Gemma 4 only as BF16/Online FP8
# (docs/models/hardware_supported_models/xpu.md) and every mounted gemma
# checkpoint is unquantized (the 2026-12-29 census), so no FP8 Gemma
# checkpoint exists: these four lanes are structurally impossible and are
# enumerated as not applicable rather than silently dropped.
_NOT_APPLICABLE_POSTURES = tuple(
    posture for posture in POSTURES if posture in CHECKPOINT_POSTURES
)
NOT_APPLICABLE_LANES: dict[tuple[str, str], str] = {
    (GEMMA, f"{kind}:{posture}"): "no_fp8_checkpoint_upstream"
    for posture in _NOT_APPLICABLE_POSTURES
    for kind in ("posture", "lmcache")
}
POSTURE_FIELDS = (
    "checkpoint",
    "checkpoint_quant_method",
    "dispatch",
    "runtime_quantization",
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
    "connector_resolution",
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
    """Return the complete, ordered required lane set for one model."""
    lanes = [
        f"posture:{posture}"
        for posture in POSTURES
        if (model, f"posture:{posture}") not in NOT_APPLICABLE_LANES
    ]
    lanes += [
        f"lmcache:{posture}"
        for posture in POSTURES
        if (model, f"lmcache:{posture}") not in NOT_APPLICABLE_LANES
    ]
    lanes += list(BASE_LANES)
    if model != GEMMA:
        lanes.append("mtp")
    return tuple(lanes)


def all_required_lanes() -> tuple[tuple[str, str], ...]:
    """Return every required (model, lane) pair in stable order."""
    return tuple((model, lane) for model in MODELS for lane in required_lanes(model))


def all_not_applicable_lanes() -> tuple[tuple[str, str], ...]:
    """Return every structurally impossible (model, lane) pair in order."""
    return tuple(NOT_APPLICABLE_LANES)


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


def validate_dispatch(
    root: Path, lane: str, record: dict[str, Any], errors: list[str]
) -> None:
    """Check the checkpoint/online-quantization dispatch proof."""
    dispatch = record.get("dispatch")
    if not isinstance(dispatch, dict):
        errors.append("dispatch must be an object")
        return
    posture = lane.split(":", 1)[1]
    for field in ("requested", "resolved"):
        value = dispatch.get(field)
        if field == "resolved" and posture in KV_ONLY_POSTURES:
            if value is not None:
                errors.append(f"dispatch.resolved must be null for {posture}")
        elif not isinstance(value, str) or not value.strip():
            errors.append(f"dispatch.{field} must be a non-empty string")
    if evidence_path(root, dispatch.get("evidence")) is None:
        errors.append("dispatch.evidence must name an existing file below root")

    requested = dispatch.get("requested")
    expected = ONLINE_POSTURES.get(posture)
    checkpoint_method = record.get("checkpoint_quant_method")
    if not isinstance(checkpoint_method, str) or not checkpoint_method.strip():
        errors.append("checkpoint_quant_method must be a non-empty string")
    elif expected is not None:
        if requested != expected:
            errors.append(
                f"{posture} dispatch.requested must be {expected!r}, got {requested!r}"
            )
        if checkpoint_method != "none":
            composition = dispatch.get("composition")
            upstream_composition = (
                expected == "mxfp4" and checkpoint_method == "modelopt_fp4"
            )
            if not upstream_composition:
                errors.append(
                    f"{posture} online quantization is incompatible with "
                    f"checkpoint_quant_method={checkpoint_method}"
                )
            elif not isinstance(composition, dict):
                errors.append(
                    f"{posture} requires an evidenced upstream mxfp4/modelopt_fp4 "
                    "composition object"
                )
            else:
                if composition.get("online_overlay") != "mxfp4":
                    errors.append("dispatch.composition.online_overlay must be 'mxfp4'")
                if evidence_path(root, composition.get("evidence")) is None:
                    errors.append(
                        "dispatch.composition.evidence must name an existing file "
                        "below root"
                    )
    elif isinstance(requested, str) and requested in ONLINE_SHORTHANDS:
        errors.append(f"{posture} must not declare online quantization")
    if posture in CHECKPOINT_POSTURES and checkpoint_method != "fp8":
        errors.append(f"{posture} requires checkpoint_quant_method=fp8")


def validate_runtime_quantization(
    root: Path, lane: str, record: dict[str, Any], errors: list[str]
) -> None:
    """Check resolved upstream runtime values, including explicit JSON nulls."""
    runtime = record.get("runtime_quantization")
    if not isinstance(runtime, dict):
        errors.append("runtime_quantization must be an object")
        return
    for field in ("model_quantization", "kv_cache_dtype"):
        if field not in runtime:
            errors.append(f"runtime_quantization.{field} is required")
            continue
        value = runtime[field]
        if field == "model_quantization" and value is None:
            continue
        if not isinstance(value, str) or not value.strip():
            errors.append(f"runtime_quantization.{field} must be a string or null")
    if evidence_path(root, runtime.get("evidence")) is None:
        errors.append(
            "runtime_quantization.evidence must name an existing file below root"
        )

    posture = lane.split(":", 1)[1]
    dispatch = record.get("dispatch")
    if not isinstance(dispatch, dict):
        return
    checkpoint_method = record.get("checkpoint_quant_method")
    if posture in CHECKPOINT_POSTURES:
        expected_model: str | None = "fp8"
    elif (
        checkpoint_method == "modelopt_fp4" and ONLINE_POSTURES.get(posture) == "mxfp4"
    ):
        expected_model = "modelopt_fp4"
    elif checkpoint_method == "none":
        expected_model = ONLINE_POSTURES.get(posture)
    else:
        # validate_dispatch already reports the incompatible checkpoint method.
        return
    if (
        "model_quantization" in runtime
        and runtime["model_quantization"] != expected_model
    ):
        errors.append(
            "runtime_quantization.model_quantization must be "
            f"{expected_model!r}, got {runtime['model_quantization']!r}"
        )
    expected_kv = KV_POSTURES.get(posture, "auto")
    if "kv_cache_dtype" in runtime and runtime["kv_cache_dtype"] != expected_kv:
        errors.append(
            f"runtime_quantization.kv_cache_dtype must be {expected_kv!r}, "
            f"got {runtime['kv_cache_dtype']!r}"
        )


def validate_connector(root: Path, record: dict[str, Any], errors: list[str]) -> None:
    """Check the installed LMCache connector and HMA resolution proof."""
    config = record.get("kv_transfer_config")
    if not isinstance(config, dict):
        errors.append("kv_transfer_config must be an object")
    elif config.get("kv_connector") != record.get("connector"):
        errors.append("kv_transfer_config.kv_connector must match connector")

    resolution = record.get("connector_resolution")
    if not isinstance(resolution, dict):
        errors.append("connector_resolution must be an object")
        return
    for field in ("module", "class"):
        value = resolution.get(field)
        if not isinstance(value, str) or not value.strip():
            errors.append(f"connector_resolution.{field} must be a non-empty string")
    if evidence_path(root, resolution.get("evidence")) is None:
        errors.append(
            "connector_resolution.evidence must name an existing file below root"
        )
    supports_hma = resolution.get("supports_hma")
    hma_enabled = resolution.get("hma_enabled")
    if not isinstance(supports_hma, bool):
        errors.append("connector_resolution.supports_hma must be boolean")
    if not isinstance(hma_enabled, bool):
        errors.append("connector_resolution.hma_enabled must be boolean")
    if hma_enabled is True and supports_hma is not True:
        errors.append("connector_resolution.hma_enabled requires supports_hma=true")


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
        validate_dispatch(root, lane, record, errors)
        validate_runtime_quantization(root, lane, record, errors)
    if lane.startswith("lmcache:"):
        validate_connector(root, record, errors)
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
        if (model, lane) in NOT_APPLICABLE_LANES:
            errors.append(
                f"line {lineno}: {model}/{lane}: not-applicable lane "
                f"({NOT_APPLICABLE_LANES[(model, lane)]}) accepts no "
                "evidence record"
            )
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
            for kind, fields in (
                ("posture", POSTURE_FIELDS),
                ("lmcache", LMCACHE_FIELDS),
            ):
                lane = f"{kind}:{posture}"
                if (model, lane) in NOT_APPLICABLE_LANES:
                    print(
                        f"{kind.upper()} {model} {posture} not_applicable "
                        f"{NOT_APPLICABLE_LANES[(model, lane)]}"
                    )
                else:
                    print(
                        f"{kind.upper()} {model} {posture} "
                        f"required_fields={','.join(fields)}"
                    )
        for lane in BASE_LANES:
            print(f"LANE {model} {lane} required_fields={','.join(BASE_FIELDS[lane])}")
        if model == GEMMA:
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
    for model, lane in all_not_applicable_lanes():
        print(
            f"LANE {model} {lane} not_applicable "
            f"reason={NOT_APPLICABLE_LANES[(model, lane)]}"
        )
    if args.image is None:
        blockers.append("image: --image is required")
    for error in errors:
        print(f"ERROR {error}")
    for blocker in blockers:
        print(f"BLOCKER {blocker}")
    print(
        "CERT_LANES={} CERT_GREEN={} CERT_RED={} CERT_REFUSED={} "
        "CERT_RETIRED={} CERT_MISSING={} CERT_NOT_APPLICABLE={}".format(
            len(all_required_lanes()),
            counts["green"],
            counts["red"],
            counts["refused"],
            counts["retired"],
            counts["missing"],
            len(all_not_applicable_lanes()),
        )
    )
    if not blockers and counts["green"] == len(all_required_lanes()):
        print("CERT_CUT_ALLOWED")
        return 0
    print("CERT_HOLD")
    return 1


if __name__ == "__main__":
    sys.exit(main())
