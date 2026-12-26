# XP-09 on-legs: the MX-KV lane measured end-to-end (2026-12-26)

**XP09_ONLEGS_VERDICT: GREEN IMPLEMENTATION, MIXED MEASUREMENT, ONE
PROVEN-OPEN QUESTION.** Both boot-defect classes are closed from bytes
and both fixes are landed (both remotes readback-equal): the parser
ring (fix-1, `4463646509`) and the raw-dict consumer (fix-2,
`106a6bd85c`). On the fix-2 image (`vllm-xpu:v0.36.0-106a6bd8`) both
MX-KV postures boot, serve, capture graphs (`FULL_AND_PIECEWISE`) and
run MTP k3 end-to-end. The mxfp4 leg is runner-green (ok=18 fail=0);
the mxfp8 leg is 17/18 with one in-boot repeat drift inside a
degenerate generation. The lane's generation quality is measured
**defective against its own format's precision floor** — proven
precision-independent from the banked bytes — and the root cause is
OPEN (named suspect classes, no fix shipped, the KV round-trip probe
is the next rung).

## The ladder (three launches, six legs, the honest ledger)

| Launch | Image | Legs | Result |
| --- | --- | --- | --- |
| 1 (09:02:40Z) | `v0.36.0-e8c3e335` | mx8kv, mx4kv | both rc=1 — the parser ring: `RuntimeError: Failed to infer device type` at arg-parser build, both postures |
| 2 (09:51:14Z) | `v0.36.0-44636465` | mx8kv-fix, mx4kv-fix | both rc=1 — `KeyError: 'mxfp8'` / `'mxfp4'` at `GPUModelRunner.__init__` (`model_runner.py:240`, the raw `STR_DTYPE_TO_TORCH_DTYPE` read before attention selection) |
| 3 (10:20:49Z) | `v0.36.0-106a6bd8` | mx8kv-fix2, mx4kv-fix2 | the fix-2 pair: mxfp8 rc=1 (ok=17 fail=1), mxfp4 rc=0 (ok=18 fail=0) |

Every leg left the rig clean (`QUIESCE_CLOSE_OK`, `CHAIN_STOPPED_OK
device=free`); no launch touched the rig's incumbent serving
container. The runner is the committed
twin-proven bytes throughout (md5 `242fa20f`, unchanged, no
re-validation owed).

## The two defect classes (root-caused from bytes, both closed)

1. **The parser ring** (launch 1). The serve CLI resolves the platform
   from inside `vllm.config.cache`'s own import; a platform-module-body
   registration imports `vllm.config.cache` mid-body, the circular
   ImportError is swallowed at DEBUG, XPU drops from the walk, and the
   parser build dies (`UnspecifiedPlatform` → `device.py` RuntimeError).
   Fix-1: the MX names ride the `CacheDType` Literal; the handlers
   register at attention routing (`vllm/platforms/xpu.py`). Proven by
   the fix-1 image verify (`xp09_cli_fix.log`: `serve --help` clean;
   `xp09_walk_fix.log`: the walk reaches XPU and registers) and by both
   launch-2 legs parsing and validating the dtype green through to the
   EngineCore config.
2. **The raw-dict consumer** (launch 2). `GPUModelRunner.__init__`
   reads `STR_DTYPE_TO_TORCH_DTYPE[cache_dtype]` raw, before attention
   selection, so the routing-time registration fires downstream of the
   consumer. Fix-2 (the tag's own form for in-tree platform dtypes —
   every `turboquant_*`/`octave_*` name is a static literal): `mxfp8`
   and `mxfp4` join the dict statically as `torch.uint8`; the
   registration keeps only the handler semantics. Proven by the fix-2
   image verify (in-image unit **45 passed** incl. the new static-entry
   pin; `xp09_walk_fix2.log`: the walk registers `MXFP_ATTN ->
   vllm.v1.attention.backends.mxfp_attn.MxfpAttentionBackend`) and by
   both launch-3 legs booting and serving green.

## The measurement (fix-2 legs, `battery,census,bench`)

| Lane | solo | agg | prefill8k | prefill32k | in-boot repeat |
| --- | --- | --- | --- | --- | --- |
| stock tag (banked leg 4) | 83.962 | 227.983 | 2162.4 | 2314.51 | — |
| fork fp8 KV (`ib-xp20-on`, dev72) | 83.851 | 221.576 | 2217.87 | 2563.23 | — |
| fork mxfp8 KV (dev84) | 71.8165 | 177.01 | 2208.78 | 2571.7 | 8/9 |
| fork mxfp4 KV (dev84) | 72.86 | 189.643 | 1993.22 | 2533.06 | 9/9 |

The engine configs of the fix-2 legs and the fork fp8 reference are
byte-identical except `kv_cache_dtype` (same graphs, same MTP k3, same
seed, same chunked prefill — the censuses and engine lines banked in
`launch3-fix2/`). Prefill: mxfp8 is at/above both references on both
prefill lanes; mxfp4 prefill8k is 7.8% below stock (the 4-bit
quantize cost), prefill32k +9.4% above stock. Decode: both MX lanes
carry a 14–20% unpack/dequant tax vs fp8.

## The greedy compare (the calibration closes the attribution)

| Compare | Same |
| --- | --- |
| fork fp8 KV vs stock tag | **18/18** (the calibration) |
| mxfp8 vs stock | 1/9 |
| mxfp4 vs stock | 1/9 |
| mxfp8 vs fork fp8 KV | 1/9 |
| mxfp4 vs fork fp8 KV | 1/9 |
| mxfp8 vs mxfp4 | **6/9** |

The calibration is the decisive datum: the fork's **fp8_e4m3** KV lane
— the same 8-bit element precision as mxfp8, per-tensor scale —
reproduces the stock tag's greedy answers byte-exact on all 9 cells
per boot
(`results/2026-12-26-xp09-onlegs/compare/xp09kv_fix2_compare_calibration.md`),
across 72
fork commits, the XPU platform, graphs and MTP. Against that floor:

- both MX lanes diverge on 8/9 cells with the same shapes — the
  `prompt00` cell degenerates into a `3333…` loop capped at 128
  tokens, `prompt05` emits `Bonjour.` with `stop_reason=248044`, the
  thinking cell collapses into quote-repetition at the 512-token
  reasoning cap (`prompt03` greedy alone stays byte-identical on both
  lanes);
- the two lanes are byte-identical to **each other** on 6/9 cells,
  including every degenerate cell — an 8-bit-element format and a
  4-bit-element format producing the same byte-exact degenerate
  continuations;
- therefore the perturbation is **precision-independent**: the cause
  lives in the shared MX mechanism — the E8M0 group-scale path, the
  unpack/dequant read path, or store-boundary effects at real request
  geometry — not in element quantization noise. A correct
  E4M3-plus-group-scales lane should be at least as accurate as
  per-tensor fp8 (finer dynamic-range adaptation), so the measured
  degree is a defect signature, not the format's inherent error;
- the unit pins prove the store/decode pair exact on crafted
  fixtures, so the uncovered surface is what real serving exercises
  beyond them: partial groups at chunked-prefill boundaries, the
  paged-layout interplay, MTP draft reads.

The in-boot repeat drift (mxfp8 only, the leg's one red): the
`prompt03_thinking` reasoning texts differ at offset 204 with lengths
692 vs 872 — both runs are already inside the degenerate
quote-repetition, and the drift is the loop's phase, not a stable
answer flipping
(`results/2026-12-26-xp09-onlegs/compare/xp09kv_pcell_diff.md`). The
mxfp4 lane is
fully stable (9/9) across the same face.

## The open question (no fix before its cause is proven)

The next rung splits the suspects: an **in-image KV round-trip probe
over a real prefill** — store the engine's own K/V through the MX
quantizer, read it back through the decode path, and compare against
a reference MX quantization of the same tensors — separating the
E8M0-scale suspect from the read-path suspect. Per the
root-cause-before-fix law no fix ships before that probe names the
class; the MX-KV lane stays a working candidate, ungated.

## The bank

449 files: the three launch groups (the two refused pairs kept as the
honest root-caused records — the parser-ring pair and the KeyError
pair — plus the fix-2 measurement pair with both boots' serve logs,
batteries, censuses and bench dirs), the image-verify logs (probe,
CLI, walk, unit, build for both fix images), the compare material
(four compares + the per-cell diff + both deriving scripts), this
verdict and the SHA256SUMS. Addresses censused per class before
staging and masked byte-exactly (see
`results/REDACTION-2026-12-26-xp09-onlegs.md`: 14 rig forms
length-neutral, 6 pool forms +7 each, 198 gateway and 6 bridge-ip
forms +1 each, total byte delta +246, native CR counts preserved;
loopback/bind-all and pip-version literals censused and left as-is;
the HF token never appears in any banked byte).
