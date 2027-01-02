# VERDICT — cert39-48 Qwen4 LMCache matrix leg (2027-01-02)

RUNNER_SUMMARY ok=20 fail=10 — CHAIN_STOPPED_OK device=free —
KERNEL_EVENTS_OK window=0 before=32 after=32 reboot=0 (no GPU-fault
class; the kernel rings kept as fail evidence; QUIESCE_CLOSE_OK).
The leg ran the ten Qwen4 LMCache rows of the 83-row enumeration
(cert_39 through cert_48 — the law-12 support+validation seats:
LMCache ON over each posture, LMCacheMPConnector kv_both, the
runner's lmcache server at port 5555, l1 5 GiB) on the candidate
image vllm-xpu:v0.36.0-106a6bd8 at TP2, MTP k3 with
index_share_for_mtp_iteration, gmu 0.96, the rust frontend, host
port 8001, through the certificate interface with the committed
runner bytes (sha256 bb5cecb6..., pinned by
p10leg4/runner_sha256.txt — unchanged from the prior bank, no
re-ship). Timeline 13:18:25Z preflight to 14:29:42Z close done,
ten boots, every container a clean exit the runner counted and
moved past — never a wedge.

## The honest verdict: ALL TEN RED — the D-35 prediction refuted

The leg plan predicted three green fp8 seats and seven red seats
carrying the three classes already byte-proven on the non-LMC
posture twins. The bytes refuted the prediction: the seven
predicted reds closed on exactly their predicted classes, AND the
three predicted-green fp8 seats (cert_39, cert_40, cert_46) closed
red on a NEW fourth class — the LMC integration's own defect,
root-caused below per the plan's red criteria (a red on a
predicted-green seat is a new finding and gets the full law-13 +
law-14 treatment at the close; nothing was patched mid-leg).

| Row | Posture | Verdict | Class (byte-proven from the row's own serve.log) |
| --- | --- | --- | --- |
| cert_39 | lmcache:fp8_checkpoint | RED | CLASS 4 — the group-specs API skew |
| cert_40 | lmcache:fp8_online | RED | CLASS 4 (boot PASSED the KV wall first: `Available KV cache memory: 5.75 GiB`) |
| cert_41 | lmcache:mxfp8_online | RED | CLASS 1 — the MX-online vision-divisibility rule |
| cert_42 | lmcache:mxfp4_online | RED | CLASS 1 |
| cert_43 | lmcache:fp8_kv (bf16 ckpt) | RED | CLASS 3 — the bf16-weights memory wall |
| cert_44 | lmcache:mxfp8_kv | RED | CLASS 2 — the Qwen4-XPU QSA KV support matrix |
| cert_45 | lmcache:mxfp4_kv | RED | CLASS 2 |
| cert_46 | lmcache:fp8_checkpoint_fp8_kv | RED | CLASS 4 (KV wall passed: 4.77 GiB) |
| cert_47 | lmcache:mxfp8_online_mxfp8_kv | RED | CLASS 1 (the online half dies first) |
| cert_48 | lmcache:mxfp4_online_mxfp4_kv | RED | CLASS 1 |

The ordering law held in every log: the model-load classes fire
before the connector frame, so only the seats whose posture passes
model load ever reach the class-4 crash — exactly cert_39/40/46.

## Class 4 — the lmcache-0.5.8 x v0.36.0 group-specs API skew

The three feasible seats all died at the same frame, byte-stable
across both TP workers in all three logs (4 shim frames per log):

    gpu_worker.py:1031 initialize_from_config
      -> kv_transfer_state.py:86 ensure_kv_transfer_initialized
      -> factory.py:84 create_connector (LMCacheMPConnector)
      -> lmcache/integration/vllm/lmcache_mp_connector.py:654 __init__
         validate_kv_cache_groups(kv_cache_config)
      -> lmcache/integration/vllm/kv_cache_group_edits.py:179
         for spec in group_specs(group)
      -> lmcache/integration/vllm/kv_cache_groups.py:181 group_specs
         return list(group.distinct_specs)
    AttributeError: 'KVCacheGroup' object has no attribute 'distinct_specs'

Root cause, from the bytes of both sides: lmcache 0.5.8's
`group_specs` shim reads `getattr(group, "kv_cache_specs", None)`
and branches on `isinstance(specs, dict)` — but v0.36.0's
`KVCacheGroup` DECLARES `kv_cache_specs: dict[str, KVCacheSpec]`
(vllm/v1/kv_cache_interface.py:806 at the tag), so the isinstance
test is ALWAYS true, the dict-fallback branch is unreachable, and
the taken branch unconditionally reads `group.distinct_specs` —
an attribute that exists in NO vllm (zero hits at v0.36.0rc1, at
the v0.36.0 GA tag, and at main 89353a379f). The shim's own
docstring ("On new vLLM this is `distinct_specs`") was written
against a vLLM shape that has never shipped. Every real boot of
the pair therefore crashes mechanically at worker init.

THE LAW-14 FIRST LOOKUP (global vLLM upstream first, at the tag
level): the pairing is UPSTREAM'S OWN — v0.36.0's
requirements/kv_connectors.txt pins `lmcache == 0.5.8` verbatim,
and the vllm-tree adapter `LMCacheMPConnectorUpstream`
(lmcache_mp_connector.py:602) imports `validate_kv_cache_groups`
and `group_specs` FROM the lmcache package, so both connector
implementations share the crashing import. Upstream's CI never
boots the pair: its LMCache tests are unit tests on interfaces
and mocks (tests/v1/kv_connector/unit/test_lmcache_integration.py,
test_lmcache_connector.py — `_StubLMCacheMPConnector` and config
translation only; no engine boot, no KVCacheGroup in the path).
A THREE-WAY upstream pairing gap: vllm pins a version whose shim
reads an attribute vllm never defined, and never tests the pair
live. The fork's delta over every file in the crash path is
EMPTY — never a fork regression. Verdict: absent-upstream; the
fix direction is deferred per law 13 to its own gated rung (an
LMCache release-history lookup for a version whose group_specs
matches the v0.36.0 shape, or a minimal fork shim naming the
upstream gap in the law-14 deviation form, plus the upstream
report) — never a mid-leg patch.

## Classes 1-3 — the predicted carry-overs, confirmed byte-for-byte

Class 1 (cert_41/42/47/48): upstream's MX-online
vision-divisibility rule raises `ValueError: MXFP8/MXFP4 requires
input_size_per_partition (2152) to be divisible by 32` at
online/mxfp8.py:70 and mxfp4.py:111-116 — unchanged with LMCache
on (the fork's delta empty, no vision-exclusion mechanism
exists).

Class 2 (cert_44/45): upstream's Qwen4-XPU QSA KV support matrix
raises `NotImplementedError: XPU Qwen4 QSA requires a BF16,
FP8-e4m3 or NVFP4 KV cache` at qwen4_exp/xpu/qsa.py:433 in the
image (:434 at both upstream tags) — MX KV refused BY UPSTREAM
DESIGN.

Class 3 (cert_43): the bf16-weights memory wall — `Cannot
auto-fit max_model_len: not enough GPU memory available to serve
even a single token` at kv_cache_planning.py:1198 — the bf16
checkpoint cannot fit at TP2 with LMCache's share taken, exactly
as its non-LMC twin.

## Defect A — the fork-owned lmcache-server wrapper argv (never a gate)

Every posture's serve log also carries the wrapper defect
(2 lines x 10 logs = 20 total): the runner's lmcache-server
wrapper invokes the legacy-L1 form without `--eviction-policy`,
and lmcache 0.5.8's parse_args_to_config
(lmcache/v1/distributed/config.py:1253) raises `ValueError:
Legacy L1 configuration requires --l1-size-gb and
--eviction-policy`; the server died ~35 s in and the wrapper
exec'd vllm anyway. Fork-owned runner/tooling class, recorded
here; the fix (both flags, or the non-legacy config form) joins
the class-4 fix rung. It never gated a posture — every seat's
verdict stands on its own class bytes.

## The bank

Fetched per the born-redacted chain: the rig-side manifest + tar,
scp, md5 both ends equal, `md5sum -c` 82/82 OK, the transport tar
moved off the bank. The wholesale RFC1918 census over the 84-file
tree found exactly one address class (the EngineCore bridge-ip
form, x1 per serve log — no gateway forms exist this leg, every
boot died at init); masked count-asserted with the inherited
banked mask set (+10 bytes, CR/line counts preserved, as-fetched
digests asserted against the manifest before the pass, raw
pre-redaction digests retained in raw-serve-log-md5.txt,
zero-hit re-census, HF token never appears) —
results/REDACTION-2027-01-02-cert39-48-qwen4-lmc-matrix.md.

## Disposition and next

The ten LMC rows are delivered as real-data records for the
83-row enumeration. The seven MX/bf16 rows inherit the same
byte-proven classes as their non-LMC twins (cert_31-38 bank) —
the certificate disposition set. The three fp8 seats (the law-12
support+validation seats) are blocked SOLELY by class 4: they
cannot go green on this image pair by any spec-side change —
cert_40's own bytes prove the boot passes the KV wall and dies
only at the connector frame. The class-4 fix rung (LMCache pin
or shim + the defect-A wrapper fix) is the next gated decision
point, each candidate with its own D-35 plan + twin; until it
lands, the fp8-LMC rows join the disposition set, owner-reviewed
at the cut. The remaining campaign legs (the base lanes, the mtp
row, the qwen3.8 and gemma matrices — whose own LMC rows are
blocked by the same class 4) continue per the ledger.
