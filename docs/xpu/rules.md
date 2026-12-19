# Rules

The laws of the fork. Each one states the rule, why it exists, and the check
that proves it. Violations are review-blocking. The directives behind them
are in [directives.md](directives.md).

## L1: everything in line with upstream

Every code change, patch, name, implementation, feature, test, tool, and
document in this fork is in line with vLLM upstream.

**Why.** The fork is a thin series on top of upstream; anything that deviates
without a named reason is a rebase cost forever and a patch upstream will
never take.

**Check.** Each patch names the upstream gap it closes (file and line at the
base tag) in its commit message and in the
[alignment ledger](registry/alignment-ledger.md). `tools/vllm-xpu/patch_series.sh
verify` passes. `pre-commit run` passes with upstream's own hook set.

## L2: upstream is the first lookup

Before implementing, fixing, or analyzing anything, read the upstream bytes at
the base tag and on `main`, then upstream's open issues and recent PRs. Record
what was found as the "upstream read" of the change.

**Why.** Upstream regularly already has the mechanism, the name, or the fix;
adopting it verbatim beats inventing a parallel one, and a fix that upstream
already merged is a rebase conflict waiting to happen.

**Check.** Every patch entry in the [alignment ledger](registry/alignment-ledger.md)
carries an "upstream read" line with file references.

## L3: one git parent, components enter as patches

The only git parent is vllm-project/vllm, reached through the `upstream`
remote. Synchronize only from upstream release tags, never from `main`. Other
repositories, images, and the predecessor project are read-only donors: a
component from them enters as a patch with provenance, never as a merge,
cherry-pick, or remote. Never push to `upstream`.

**Why.** A single linear parent keeps rebases mechanical and the series
auditable.

**Check.** `git remote -v` lists `upstream`, `origin`, and the GitHub fork,
nothing else. `git log --merges <tag>..main` is empty.

## L4: git discipline

- Branch per patch item, `feat/xpu-<NN>-<slug>`. Release branches
  `rel/xpu-v<tag>-b70-cert<N>`. `main` carries the frozen tag plus the series
  plus fork commits.
- Two commit classes, never mixed: series commits touch only upstream paths
  and carry a bracket-tagged subject (`[Perf][XPU]`, `[Bugfix][XPU]`,
  `[Feature][XPU][Quantization]`, ...) and a `Signed-off-by`; fork commits
  touch only fork paths and carry `[<Type>][XPU-Fork]`.
- DCO sign-off on every commit (`git commit -s`; upstream's `signoff-commit`
  hook adds it). No attribution trailers of any other kind: the owner's
  ruling for this fork. Upstream's own policy asks submitters of AI-assisted
  work to disclose it and mark the commits; a patch that is ever submitted
  upstream is re-committed to that policy by its submitter.
- Never `git add -A`; add by path. Banked logs are force-added by path.
- Gates before every push: `pre-commit run`, `python tools/vllm-xpu/validate_docs.py`,
  `tools/vllm-xpu/leak_sweep.sh`, `tools/vllm-xpu/legacy_sweep.sh`,
  `tools/vllm-xpu/patch_series.sh verify <tag>`, and the currency check
  once it exists. Push to `origin` and the GitHub fork.
- Windows checkouts run with `core.autocrlf=false` (repo-local); a tracked
  file checked out with CRLF line endings is a defect and breaks every shell
  script shipped to a Linux host.

**Why.** The series is the product; its cleanliness is what makes each rebase
cheap.

**Check.** `tools/vllm-xpu/patch_series.sh verify` proves linearity, the
commit-class split, bracketed subjects, reproducibility, and applicability.

## L5: no internet publishing

Commits and pushes go to the fork's own remotes only. Nothing is published
anywhere else.

**Check.** `git remote -v`; the push targets in the release checklist.

## L6: no subagents

All work is done in the main session. Validation legs are long-running
scripts, not delegated agents.

## L7: no unevidenced customization

Every environment variable, flag, patch, or pin cites either the upstream
bytes that define it (file and line at the tag) or a validating leg under
`results/`.

**Why.** A knob without evidence is a guess that outlives its reason.

**Check.** The [environment registry](registry/env-registry.md) lists every
variable the fork adds or relies on with its evidence; an unlisted variable in
a launch script fails review.

## L8: root cause before fix

No fix ships before its cause is proven from the failing bytes: the image's
own source, the banked logs, or a reproduction. A hypothesis is not a cause.
Every fix names the class it closes and the earlier incidents of that class.
This applies to product defects, test runners, gates, and corrections of
banked claims alike; a correction goes into a new bank, never into a frozen
one.

**Why.** A fix without a proven cause costs a validation leg, and a leg costs
a boot cycle on the hardware.

**Check.** The commit or bank that carries a fix quotes the bytes that proved
the cause and names the class ([trap-laws.md](trap-laws.md)).

## L9: banking

A validation leg is banked at the moment it is validated: the patches, the
write-up, and the commit land together. A bank lives under
`results/YYYY-MM-DD-<phase>-<slug>/` and is born complete: a `VERDICT.md`
(verdict, posture, image tag, counts), the raw logs, and a `SHA256SUMS`
generated last, covering every file in the bank except itself.

**Check.** `sha256sum -c SHA256SUMS` passes in the bank; the manifest has no
line for itself (the hash of an empty file in line one is the tell).

## L10: publishing hygiene and documentation quality

- No secrets, private host addresses, credentials, or private identities in
  tracked files. Tracked equals pushable. `tools/vllm-xpu/leak_sweep.sh` must
  exit 0 before every push, run with the commit staged: the staged pass is
  the pushable truth, and an exit code of 2 means a pass did not run and is
  never a pass. Its site-specific patterns live in the untracked
  `tools/vllm-xpu/leak_sweep.local`.
- Addresses inside banked logs are masked byte-exactly before staging, and
  the bank carries a `results/REDACTION-<bank>.md` note with masked literals
  only (`<rig-addr>` forms, never the value). On Windows use `perl -pi`, not
  `sed -i`: MSYS `sed` injects CRLF.
- Documentation is professional and complete: `python tools/vllm-xpu/validate_docs.py`
  exits 0 at file-write time and before every push; `markdownlint` (through
  `pre-commit`) passes; documentation file names are kebab-case and Python
  file names snake_case, as in upstream; links are relative; table cells
  contain no pipe characters (write `/`); `AGENTS.md` files stay under 300
  lines and the root one under 200, each with its `CLAUDE.md` stub.

**Check.** The three gates above, run in that order, before every push.

## L11: the plan is revalidated three times

Before execution starts, and again whenever a phase is materially rewritten,
the plan passes three sweeps against the upstream bytes: a fact sweep (every
cited file, flag, class, and number exists at the tag), a completeness sweep
(every phase has inputs, outputs, tests, gates, and an owner directive it
serves), and an adversarial sweep (ordering, gaps, contradictions, leftover
legacy, portability for a fresh reader).

**Check.** [plan/revalidation.md](plan/revalidation.md) records each sweep's
findings and the edits they caused.

## L12: free of legacy artifacts

No predecessor name, image, container, host recipe, leg code, or private
abbreviation in any tracked file of this fork. A predecessor name appears in
exactly three places: the provenance columns of the `registry/` tables, the
rename map in [naming.md](naming.md), and the verbatim directives in
[directives.md](directives.md), one of which is the order to remove them.

**Why.** A fresh clone must be understandable without the predecessor's
history.

**Check.** `tools/vllm-xpu/legacy_sweep.sh` exits 0. It tests every line the
fork adds to an upstream file and every fork-owned file outside the three
places above, for the predecessor's names as whole names (the token list is
in the script's header) and for the predecessor's leg-code shapes, and fails
with the file and the line. A phrase that is allowed on a line, such as
"Intel Arc" in the hardware's name, is listed with its reason in
`tools/vllm-xpu/legacy_sweep.allow`.

## L13: names in line with upstream

Every patch name, knob, parameter, environment variable, code identifier,
test, and document is named the way upstream names things, verified against
the bytes at the tag and on `main`. Three verification passes are recorded.

**Check.** [naming.md](naming.md) holds the rules and the rename map;
[plan/revalidation.md](plan/revalidation.md) the three passes.

## L14: quantization parity

Each target model supports FP8, MXFP8, MXFP4, and the mixed K8/V4 MX scheme
for both online quantization and the KV cache. NVFP4 is closed: the hardware
cannot run it, and the FP8 KV cache is the permanent fallback. Do not reopen.

## L15: LMCache on every model

Every certified model supports and is validated with LMCache on, in the FP8
weights and FP8-KV-cache posture, and in the MX postures once the MX phase
runs. LMCache stays default off: a support and validation seat, never a
default posture.

## L16: non-text serving on every model

Every certified model that ships a vision tower serves images and video, and
that lane is validated for every certification.

## L17: certification needs every model green

A certificate (a release tag plus its docs currency) is cut only when every
certified model's lanes are all green on the candidate image, with each lane
enumerated by name in the gate output: boot, serve, the output battery, every
quantization posture on both axes, MTP, the LMCache seats, and the non-text
lane. Never a subset.

**Check.** The certification gate prints one line per lane and a final
`CERT_CUT_ALLOWED` only when all of them are green.

## L18: the hot chain on the hardware host

One serving engine at a time. Consecutive legs on the same image and posture
reuse the live engine when the leg is a battery (the identity, posture, and
GPU-health gates re-proven live); a measurement leg never reuses an engine,
because its baseline needs a fresh boot. A new image or posture ends the
engine, waits for GPU-free and the settle period, then boots the next. The
host's reference engine is restored only at a chain end with no successor,
after any GPU fault, after a wedge, or when it is needed, and a restore is
followed by a kernel-event check before anything else runs. Never stop a leg
mid-flight. Overnight, a fork image may stay up under a liveness proof
(health plus one real generation) and a GPU-health gate the next session.

**Why.** A boot cycle costs minutes; a GPU fault that goes unnoticed costs a
session.

**Check.** The leg's log carries its chain markers; the rig manual's
checklists ([rig-manual.md](rig-manual.md)) are followed literally.

## L19: runners are validated before they reach the hardware

Every new or changed validation runner passes a local whole-runner twin that
drives the runner end to end against stubbed tools, is proven both ways (it
must fail when the condition it checks is broken), and is green twice with
byte-identical output, before any run on the hardware host.

**Why.** A runner defect is discovered a boot cycle too late, and a gate that
cannot fail proves nothing.

**Check.** The twin's checks and its both-way proofs are banked with the leg.

## L20: the working loop

Run the plan start to end without asking for confirmation. On any failure,
stop and do the root-cause analysis first (L8). If another agent process is
active on the plan, do not interrupt it; otherwise establish the last
completed step from the latest logs and resume from there.

## L21: currency

The quick start and every guide point at the latest certified image. A
currency check runs before every push once the first certificate exists.

## L22: the landing law

No runtime change lands outside a gated validation leg. A patch is proven on
the hardware host in the posture it claims to improve before it reaches
`main`.
