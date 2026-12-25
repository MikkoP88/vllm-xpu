# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""The VLLM_XPU_WARMUP_FULLSIZE gate.

With the knob on, the boot warmup runs the full-token-budget
chunked-prefill steps the extensible-KV sizing path runs, in both packing
forms; with it off, the warmup builds only the small scheduler-realistic
steps (the stock boot), and no step reaches the full budget.
"""

import pytest

from tests.v1.worker.test_gpu_warmup_blocks import (
    _circular_group,
    _make_runner,
    _mamba_group,
)
from vllm.platforms import current_platform
from vllm.v1.worker.gpu.warmup import warmup_kernels

pytestmark = pytest.mark.skipif(
    not (current_platform.is_cuda_alike() or current_platform.is_xpu()),
    reason="warmup synchronizes on the accelerator",
)

MAX_BATCHED_TOKENS = 2048


class _TotalRecorder:
    """Records each step's total scheduled tokens."""

    def __init__(self) -> None:
        self.totals: list[int] = []

    def execute_model(self, scheduler_output) -> None:
        self.totals.append(scheduler_output.total_num_scheduled_tokens)

    def sample_tokens(self, grammar_output=None) -> None:
        return None


@pytest.mark.parametrize("num_spec_steps", [0, 3])
@pytest.mark.parametrize("knob", ["0", "1"])
def test_fullsize_gate(knob, num_spec_steps, monkeypatch):
    monkeypatch.setenv("VLLM_XPU_WARMUP_FULLSIZE", knob)
    recorder = _TotalRecorder()
    runner = _make_runner(
        [_mamba_group(enable_prefix_caching=False), _circular_group()],
        num_lookahead_tokens=num_spec_steps,
        num_spec_steps=num_spec_steps,
    )
    warmup_kernels(runner, recorder.execute_model, recorder.sample_tokens)

    assert recorder.totals, "warmup ran no steps"
    if knob == "1":
        assert MAX_BATCHED_TOKENS in recorder.totals
    else:
        assert MAX_BATCHED_TOKENS not in recorder.totals
