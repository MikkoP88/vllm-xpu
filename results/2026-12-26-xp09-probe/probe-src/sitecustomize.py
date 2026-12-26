# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""PYTHONPATH entry for the XP-09 probe hook: `site` imports this in
every python process of the engine (parent + TP workers + EngineCore);
it loads the capture hook, which stays inert without XP09_PROBE_DIR.
The probe driver ships this dir as <probedir>/sitecustomize.py."""

import os

if os.environ.get("XP09_PROBE_DIR"):
    try:
        import xp09_probe_hook  # noqa: F401  (installs at import)
    except Exception:
        pass
