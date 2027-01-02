# VERDICT — cert29-38 Qwen4 nine-posture matrix leg (2027-01-02)

RUNNER_SUMMARY ok=27 fail=7 — CHAIN_STOPPED_OK device=free —
KERNEL_EVENTS_OK window=0 before=32 after=32 reboot=0 (no GPU-fault
class; the kernel rings kept as fail evidence). The leg ran the nine
remaining Qwen4 posture rows of the 83-row enumeration (cert_29
through cert_38; cert_36 is already banked green) on the candidate
image vllm-xpu:v0.36.0-106a6bd8 at TP2, MTP k3 with
index_share_for_mtp_iteration, gmu 0.96, the rust frontend, LMCache
off, faces battery+census, host port 8001, launched through the
certificate interface (the generated posture spec; the committed
runner bytes sha256 bb5cecb6..., pinned by
results/2027-01-02-cert29-38-qwen4-matrix/p10leg3/runner_sha256.txt).
Two postures closed GREEN and seven closed RED across three
byte-proven root-cause classes — every class an upstream-own byte
or a hardware budget, never a fork regression, and never a wedge:
each red was a clean container exit that the runner counted and
moved past, per the leg plan's red criteria.

## The greens (the fp8 lanes)

cert_29 (fp8_checkpoint, `/models/qwen4-35b-a3b-fp8`, KV auto):
boot, identity, argv green; the fixed output battery 17/17 with the
in-boot repeat greedy_same=9/9; the post-request census
(config_census.txt) exactly the declared seat; STOP_OK.
cert_30 (fp8_online from `/models/qwen4-35b-a3b-bf16`): the FIRST
online-quantization boot closed green on the candidate image — the
same full marker set, battery 17/17, greedy_same=9/9, STOP_OK.
Both at kv_cache_dtype=auto + speculative=mtp:3, cudagraph
FULL_AND_PIECEWISE.

## The reds — three byte-proven classes

Class 1 — upstream's MX-online vision-divisibility rule (cert_31
mxfp8_online, cert_32 mxfp4_online, and cert_37/cert_38 whose
online half dies first): the vision tower's MLP construction raises
`ValueError: MXFP8 requires input_size_per_partition (2152) to be
divisible by 32` at
`vllm/model_executor/layers/quantization/online/mxfp8.py` line 70,
and the MXFP4 sibling (MXFP4_BLOCK_SIZE=32) at the same file
family's mxfp4.py lines 111-116 — the qwen4 vision dim (2152 per
partition at TP2; the full 4304 also indivisible) structurally
violates the rule, from BOTH workers in every affected log. The
fork's delta over both files is EMPTY (upstream's own bytes at
v0.36.0), and no vision-exclusion mechanism exists anywhere in the
online-quantization directory — the rows cannot be made green by
any spec-side exclusion.

Class 2 — upstream's Qwen4-XPU QSA KV support matrix (cert_34
mxfp8_kv, cert_35 mxfp4_kv): `NotImplementedError: XPU Qwen4 QSA
requires a BF16, FP8-e4m3 or NVFP4 KV cache` at
`vllm/models/qwen4_exp/xpu/qsa.py` line 433 in the image, from both
workers. The identical raise exists at BOTH upstream tags —
v0.36.0rc1 and v0.36.0, at line 434 — with the explicit whitelist
("auto", "bfloat16", "fp8", "fp8_e4m3", "nvfp4"); the nvidia
variant carries the same matrix. MX KV is refused BY UPSTREAM
DESIGN. The NVFP4 seat in the matrix stays closed on Intel GPUs
(the fork's standing nvfp4-xpu verdict), so the effective KV set
is BF16/FP8-e4m3 — exactly where the banked-green cert_36 fp8-KV
row sits. The nemo-test container and every pool asset stayed
untouched throughout.

Class 3 — the bf16-weights memory wall (cert_33 fp8_kv on the bf16
checkpoint): `Available KV cache memory: -1.54 GiB` then upstream's
own auto-fit raise `Cannot auto-fit max_model_len: not enough GPU
memory available to serve even a single token`
(`vllm/v1/core/kv_cache_planning.py` line 1198). The 105.84-GiB
bf16 checkpoint puts about 52.9 GiB of weights on each card at TP2,
which alone exceeds the 46.1-GiB gmu-0.96 budget on 2x B70 — the
single-token fit fails, so no maxlen or max_num_seqs lever can save
the posture; only quantized weights fit on this hardware.

## The disposition question (owner-reviewed at the cut)

The qwen4 quant-parity lane's feasible set on 2x B70 is the fp8
lanes: the fp8 checkpoint (cert_29/cert_36), fp8 online (cert_30),
fp8 KV (inside the QSA matrix), and their combinations. The seven
red rows (cert_31 through cert_35, cert_37, cert_38) are infeasible
by upstream's own bytes (classes 1 and 2) or by hardware budget
(class 3). They join the four gemma no-fp8-checkpoint rows in the
disposition set for the owner review at the certificate cut —
declared with their byte-proven reasons, never silently dropped,
and both certificate tools refuse records that name them without a
disposition. Base-lane heads-up: any qwen4 bf16-unquantized base
row hits class 3 — the spec seat gets verified when that leg's plan
is authored.

## Fetch, redaction, standing

245 files fetched and md5-verified both ends
(results/2027-01-02-cert29-38-qwen4-matrix/p10leg3-md5-manifest.txt,
md5sum -c 245/245 OK) plus the driver leg log
(results/2027-01-02-cert29-38-qwen4-matrix/p10leg3.log, md5 equal
both ends). Born-redacted before the first commit: nine serve logs
carried the two inherited Docker-bridge classes (56 gateway + 9
bridge-ip forms), masked byte-exactly with the inherited complete
mask set (+65 bytes, line counts and CR bytes preserved per file),
zero-hit wholesale re-census over every file; the raw pre-redaction
digests are retained in
results/2027-01-02-cert29-38-qwen4-matrix/raw-serve-log-md5.txt and
the note is
`results/REDACTION-2027-01-02-cert29-38-qwen4-matrix.md`. No HF
token form appears in any fetched byte (censused over the whole
tree and the driver log).

The nine rows go green in the 83-row enumeration only when the
certificate producer merges and validates this evidence against
the full matrix. CERT_CUT_ALLOWED still requires every required
lane's evidence plus the fresh census, and the disposition set —
now eleven rows — stays owner-reviewed at the cut.
