#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
r"""Generate the P10 certificate declaration manifest and battery spec.

`produce_certificate.py` is the declaration and evidence-merge authority.
This tool translates all of those declarations into the battery's external-spec
interface; it does not infer a posture from the battery's legacy tables and
never assigns certificate evidence or a green status.

Usage (manifest generation is local and does not touch a rig)::

    python tools/vllm-xpu/run_certificate.py \
        --image vllm-xpu:v0.36.0-106a6bd8 \
        --image-digest sha256:<digest> --out .scratch/certificate-launch

The output is a manifest for a separately planned rig leg.  This tool has no
rig transport and does not execute rows; shipping and launching remain separate
operations under `docs/xpu/rig-manual.md`.  Declaratively infeasible rows stay
in the manifest and are never substituted.
"""

from __future__ import annotations

import argparse
import json
import shlex
import sys
from pathlib import Path
from typing import Any

import produce_certificate as producer
import regex as re

JsonObject = dict[str, Any]
QWEN_SAMPLING = '{"temperature":0.7,"top_p":0.80,"top_k":20,"presence_penalty":1.5}'
SAMPLING = {
    "qwen3.8-27b-fp8": QWEN_SAMPLING,
    "qwen4-35b-a3b-fp8": QWEN_SAMPLING,
    "gemma-4-31b": '{"temperature":1.0,"top_p":0.95,"top_k":64}',
}
BASE_FACES = {
    "boot": ("census",),
    "serve": ("battery",),
    "output_battery": ("battery",),
    "prefill_decode": ("bench",),
    "nontext": ("nontext",),
    "guided": ("guided",),
    "resource_proof": ("battery", "census"),
}


class LaunchError(Exception):
    """Report an invalid declaration or launch request."""


def option_value(args: list[str], option: str) -> str | None:
    """Return an option's following value, or None when it is absent."""
    for index, arg in enumerate(args):
        if arg == option:
            if index + 1 >= len(args):
                raise LaunchError(f"{option} has no value")
            return args[index + 1]
    return None


def speculative_face(args: list[str]) -> str:
    """Translate the declared speculative config to the census's P_SPEC form."""
    value = option_value(args, "--speculative-config")
    if value is None:
        return "none"
    try:
        config = json.loads(value)
    except json.JSONDecodeError as exc:
        raise LaunchError(f"invalid --speculative-config JSON: {exc.msg}") from exc
    if not isinstance(config, dict):
        raise LaunchError("--speculative-config must be a JSON object")
    method = config.get("method")
    count = config.get("num_speculative_tokens")
    if method is None:
        return "none"
    if not isinstance(method, str) or not method or not isinstance(count, int):
        raise LaunchError("speculative config needs method and integer token count")
    return f"{method}:{count}"


def launch_id(index: int, row: JsonObject) -> str:
    """Return a stable, filesystem-safe identifier for one declaration."""

    def slug(value: str) -> str:
        return re.sub(r"[^A-Za-z0-9_.-]+", "_", value)

    lane = slug(row["lane"].replace(":", "_"))
    return f"cert_{index:02d}_{slug(row['model'])}_{row['kind']}_{lane}"


def faces_for(row: JsonObject) -> tuple[str, ...]:
    """Choose only the existing battery faces needed by this declaration."""
    if row["kind"] in {"posture", "lmcache", "mtp"}:
        return ("battery", "census")
    if row["kind"] == "base":
        return BASE_FACES[row["lane"]]
    raise LaunchError(f"unknown row kind {row['kind']!r}")


def declaration_args(row: JsonObject) -> list[str]:
    """Remove the guided boot's own option before the battery adds it."""
    args = list(row["argv"])
    if row["kind"] == "base" and row["lane"] == "guided":
        args = producer.without_option(tuple(args), "--structured-outputs-config")
    return args


def bash_array(name: str, values: list[str]) -> str:
    """Render one Bash array assignment with shell-safe literal values."""
    return f"{name}=(" + " ".join(shlex.quote(value) for value in values) + ")"


def render_spec_case(entry: JsonObject) -> str:
    """Render the exact P_* assignments for one feasible declaration."""
    row = entry["declaration"]
    args = declaration_args(row)
    if not isinstance(row["checkpoint"], str) or not row["checkpoint"]:
        raise LaunchError(f"{entry['id']}: feasible row has no checkpoint")
    model = row["model"]
    if model not in SAMPLING:
        raise LaunchError(f"{entry['id']}: no sampling recipe for {model}")
    kv = option_value(args, "--kv-cache-dtype") or "auto"
    eager = "True" if "--enforce-eager" in args else "False"
    trc = "1" if "--trust-remote-code" in args else "0"
    template = "1" if "--chat-template" in args else "0"
    lmcache = row["kind"] == "lmcache"
    server = list(row.get("lmcache_server_argv", [])) if lmcache else []
    if lmcache and len(server) < 2:
        raise LaunchError(f"{entry['id']}: LMCache server argv is incomplete")
    config = (
        json.dumps(row["kv_transfer_config"], separators=(",", ":")) if lmcache else ""
    )
    lines = [
        f"    {shlex.quote(entry['id'])})",
        f"      P_MODEL={shlex.quote(row['checkpoint'])}",
        f"      P_KIND={shlex.quote(row['endpoint'])}",
        (
            f"      P_EAGER={eager} P_KV={shlex.quote(kv)} "
            f"P_SPEC={shlex.quote(speculative_face(args))} P_TRC={trc}"
        ),
        "      P_SO=auto P_WS=False P_DESCRIBE=0",
        f"      P_SAMPLE={shlex.quote(SAMPLING[model])}",
        f"      P_TEMPLATE={template}",
        f"      {bash_array('P_ARGS', args)}",
        f"      {bash_array('P_ENV', list(row['env']))}",
        f"      P_LMCACHE={1 if lmcache else 0}",
        f"      {bash_array('P_LMCACHE_SERVER', server)}",
        f"      P_KV_CONFIG={shlex.quote(config)}",
        "      P_CONNECTOR_MODULE=" + shlex.quote(row.get("connector_module", "")),
        "      P_CONNECTOR_CLASS=" + shlex.quote(row.get("connector_class", "")),
        "      ;;",
    ]
    return "\n".join(lines)


def render_spec_file(entries: list[JsonObject]) -> str:
    """Render the external-spec include consumed by run_battery.sh."""
    feasible = [entry for entry in entries if entry["feasible"]]
    infeasible = [entry for entry in entries if not entry["feasible"]]
    declaration_names = " ".join(shlex.quote(entry["id"]) for entry in entries)
    names = " ".join(shlex.quote(entry["id"]) for entry in feasible)
    refused_names = " ".join(shlex.quote(entry["id"]) for entry in infeasible)
    cases = "\n".join(render_spec_case(entry) for entry in feasible)
    face_cases = "\n".join(
        f"    {shlex.quote(entry['id'])})\n"
        f"      printf '%s\\n' {shlex.quote(' '.join(entry['faces']))}\n"
        "      ;;"
        for entry in feasible
    )
    return f"""# Generated by run_certificate.py; do not edit by hand.
certificate_declaration_names=({declaration_names})
certificate_posture_names=({names})
certificate_infeasible_names=({refused_names})
certificate_posture_known() {{
  local name
  for name in "${{certificate_declaration_names[@]}}"; do
    [ "$name" = "$1" ] && return 0
  done
  return 1
}}
certificate_posture_feasible() {{
  local name
  for name in "${{certificate_posture_names[@]}}"; do
    [ "$name" = "$1" ] && return 0
  done
  return 1
}}
certificate_posture_faces() {{
  case "$1" in
{face_cases}
    *) return 1 ;;
  esac
}}
certificate_posture_spec() {{
  case "$1" in
{cases}
    *) return 1 ;;
  esac
}}
"""


def build_entries(rows: list[JsonObject]) -> list[JsonObject]:
    """Attach stable launch identities and face selections to every row."""
    entries: list[JsonObject] = []
    for index, row in enumerate(rows, start=1):
        entry = {
            "id": launch_id(index, row),
            "model": row["model"],
            "lane": row["lane"],
            "kind": row["kind"],
            "feasible": row["feasible"],
            "faces": list(faces_for(row)) if row["feasible"] else [],
            "output": f"rows/{launch_id(index, row)}",
            "declaration": row,
            "certificate_evidence": "unmeasured",
        }
        if not row["feasible"]:
            entry["skip_reason"] = row.get(
                "reason", "declaratively infeasible; no checkpoint substitution"
            )
        entries.append(entry)
    identifiers = [entry["id"] for entry in entries]
    if len(set(identifiers)) != len(identifiers):
        raise LaunchError("launch identifiers are not unique")
    return entries


def write_new(path: Path, text: str) -> None:
    """Write a generated text file without silently replacing prior output."""
    if path.exists():
        raise LaunchError(f"refusing to overwrite {path}")
    path.write_text(text, encoding="utf-8", newline="\n")


def write_manifest(
    out: Path, entries: list[JsonObject], image_ref: str, image_digest: str | None
) -> tuple[Path, Path]:
    """Write the complete declaration manifest and its Bash spec include."""
    launcher = out / "launcher"
    launcher.mkdir(parents=True, exist_ok=True)
    manifest = {
        "image": image_ref,
        "image_digest": image_digest,
        "rows": entries,
        "battery": {
            "runner": "tools/vllm-xpu/run_battery.sh",
            "spec": "launcher/posture_specs.sh",
            "execution": "manifest only; no rig transport",
        },
        "certificate_claim": "none; observed evidence is merged separately",
    }
    manifest_path = launcher / "manifest.json"
    spec_path = launcher / "posture_specs.sh"
    manifest_text = json.dumps(manifest, indent=2, sort_keys=True) + "\n"
    spec_text = render_spec_file(entries)
    for path in (manifest_path, spec_path):
        if path.exists():
            raise LaunchError(f"refusing to overwrite {path}")
    write_new(manifest_path, manifest_text)
    write_new(spec_path, spec_text)
    return manifest_path, spec_path


def main(argv: list[str] | None = None) -> int:
    """Generate a declaration-driven manifest without executing a battery."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--image", required=True, help="Docker image reference")
    parser.add_argument(
        "--image-digest", help="candidate image digest for declarations"
    )
    parser.add_argument("--out", type=Path, required=True, help="manifest output root")
    args = parser.parse_args(argv)
    try:
        rows = producer.build_rows(args.image_digest or args.image)
        entries = build_entries(rows)
        out = args.out.resolve()
        manifest_path, spec_path = write_manifest(
            out, entries, args.image, args.image_digest
        )
        print(f"LAUNCH_MANIFEST {manifest_path} rows={len(entries)}")
        print(f"LAUNCH_SPEC {spec_path}")
        return 0
    except (LaunchError, producer.ProducerError) as exc:
        print(f"LAUNCH_ERROR {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
