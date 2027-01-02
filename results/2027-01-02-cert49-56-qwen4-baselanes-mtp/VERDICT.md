# cert49-56: the Qwen4 base lanes and the MTP row — seven green, one declared re-proof red

The fifth certificate leg (p10leg5): the eight Qwen4-35B-A3B-fp8
rows of the 83-row enumeration that are not LMC and not the
cert_36 boot — the seven base lanes (boot, serve,
output_battery, prefill_decode, nontext, guided,
resource_proof) and the MTP row — each through its declared
faces on the candidate image `vllm-xpu:v0.36.0-106a6bd8`
(vllm v0.36.1.dev84+g106a6bd85), every boot on the proven-green
cert_36 target argv: `/models/qwen4-35b-a3b-fp8`, TP2, KV fp8,
MTP k3 with `index_share_for_mtp_iteration`, gmu 0.96, the rust
frontend, LMCache OFF. No LMC seat, so class 4 cannot fire; no
online quantization, so class 1 cannot fire; KV fp8 is inside
the QSA whitelist, so class 2 cannot fire; the fp8 checkpoint
fits, so class 3 cannot fire. The leg closed
`RUNNER_SUMMARY ok=46 fail=1`.

## Verdict

SEVEN GREEN, ONE RED — the red is the enumeration's own declared
re-proof seat, re-proven as the named class. The seven base-lane
rows each passed their full marker sets: the boot row's census
(the engine's own config line naming the candidate version,
cudagraph `FULL_AND_PIECEWISE`, KV fp8, speculative `mtp:3`), the
fixed output battery with hashes on both battery rows (17/17,
greedy-repeat 9/9), the prefill/decode bench row (eight rate
lanes green: solo 138.526, aggregated 319.716, prefill8k 4904.3
and prefill32k 5323.48 tok/s, two runs each), the non-text row's
real image and video generations (n_ok=2, no loop shapes, the
video answer deterministic across the repeat, the image answer
not — a record, not a gate), the resource-proof row's battery
plus census, and the MTP row's battery plus census. The guided
row (cert_54) is RED on its compact cell alone, exactly the
declared seat: the enumeration itself carries
`requires_reproof: True` with the prior disposition
"compact-whitespace red on some Qwen postures; re-prove on
candidate" — and the candidate re-proves it, byte-identically.
The three other grammar cells on the same boot are green, so
XGrammar binds the answer on the candidate; only the compact
switch is lost, exactly the recorded scope. The row joins the
disposition set for the owner review at the cut, its cause named
from bytes below; `CERT_CUT_ALLOWED` stays closed until every
enumeration row is green or dispositioned.

## The leg

| Leg | Close (UTC) | Commit | Runner sha256 | Result |
| --- | --- | --- | --- | --- |
| p10leg5, pid 3124732 | 2027-01-02T16:17:34Z | `a4e23b1ce1` | `bb5cecb6` (unchanged, no ship owed) | `RUNNER_SUMMARY ok=46 fail=1` |

No twin was owed: the runner bytes are the prior bank's pinned
sha, unchanged; the launch was one detached ssh call under the
nohup-stdin law and the leg ran to its own close with the devices
free throughout (`KERNEL_EVENTS_OK window=0 before=32 after=32
reboot=0`, `KERNEL_RINGS kept reason=fail`, `QUIESCE_CLOSE_OK`,
`CHAIN_STOPPED_OK device=free`). The fetched tree is 500 files
(497 under `p10leg5/`, the rig-side md5 manifest, the driver log,
the raw-digest record), every manifest digest verified at the
fetch; the mask pass and its note are
[`REDACTION-2027-01-02-cert49-56-baselanes-mtp.md`](../REDACTION-2027-01-02-cert49-56-baselanes-mtp.md).

## The rows

| Row | Faces declared | The markers | Verdict |
| --- | --- | --- | --- |
| cert_49 base_boot | census | `BOOT_OK` + `POSTURE_FLAGS_OK` + `ENGINE_CONFIG version=v0.36.1.dev84+g106a6bd85 ... kv_cache_dtype=fp8 speculative=mtp:3` + `STRUCTURED_OUTPUTS backend=auto` | GREEN |
| cert_50 base_serve | battery | `BATTERY_REPEAT greedy_same=9/9` + `OUTPUT_BATTERY_OK n_ok=17` | GREEN |
| cert_51 base_output_battery | battery | `BATTERY_REPEAT greedy_same=9/9` + `OUTPUT_BATTERY_OK n_ok=17` | GREEN |
| cert_52 base_prefill_decode | bench | `RATES_OK n_ok=8` (solo 138.526, agg 319.716, prefill8k 4904.3, prefill32k 5323.48 tok/s, runs=2 each) | GREEN |
| cert_53 base_nontext | nontext | `NONTEXT_OK n_ok=2 loop=0,0 same=0` + `NONTEXT_REPEAT image_same=0 video_same=1` | GREEN |
| cert_54 base_guided | guided | `GUIDED_JSON_OK` + `GUIDED_REGEX_OK` + `GUIDED_CHOICE_OK` + `GUIDED_COMPACT: FAIL bad_answer {"verdict": "yes", "tone": "casual"}` | RED — the declared re-proof seat |
| cert_55 base_resource_proof | battery census | `OUTPUT_BATTERY_OK n_ok=17` + `greedy_same=9/9` + the census family | GREEN |
| cert_56 mtp_mtp | battery census | `BOOT_OK` + `OUTPUT_BATTERY_OK n_ok=17` + `greedy_same=9/9` + `ENGINE_CONFIG ... speculative=mtp:3` + `POSTURE_FLAGS_OK` | GREEN |

The bench row's serve log also carries the two address classes
this campaign first sees here — the rig's own LAN form (the
bench client ran on the rig host) and the probing pool client —
both masked per the redaction note.

## The cert_54 red: the same class, re-proven

The compact-whitespace class, recorded at [the p0 guided-lane
bank](../2026-12-21-p0-guided-lane/VERDICT.md)
on the stock rc1 image and now re-proven on the candidate, is a
stock upstream gap, and every precondition of its recorded
mechanism is present in this bank's own bytes:

1. The serve line carried the compact switch — the boot census
   reads `backend=xgrammar disable_any_whitespace=True`, and the
   engine's own config line carries
   `StructuredOutputsConfig(backend='xgrammar', disable_any_whitespace=True, ...)`.
   The switch reached the engine.
2. A parser is configured — `reasoning_parser='qwen4'` (in the
   structured-outputs config at this tag; the prior era's record
   of the same target argv named the tool and reasoning qwen4
   parsers). The recorded mechanism fires exactly here: the stock
   frontend's Rust path composes every response schema into a
   structural tag whenever a parser is configured, and the
   structural-tag branch takes no whitespace option — the switch
   is lost on the way.
3. The frontend is `rust mode=forced` (the target argv's
   `VLLM_USE_RUST_FRONTEND=1`), the same frontend as the prior
   era's red postures.

The answer itself is byte-identical to the prior era's same-seat
red — `{"verdict": "yes", "tone": "casual"}`, 36 characters, 17
completion tokens, finish `stop` — where the prior era's
no-parser Qwen4 posture answered the same request compactly
(`{"verdict":"yes","tone":"formal"}`, 14 tokens). The schema
judgement passed on the same response (the grammar bound both
enum values and the key set), the regex and choice cells passed
on the same boot, and the compact judgement alone reded, exactly
the recorded scope of the gap. No fork byte sits on the path
(the prior bank's law-14 read: the gap is present on upstream
main), so the row's disposition is the named stock-gap class,
re-proven, not a candidate regression and not a fork defect.

## Standing

The Qwen4 seats of the enumeration are now all run: cert_36 green
(the boot), cert_29-38 red by classes 1-3 (the quantization and
KV-whitelist matrices), cert_39-48 red by class 4 (the LMC
pairing gap), and this bank's seven green plus the cert_54
re-proof red. The disposition set for the owner review at the cut
now carries three named causes — the class-4 LMC rows, the
classes-1-3 matrix rows, and cert_54's compact-whitespace stock
gap — alongside the eleven prior disposition rows. The qwen3.8
lanes (cert_01-28) and the gemma lanes (cert_57-83) remain
unseated; `CERT_CUT_ALLOWED` stays closed.
