#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Declare P10 certificate rows and merge observed evidence without inventing it.

The row table names all 83 declared lanes and their exact checkpoints, engine
arguments, environment, and LMCache seat configuration. It is declarative, not
certificate evidence, and never assigns a green status. Merge mode accepts
observed JSON-lines records only when their evidence exists below the bank
root, their gate contract passes, and every green row matches the declared
checkpoint, dispatch, resolved runtime quantization, arguments, and image.
Green LMCache rows also match the declared connector configuration and
resolution exactly.
Missing lanes remain absent from merged JSONL, so check_certificate.py reports
CERT_MISSING instead of treating an unmeasured lane as a pass.

Usage:
    python tools/vllm-xpu/produce_certificate.py --rows --image sha256:<digest>
    python tools/vllm-xpu/produce_certificate.py --merge \
        --input observed.jsonl --output certificate.jsonl \
        --root . --image sha256:<digest>

KV-only rows use the unquantized base checkpoint so they remain distinct from
the explicit FP8-checkpoint + FP8-KV row, and their dispatch.resolved is the
literal upstream `null` (`ModelConfig.quantization=None`). Online rows use the
same unquantized base, as required by upstream's online-quantization dispatch.
Gemma's two FP8-checkpoint rows and their LMCache seats are not applicable:
upstream lists Gemma 4 only as BF16/Online FP8 and no FP8 Gemma checkpoint
exists on any mount, so the rows stay declared with their reason and the
merge refuses every observed record for them, green or otherwise.
"""

from __future__ import annotations

import argparse
import json
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Any

# The sibling gate module is importable when this script is run by path.
import check_certificate as gate

JsonObject = dict[str, Any]
GEMMA = "gemma-4-31b"
GUIDED_SO_CONFIG = '{"backend":"xgrammar","disable_any_whitespace":true}'
LMCACHE_CONNECTOR = "LMCacheMPConnector"
LMCACHE_MODULE = "lmcache.integration.vllm.lmcache_mp_connector"
LMCACHE_SERVER_ARGV = (
    "lmcache",
    "server",
    "--host",
    "localhost",
    "--port",
    "5555",
    "--l1-size-gb",
    "5",
)
CHECKPOINT_POSTURES = frozenset({"fp8_checkpoint", "fp8_checkpoint_fp8_kv"})
ONLINE_POSTURES = {
    "fp8_online": "fp8_per_tensor",
    "mxfp8_online": "mxfp8",
    "mxfp4_online": "mxfp4",
    "mxfp8_online_mxfp8_kv": "mxfp8",
    "mxfp4_online_mxfp4_kv": "mxfp4",
}
KV_POSTURES = {
    "fp8_kv": "fp8",
    "mxfp8_kv": "mxfp8",
    "mxfp4_kv": "mxfp4",
    "fp8_checkpoint_fp8_kv": "fp8",
    "mxfp8_online_mxfp8_kv": "mxfp8",
    "mxfp4_online_mxfp4_kv": "mxfp4",
}
PRIOR_REFUSED_POSTURES = frozenset(
    {
        "mxfp8_online",
        "mxfp4_online",
        "mxfp8_online_mxfp8_kv",
        "mxfp4_online_mxfp4_kv",
    }
)
PRIOR_REFUSAL_EVIDENCE = "results/2026-12-26-p4-image-b-ladder/VERDICT.md"
PRIOR_REFUSAL_REASON = (
    "TP2 input_size_per_partition 4304 is not divisible by 32; "
    "candidate-image boot result must be re-proved"
)


@dataclass(frozen=True)
class ModelSpec:
    """Checkpoint and target-serving facts for one certified model."""

    name: str
    target_repo: str
    target_checkpoint: str
    target_quant_method: str
    base_repo: str
    base_checkpoint: str
    base_quant_method: str
    target_requested: str
    target_resolved: str
    target_args: tuple[str, ...]
    env: tuple[str, ...]
    endpoint: str


MODEL_SPECS = (
    ModelSpec(
        name="qwen3.8-27b-fp8",
        target_repo="Qwen/Qwen3.8-27B-FP8",
        target_checkpoint="/models/qwen3.8-27b-fp8",
        target_quant_method="fp8",
        base_repo="Qwen/Qwen3.8-27B",
        base_checkpoint="/models/qwen3.8-27b",
        base_quant_method="none",
        target_requested="checkpoint",
        target_resolved="fp8",
        target_args=(
            "--tensor-parallel-size",
            "2",
            "--enable-auto-tool-choice",
            "--tool-call-parser",
            "qwen3_coder",
            "--reasoning-parser",
            "qwen3",
            "--mm-encoder-tp-mode",
            "data",
            "--max-model-len",
            "auto",
            "--max-num-seqs",
            "64",
            "--kv-cache-dtype",
            "fp8",
            "--speculative-config",
            '{"method":"mtp","num_speculative_tokens":3}',
        ),
        env=("VLLM_USE_RUST_FRONTEND=1",),
        endpoint="chat",
    ),
    ModelSpec(
        name="qwen4-35b-a3b-fp8",
        target_repo="Qwen/Qwen4-35B-A3B-FP8",
        target_checkpoint="/models/qwen4-35b-a3b-fp8",
        target_quant_method="fp8",
        base_repo="Qwen/Qwen4-35B-A3B",
        base_checkpoint="/models/qwen4-35b-a3b-bf16",
        base_quant_method="none",
        target_requested="checkpoint",
        target_resolved="fp8",
        target_args=(
            "--tensor-parallel-size",
            "2",
            "--trust-remote-code",
            "--enable-prefix-caching",
            "--max-model-len",
            "auto",
            "--gpu-memory-utilization",
            "0.96",
            "--max-num-seqs",
            "32",
            "--enable-auto-tool-choice",
            "--tool-call-parser",
            "qwen4",
            "--reasoning-parser",
            "qwen4",
            "--kv-cache-dtype",
            "fp8",
            "--speculative-config",
            (
                '{"method":"mtp","num_speculative_tokens":3,'
                '"index_share_for_mtp_iteration":true}'
            ),
        ),
        env=("VLLM_USE_RUST_FRONTEND=1",),
        endpoint="chat",
    ),
    ModelSpec(
        name=GEMMA,
        target_repo="google/gemma-4-31B",
        target_checkpoint="/models/gemma4-31b",
        target_quant_method="none",
        base_repo="google/gemma-4-31B",
        base_checkpoint="/models/gemma4-31b",
        base_quant_method="none",
        target_requested="fp8_per_tensor",
        target_resolved="fp8_per_tensor",
        target_args=(
            "--tensor-parallel-size",
            "2",
            "--quantization",
            "fp8_per_tensor",
            "--enforce-eager",
            "--attention-backend",
            "flash_attn",
            "--trust-remote-code",
            "--gpu-memory-utilization",
            "0.9",
            "--no-enable-prefix-caching",
            "--max-num-batched-tokens",
            "8192",
            "--max-model-len",
            "auto",
            "--kv-cache-dtype",
            "fp8",
            "--chat-template",
            "examples/tool_chat_template_gemma4.jinja",
        ),
        env=(),
        endpoint="completion",
    ),
)


class ProducerError(Exception):
    """Report an invalid row table or observed evidence record."""


def lmcache_config() -> JsonObject:
    """Return the explicit upstream multi-process connector configuration."""
    return {
        "kv_connector": LMCACHE_CONNECTOR,
        "kv_role": "kv_both",
        "kv_connector_extra_config": {
            "lmcache.mp.host": "tcp://localhost",
            "lmcache.mp.port": 5555,
            # XPU defaults the extensible KV cache off. Legacy IPC is the
            # upstream configuration that resolves with that default; FD export
            # does not.
            "lmcache.mp.use_vmm_api": False,
        },
    }


def without_option(args: tuple[str, ...], option: str) -> list[str]:
    """Remove an option and its value from a serving argument tuple."""
    result: list[str] = []
    index = 0
    while index < len(args):
        if args[index] == option:
            index += 2
        else:
            result.append(args[index])
            index += 1
    return result


def posture_argv(spec: ModelSpec, posture: str) -> tuple[str, ...]:
    """Build exact engine arguments for one posture from the target recipe."""
    args = without_option(spec.target_args, "--quantization")
    args = without_option(tuple(args), "--kv-cache-dtype")
    if args[:2] != ["--tensor-parallel-size", "2"]:
        raise ProducerError(f"{spec.name}: unexpected target argv prefix")
    online = ONLINE_POSTURES.get(posture)
    if online is not None:
        args[2:2] = ["--quantization", online]
    kv_dtype = KV_POSTURES.get(posture)
    if kv_dtype is not None:
        if "--speculative-config" in args:
            index = args.index("--speculative-config")
        elif "--chat-template" in args:
            index = args.index("--chat-template")
        else:
            index = len(args)
        args[index:index] = ["--kv-cache-dtype", kv_dtype]
    return tuple(args)


def runtime_quantization(posture: str) -> JsonObject:
    """Declare upstream's resolved model and KV-cache runtime values.

    `ModelConfig.quantization` is `None` for an unquantized checkpoint with
    no online request, and an online shorthand keeps that requested string.
    `CacheConfig.cache_dtype` defaults to `"auto"` when no KV flag is sent.
    """
    if posture in CHECKPOINT_POSTURES:
        model_quantization: str | None = "fp8"
    else:
        model_quantization = ONLINE_POSTURES.get(posture)
    return {
        "model_quantization": model_quantization,
        "kv_cache_dtype": KV_POSTURES.get(posture, "auto"),
    }


def make_row(
    spec: ModelSpec,
    *,
    lane: str,
    kind: str,
    posture: str,
    checkpoint: str | None,
    checkpoint_repo: str,
    checkpoint_quant_method: str | None,
    argv: list[str] | tuple[str, ...],
    requested: str,
    resolved: str | None,
    image: str | None,
    feasible: bool = True,
    disposition: str = "unmeasured",
    reason: str | None = None,
) -> JsonObject:
    """Create one declarative row without a status or evidence claim."""
    row: JsonObject = {
        "model": spec.name,
        "lane": lane,
        "kind": kind,
        "posture": posture,
        "checkpoint": checkpoint,
        "checkpoint_repo": checkpoint_repo,
        "checkpoint_quant_method": checkpoint_quant_method,
        "dispatch": {"requested": requested, "resolved": resolved},
        "argv": list(argv),
        "env": list(spec.env),
        "endpoint": spec.endpoint,
        "image": image,
        "feasible": feasible,
        "disposition": disposition,
    }
    if kind in {"posture", "lmcache"}:
        row["runtime_quantization"] = runtime_quantization(posture)
    if reason is not None:
        row["reason"] = reason
    return row


def make_posture_row(spec: ModelSpec, posture: str, image: str | None) -> JsonObject:
    """Create the exact checkpoint/argv declaration for one posture."""
    is_checkpoint = posture in CHECKPOINT_POSTURES
    infeasible = spec.name == GEMMA and is_checkpoint
    if is_checkpoint:
        checkpoint = None if infeasible else spec.target_checkpoint
        repo = spec.target_repo
        method = None if infeasible else spec.target_quant_method
        requested = "checkpoint"
        resolved = "fp8"
    else:
        checkpoint = spec.base_checkpoint
        repo = spec.base_repo
        method = spec.base_quant_method
        requested = ONLINE_POSTURES.get(posture, "checkpoint")
        resolved = ONLINE_POSTURES.get(posture)
    intended_argv = posture_argv(spec, posture)
    row = make_row(
        spec,
        lane=f"posture:{posture}",
        kind="posture",
        posture=posture,
        checkpoint=checkpoint,
        checkpoint_repo=repo,
        checkpoint_quant_method=method,
        argv=() if infeasible else intended_argv,
        requested=requested,
        resolved=resolved,
        image=image,
        feasible=not infeasible,
        disposition="not_applicable" if infeasible else "unmeasured",
        reason=(
            "no FP8 Gemma checkpoint exists upstream or on the rig; "
            "online FP8 is a separate row"
            if infeasible
            else None
        ),
    )
    if infeasible:
        row["required_argv"] = list(intended_argv)
        row["available_checkpoint"] = spec.base_checkpoint
        row["available_checkpoint_quant_method"] = spec.base_quant_method
        row["required_checkpoint_quant_method"] = "fp8"
    if spec.name == "qwen3.8-27b-fp8" and posture in PRIOR_REFUSED_POSTURES:
        row["prior_disposition"] = "refused"
        row["prior_evidence"] = PRIOR_REFUSAL_EVIDENCE
        row["prior_reason"] = PRIOR_REFUSAL_REASON
    return row


def make_lmcache_row(spec: ModelSpec, posture: str, image: str | None) -> JsonObject:
    """Create one explicitly configured LMCache seat declaration."""
    posture_row = make_posture_row(spec, posture, image)
    row = dict(posture_row)
    row["kind"] = "lmcache"
    row["lane"] = f"lmcache:{posture}"
    config = lmcache_config()
    config_json = json.dumps(config, separators=(",", ":"))
    intended_argv = (
        list(posture_row["required_argv"])
        if (not posture_row["feasible"])
        else list(posture_row["argv"])
    )
    intended_argv += [
        "--kv-transfer-config",
        config_json,
    ]
    row["argv"] = intended_argv if posture_row["feasible"] else []
    if not posture_row["feasible"]:
        row["required_argv"] = intended_argv
    row["kv_transfer_config"] = config
    row["connector"] = LMCACHE_CONNECTOR
    row["connector_module"] = LMCACHE_MODULE
    row["connector_class"] = LMCACHE_CONNECTOR
    row["expected_connector_resolution"] = {
        "module": LMCACHE_MODULE,
        "class": LMCACHE_CONNECTOR,
        "supports_hma": True,
        "hma_enabled": True,
        "legacy_ipc": True,
        "exports_fd": False,
        "enable_extensible_kv_cache": False,
    }
    row["lmcache_server_argv"] = list(LMCACHE_SERVER_ARGV)
    return row


def make_base_row(spec: ModelSpec, lane: str, image: str | None) -> JsonObject:
    """Create a base-lane declaration using the model's target posture."""
    argv = list(spec.target_args)
    if lane == "guided":
        argv += ["--structured-outputs-config", GUIDED_SO_CONFIG]
    row = make_row(
        spec,
        lane=lane,
        kind="base",
        posture="target",
        checkpoint=spec.target_checkpoint,
        checkpoint_repo=spec.target_repo,
        checkpoint_quant_method=spec.target_quant_method,
        argv=argv,
        requested=spec.target_requested,
        resolved=spec.target_resolved,
        image=image,
    )
    row["face"] = {
        "prefill_decode": "b",
        "guided": "c",
        "resource_proof": "all",
    }.get(lane, "a")
    if spec.name == GEMMA and lane == "nontext":
        row["criterion"] = "path proof; template-tail loop is not a description claim"
        row["target_checkpoint_must_not_be_substituted"] = True
    if spec.name != GEMMA and lane == "guided":
        row["requires_reproof"] = True
        row["prior_disposition"] = (
            "compact-whitespace red on some Qwen postures; re-prove on candidate"
        )
    return row


def make_mtp_row(spec: ModelSpec, image: str | None) -> JsonObject:
    """Create the three-draft-token MTP declaration for a Qwen model."""
    row = make_row(
        spec,
        lane="mtp",
        kind="mtp",
        posture="target",
        checkpoint=spec.target_checkpoint,
        checkpoint_repo=spec.target_repo,
        checkpoint_quant_method=spec.target_quant_method,
        argv=spec.target_args,
        requested=spec.target_requested,
        resolved=spec.target_resolved,
        image=image,
    )
    row["face"] = "a"
    row["draft_tokens"] = 3
    return row


def build_rows(image: str | None = None) -> list[JsonObject]:
    """Return all 83 declarative rows in the gate's enumeration order."""
    rows: list[JsonObject] = []
    for spec in MODEL_SPECS:
        for posture in gate.POSTURES:
            rows.append(make_posture_row(spec, posture, image))
        for posture in gate.POSTURES:
            rows.append(make_lmcache_row(spec, posture, image))
        for lane in gate.BASE_LANES:
            rows.append(make_base_row(spec, lane, image))
        if spec.name != GEMMA:
            rows.append(make_mtp_row(spec, image))
    # The row table declares every lane, including the four not-applicable
    # Gemma FP8-checkpoint rows, so the disposition stays visible; the
    # gate's required set is the feasible subset.
    expected = len(gate.all_required_lanes()) + len(gate.all_not_applicable_lanes())
    if len(rows) != expected:
        raise ProducerError(f"row table has {len(rows)} rows, expected {expected}")
    keys = [(row["model"], row["lane"]) for row in rows]
    if len(set(keys)) != len(keys):
        raise ProducerError("row table contains duplicate model/lane keys")
    return rows


def read_jsonl(path: Path) -> list[JsonObject]:
    """Read observed JSON-lines objects with line-numbered errors."""
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as exc:
        raise ProducerError(f"cannot read {path}: {exc}") from exc
    records: list[JsonObject] = []
    for line_number, line in enumerate(text.splitlines(), start=1):
        if not line.strip():
            continue
        try:
            value = json.loads(line)
        except json.JSONDecodeError as exc:
            raise ProducerError(
                f"{path}:{line_number}: invalid JSON: {exc.msg}"
            ) from exc
        if not isinstance(value, dict):
            raise ProducerError(f"{path}:{line_number}: record is not an object")
        records.append(value)
    return records


def dispatch_matches(actual: Any, expected: JsonObject) -> bool:
    """Compare requested/resolved dispatch while allowing proof metadata."""
    return (
        isinstance(actual, dict)
        and actual.get("requested") == expected["requested"]
        and actual.get("resolved") == expected["resolved"]
    )


def compare_green_record(row: JsonObject, record: JsonObject, image: str) -> None:
    """Refuse a green record that disagrees with its declarative row."""
    key = f"{row['model']}/{row['lane']}"
    if record.get("image") != image:
        raise ProducerError(f"{key}: green record image does not match")
    for field in ("checkpoint", "checkpoint_quant_method", "argv"):
        if record.get(field) != row[field]:
            raise ProducerError(f"{key}: green record {field} does not match")
    if not dispatch_matches(record.get("dispatch"), row["dispatch"]):
        raise ProducerError(f"{key}: green record dispatch does not match")
    if row["kind"] in {"posture", "lmcache"}:
        runtime = record.get("runtime_quantization")
        if not isinstance(runtime, dict):
            raise ProducerError(f"{key}: green record runtime_quantization is missing")
        expected_runtime = row["runtime_quantization"]
        for field in ("model_quantization", "kv_cache_dtype"):
            if runtime.get(field) != expected_runtime[field]:
                raise ProducerError(
                    f"{key}: green record runtime_quantization {field} does not match"
                )
    if row["kind"] == "lmcache":
        if record.get("kv_transfer_config") != row["kv_transfer_config"]:
            raise ProducerError(f"{key}: LMCache config does not match")
        if record.get("connector") != row["connector"]:
            raise ProducerError(f"{key}: connector does not match")
        resolution = record.get("connector_resolution")
        expected_resolution = row["expected_connector_resolution"]
        if not isinstance(resolution, dict):
            raise ProducerError(f"{key}: connector_resolution is missing")
        for field in (
            "module",
            "class",
            "supports_hma",
            "hma_enabled",
            "legacy_ipc",
            "exports_fd",
            "enable_extensible_kv_cache",
        ):
            if resolution.get(field) != expected_resolution[field]:
                raise ProducerError(
                    f"{key}: connector_resolution {field} does not match"
                )


def merge_records(
    rows: list[JsonObject], observed: list[JsonObject], root: Path, image: str
) -> list[JsonObject]:
    """Validate observed records and emit them in canonical row order."""
    by_key = {(row["model"], row["lane"]): row for row in rows}
    selected: dict[tuple[str, str], JsonObject] = {}
    for index, record in enumerate(observed, start=1):
        model = record.get("model")
        lane = record.get("lane")
        if not isinstance(model, str) or not isinstance(lane, str):
            raise ProducerError(f"observed record {index}: model/lane must be strings")
        key = (model, lane)
        if key not in by_key:
            raise ProducerError(f"observed record {index}: unknown lane {model}/{lane}")
        if key in selected:
            raise ProducerError(f"observed record {index}: duplicate {model}/{lane}")
        if record.get("status") not in gate.STATUSES:
            raise ProducerError(f"observed record {index}: invalid status")
        row = by_key[key]
        if not row["feasible"]:
            raise ProducerError(
                f"{model}/{lane}: not-applicable row accepts no observed record"
            )
        try:
            errors = gate.validate_record(root, model, lane, record, image)
        except (KeyError, TypeError, ValueError) as exc:
            raise ProducerError(f"{model}/{lane}: malformed record: {exc}") from exc
        if errors:
            raise ProducerError(f"{model}/{lane}: " + "; ".join(errors))
        if record["status"] == "green":
            compare_green_record(row, record, image)
        selected[key] = record
    return [
        selected[(row["model"], row["lane"])]
        for row in rows
        if (row["model"], row["lane"]) in selected
    ]


def render_jsonl(records: list[JsonObject]) -> str:
    """Render stable JSON-lines bytes with one final newline per record."""
    return "".join(
        json.dumps(record, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
        + "\n"
        for record in records
    )


def emit(records: list[JsonObject], output: str | None) -> None:
    """Write JSONL to stdout or to a newline-exact output file."""
    text = render_jsonl(records)
    if output is None:
        sys.stdout.write(text)
        return
    path = Path(output)
    with path.open("w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    """Parse the producer's row-table and evidence-merge command line."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rows", action="store_true", help="emit declarative rows")
    parser.add_argument("--merge", action="store_true", help="merge observed JSONL")
    parser.add_argument("--input", help="observed JSONL input for --merge")
    parser.add_argument("--output", help="output JSONL; default is stdout")
    parser.add_argument("--root", default=str(Path(__file__).resolve().parents[2]))
    parser.add_argument("--image", help="required candidate image digest for --merge")
    args = parser.parse_args(argv)
    if args.rows and args.merge:
        parser.error("--rows and --merge are mutually exclusive")
    if args.merge:
        if not args.input:
            parser.error("--merge requires --input")
        if not args.image:
            parser.error("--merge requires --image")
    elif args.input:
        parser.error("--input requires --merge")
    return args


def main(argv: list[str] | None = None) -> int:
    """Run row declaration or evidence merging and return a process status."""
    args = parse_args(argv)
    root = Path(args.root).resolve()
    try:
        rows = build_rows(args.image)
        if args.merge:
            observed = read_jsonl(Path(args.input))
            records = merge_records(rows, observed, root, args.image)
            emit(records, args.output)
        else:
            emit(rows, args.output)
    except (ProducerError, OSError) as exc:
        print(f"produce_certificate: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
