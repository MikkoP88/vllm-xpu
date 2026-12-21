# Owner directives

The directives the owner has issued for this project, with the effect each
one has. The laws in [rules.md](rules.md) implement them; when a rule and a
directive seem to disagree, the directive wins and the rule is corrected.
Tracked files never carry host addresses or identities; the only
machine-local details on this page are the local paths inside the owner's
verbatim words.

The directives issued for this fork (D-01 to D-06, D-15 to D-23) are quoted
verbatim, in the owner's words. One marked *carried* was issued for the
predecessor project and applies to this fork unchanged; where its words are
quoted they are the words the owner wrote, and where the predecessor kept
only a law the directive is summarized and marked *summarized*.

## D-01: a new project on top of upstream (2026-12-19)

<!-- markdownlint-disable MD034 -->

> Stop current plan implementations. And start planning major
> upstream(https://github.com/vllm-project/vllm). Upsream upgrade is major
> change so need to comprehesive plan and new project vllm-xpu. and repo flow
> has to be like on current fork local upstream repository and vllm-xpu
> repository is connected in that. And only existing forks needed patches are
> implemented to new project and every patch has to be in line upstream with
> comprehensive documents. Patches has to be clean and complemented and if is
> needed compined. Import to all patches what improve performances and add
> missing features and supports to new project. All naming, ENV, parametter
> and etc.. has to be in line new upstream

<!-- markdownlint-enable MD034 -->

**Effect.** The predecessor project is halted and is a read-only donor. This
fork is a git fork of vllm-project/vllm whose `main` sits on an upstream
release tag. Only the predecessor's patches that close a gap upstream leaves
open are re-implemented here, each as a clean, documented, upstream-conformant
commit. Rules L1, L2, L3, L7 in [rules.md](rules.md); the plan in
[plan/](plan/README.md).

## D-02: governance files inside the new project (2026-12-19)

> Also plan, directives, quides, rules, policys, quidelines, Claude files and
> all needed files with comprehensive and superior content has to exist inside
> new project and has to be in line vllm upstream, and all files has to be
> cleaned from old project files. So any other AI Agent instance can easily
> continue, update, edit and etc.. when is asked from new project vllm-xpu.

**Effect.** The whole governance set is tracked in this directory, follows
upstream's agent-instruction architecture (`AGENTS.md` guides, docs pages,
`pre-commit`), and names no predecessor artifact. Any agent can clone the
fork, read [AGENTS.md](AGENTS.md) and [status.md](status.md), and continue.
Rule L10.

## D-03: revalidate the plan three times (2026-12-19)

> When master plan is ready, revalidate plan using comprhensive sweep and
> research at least three time, check every phases are correct and in line
> upstream vllm. DO REALLY DEEP RESEARCH AND ANALYZE! ALL PHASES of master
> plan has to be superior and comprhensive and contains needed testings and
> validations

**Effect.** The plan is not final when written. Three sweeps re-check every
phase against the upstream bytes: facts, completeness (inputs, outputs,
tests, gates), and an adversarial pass (ordering, gaps, contradictions,
portability). Findings and the fixes they caused are recorded in
[plan/revalidation.md](plan/revalidation.md). Rule L11.

## D-04: remove every legacy artifact (2026-12-19)

> clean old non needed quidelines and etc.. from new project files so all
> legacy artifacts are removed, no w14 images and etc... so if any one clone
> fork can start implementing, development and testing easily

**Effect.** No predecessor names, images, containers, host recipes, or leg
codes in any tracked file of this fork. Predecessor names appear only where
the fork records provenance: the `registry/` tables, the rename map in
[naming.md](naming.md), and the verbatim directives on this page (this one
included). The quick start in [README.md](README.md) works from a fresh
clone. Rule L12.

## D-05: revalidate every name three times (2026-12-19)

> revalidate new master plan every patch, knop, param, env, code and notes
> naming are inline upstream and new project, do this atleast three time also

**Effect.** Every patch name, knob, parameter, environment variable, code
identifier, and documentation name is checked against the upstream bytes at
the tag and on `main`, three passes, and the result is recorded. The rules
and the rename map are in [naming.md](naming.md); the pass records in
[plan/revalidation.md](plan/revalidation.md). Rule L13.

## D-06: the major directive (2026-12-19)

> MAJOR DIRECTIVE OF NEW vllm-xpu IS TO KEEP EVERY CODE, PATCH, NAMING,
> IMPLEMENTATION, FEATURES AND ETC... IN LINE vllm upstream

**Effect.** This is the first law of the fork and the one every other rule
serves: [rules.md](rules.md) L1. It widens D-01 from patches to everything
the fork contains: tools, tests, docs, commit conventions, and the way the
fork's own gates are built (they run upstream's hook set rather than a
private one).

## D-07: root cause before fix (carried, verbatim; first issued 2026-12-18)

> If a bug or issue occurs, conduct a thorough root-cause analysis before
> attempting a fix. Ensure full accuracy to resolve the issue on the first
> attempt and prevent repeating past errors.

**Effect.** No fix ships before its cause is proven from the failing bytes:
the image's own source, the banked logs, or a reproduction. A fix without a
proven cause is a launch-burning guess. Applies to product defects, test
runners, gates, and corrections of banked claims alike. Rule L8.

## D-08: upstream is the first lookup (carried, verbatim; 2026-12-19)

<!-- markdownlint-disable MD034 -->

> All other vLLM upstreams use and follow global vLLM
> upstream(https://github.com/vllm-project/vllm) so keep all code, patches
> and etc.. in line global vLLM upstream, and keep global vLLM
> upstream(https://github.com/vllm-project/vllm) first look up source when
> implementing new, fixing, analyzing or creating patch

<!-- markdownlint-enable MD034 -->

**Effect.** Every change records an "upstream read": what the tag and `main`
do about the problem, by file and line, before the fork does anything.
D-06 restates this as the project's major directive; this one fixes the
method. Rule L2.

## D-09: quantization parity (carried, summarized; first issued 2026-12-06)

The fork's models support the same quantization menu on both online
quantization and the KV cache: FP8, MXFP8, MXFP4, and the mixed K8/V4 MX
scheme. NVFP4 is closed, and the FP8 KV cache is the permanent fallback.
Rule L14; the phases in [plan/phases.md](plan/phases.md).

**Effect.** The closure stands until the owner revises it. Its reason is
the upstream read at the base tag (2026-12-19, rules L2 and L14; D-19 asked
for the research, recorded in
[plan/revalidation.md](plan/revalidation.md#the-nvfp4-verdict)): the fork's
hardware (the Arc Pro B70, Xe2) has no native FP4 matrix instruction, native
NVFP4 compute is NVIDIA Blackwell only, upstream's NVFP4 paths on XPU are
software format conversions (the Qwen4 attention's NVFP4 KV cache and the
n-gram tables), and no NVFP4 linear kernel is registered for the XPU
platform. The fork opens no NVFP4 lane and re-cuts none of those paths.

## D-10: LMCache support for every model (carried, summarized; first issued 2026-12-18)

Every model the fork certifies must support and be validated with LMCache on,
in the FP8 online-quantization and FP8-KV-cache posture; LMCache stays
default off. The MX postures combined with LMCache are validated in the same
phase as the MX work. Rule L15.

## D-11: non-text serving for every model (carried, summarized; first issued 2026-12-16)

Every certified model that ships a vision tower (all three targets do) must
also serve images and video, and that lane is part of every certification.
Rule L16.

## D-12: certification needs every model green (carried, summarized; first issued 2026-11-27, widened 2026-12-06)

A certificate is cut only when every certified model's lanes are all green on
the candidate image, each lane enumerated by name in the gate output: boot,
serve, the output battery, every quantization posture, MTP, the LMCache
seats, and the non-text lane. Never a subset. Rule L17.

## D-13: the hot chain on the hardware host (carried, summarized; first issued 2026-12-18)

Consecutive validation legs on the same image do not pay a round trip through
the reference engine: a battery-only leg reuses the live, verified engine; a
new image or posture chains through a quiesce wait; the reference engine is
restored only at a chain end, after a GPU fault, after a wedge, or when it is
needed. Overnight a fork image may stay up under a liveness proof.
[rules.md](rules.md) L18; [rig-manual.md](rig-manual.md).

## D-14: validate runners before the hardware (carried, summarized; issued three times)

Every new or changed validation runner passes its local whole-runner twin,
proven both ways and green twice, before any run on the hardware host.
Rule L19.

## D-15: the working loop (the owner's standing loop text)

<!-- markdownlint-disable MD034 -->

> check status and continue deployment against the master start-to-end plan,
> never ask confirmation, run all phases start-to-end. If a bug or issue is
> found or occurs, perform root-cause analysis before attempting a fix. If
> an AI agent process is currently active and running, do nothing and allow
> it to continue uninterrupted. However, if no process is active, inspect the
> latest logs to verify both the last completed phase and the current phase,
> then resume execution directly from where it left off. Before taking
> action, always perform deep research and root-cause analysis to gather the
> most up-to-date context—including a full review of what happened
> previously—to ensure accuracy and prevent repeating past errors.

<!-- markdownlint-enable MD034 -->

**Effect.** Rule L20.

## D-16: validate the plan with three deep sweeps (2026-12-19)

<!-- markdownlint-disable MD034 -->

> Run Conduct exhaustive deep research and analysis to validate a superior,
> comprehensive master plan for the new vllm-xpu project
> (C:\Projects\vllm-xpu). Strictly verify that every single requirement below
> is honored:
>
> 1. Repository Architecture & Patch Migration
> • Upstream Alignment: Establish the repository workflow to mirror our
> current fork setup, connecting the local upstream repository
> (C:\Projects\vllm, synced with https://github.com/vllm-project/vllm)
> directly to C:\Projects\vllm-xpu.
> • Selective & Clean Patching: Port only the necessary patches from the
> existing fork into vllm-xpu. Every patch must be clean, complete, combined
> where logical, and thoroughly documented.
> • Feature & Performance Imports: Import all relevant patches that improve
> performance, add missing features, or expand hardware/software support for
> vllm-xpu.
> • Strict Naming Convention: Ensure all code, naming conventions,
> environment variables (ENV), CLI parameters, knobs, and comments are 100%
> aligned with the latest vllm upstream standards and the new vllm-xpu
> project structure.
> 2. Documentation, AI Context & Legacy Cleanup
> • Self-Contained AI Context: Ensure the master plan, directives, guides,
> rules, policies, guidelines, CLAUDE.md / AGENTS.md files, and all
> supporting documentation exist inside C:\Projects\vllm-xpu with superior,
> comprehensive content aligned with vllm upstream. Any future AI agent
> instance must be able to immediately understand, continue, update, or edit
> the project without external context.
> • Complete Legacy Purge: Strip out all obsolete guidelines, dead code, and
> legacy artifacts from the old project (e.g., remove all w14 image
> references and other outdated files). The repository must be clean so any
> developer cloning the fork can immediately start implementing, developing,
> and testing without friction.
> 3. Three-Pass Deep Revalidation Protocol
> Once the master plan is drafted, execute a minimum of three (3)
> comprehensive verification sweeps against the local upstream repository
> (C:\Projects\vllm) and the new project (C:\Projects\vllm-xpu):
> • Sweep 1 – Upstream & Naming Audit: Cross-check every single patch, knob,
> parameter, ENV variable, code snippet, and note to confirm exact alignment
> with vllm upstream.
> • Sweep 2 – Cleanliness & Continuity Audit: Verify that all legacy
> artifacts are completely purged and that all AI agent directives
> (CLAUDE.md, plans, guides) are intact and actionable.
> • Sweep 3 – End-to-End Phase & Testing Audit: Confirm every phase of the
> master plan is accurate, logically sequenced, superior in quality, and
> includes complete testing and validation procedures.
> Do not cut corners—perform thorough, deep research and analysis before
> finalizing each phase.

<!-- markdownlint-enable MD034 -->

**Effect.** The three sweeps are run again over the whole repository and
the mirror's current head, under the names the owner gave them, and each
one's findings and the edits they caused are recorded in a dated section of
[plan/revalidation.md](plan/revalidation.md). The first revalidation (D-03,
D-05) and this one together are the record L11 points at; a phase is
finalized only after the research behind its sweep is done. Rule L11.

The directive was issued twice more on 2026-12-19 while the second pass was
running, the last time with the major directive restated as its preface
(D-17); its three requirements were the same words each time.

## D-17: the sweeps re-run under the major directive (2026-12-19)

<!-- markdownlint-disable MD034 -->

> run sweep at least three time, MAJOR DIRECTIVE IS "vllm-xpu project
> has to be always aligned from every angle in line upstream
> vllm(https://github.com/vllm-project/vllm)" ->
>
> Run deep research and analysis to validate vllm-xpu is in line upstream
> vllm(https://github.com/vllm-project/vllm) is aligned from every angle,
> comprehensive master plan for the new vllm-xpu project
> (C:\Projects\vllm-xpu). Strictly verify that every single requirement below
> is honored:
>
> 1. Repository Architecture & Patch Migration
> • Upstream Alignment: Establish the repository workflow to mirror our
> current fork setup, connecting the local upstream repository
> (C:\Projects\vllm, synced with https://github.com/vllm-project/vllm)
> directly to C:\Projects\vllm-xpu.
> • Selective & Clean Patching: Port only the necessary patches from the
> existing fork into vllm-xpu. Every patch must be clean, complete, combined
> where logical, and thoroughly documented.
> • Feature & Performance Imports: Import all relevant patches that improve
> performance, add missing features, or expand hardware/software support for
> vllm-xpu.
> • Strict Naming Convention: Ensure all code, naming conventions,
> environment variables (ENV), CLI parameters, knobs, and comments are 100%
> aligned with the latest vllm upstream standards and the new vllm-xpu
> project structure.
> 2. Documentation, AI Context & Legacy Cleanup
> • Self-Contained AI Context: Ensure the master plan, directives, guides,
> rules, policies, guidelines, CLAUDE.md / AGENTS.md files, and all
> supporting documentation exist inside C:\Projects\vllm-xpu with superior,
> comprehensive content aligned with vllm upstream. Any future AI agent
> instance must be able to immediately understand, continue, update, or edit
> the project without external context.
> • Complete Legacy Purge: Strip out all obsolete guidelines, dead code, and
> legacy artifacts from the old project (e.g., remove all w14 image
> references and other outdated files). The repository must be clean so any
> developer cloning the fork can immediately start implementing, developing,
> and testing without friction.
> 3. Three-Pass Deep Revalidation Protocol
>
> Once the master plan is drafted, execute a minimum of three (3)
> comprehensive verification sweeps against the local upstream repository
> (C:\Projects\vllm) and the new project (C:\Projects\vllm-xpu):
> • Sweep 1 – Upstream & Naming Audit: Cross-check every single patch,
> knob, parameter, ENV variable, code snippet, and note to confirm exact
> alignment with vllm upstream.
> • Sweep 2 – Cleanliness & Continuity Audit: Verify that all legacy
> artifacts are completely purged and that all AI agent directives
> (CLAUDE.md, plans, guides) are intact and actionable.
> • Sweep 3 – End-to-End Phase & Testing Audit: Confirm every phase of the
> master plan is accurate, logically sequenced, superior in quality, and
> includes complete testing and validation procedures.
> Do not cut corners—perform thorough, deep research and analysis before
> finalizing each phase.

<!-- markdownlint-enable MD034 -->

**Effect.** The major directive in its strongest form ("always aligned from
every angle") is the first law of the fork ([rules.md](rules.md) L1). The
three sweeps run a second and a third time over the final bytes and the
mirror's current head, and each run's findings and the edits they caused are
recorded in a dated section of [plan/revalidation.md](plan/revalidation.md).
The mechanical part of every sweep from here on is the citation gate
(`tools/vllm-xpu/check_citations.py` with its twin), which fails when a
document cites a path, a line, a name, or a flag that does not exist at the
base tag or in the fork. Rules L1, L11, L13, L23.

## D-18: every change validated comprehensively (2026-12-19)

<!-- markdownlint-disable MD034 -->

> Add MAJOR DIRECTIVE -> "Every change and patch has to be validated
> comprehensively so all changes are in line upstream
> vllm(https://github.com/vllm-project/vllm) and are technically supported
> and possible. Every off trail and bad patch are forbidden. Every Patch and
> changes has to be evaluate using upstream, valid external sources, valid
> technical publish, dependency materials and dependency upstreams"

<!-- markdownlint-enable MD034 -->

**Effect.** Rule L23. Every change's validation record names three source
classes: (1) the upstream bytes at the tag and on `main`, with the issues and
PRs that touch the problem; (2) the dependency upstreams and their materials
— the kernels package, LMCache, PyTorch XPU, Triton, the oneAPI toolchain;
(3) valid external sources and technical publications — the vendor
architecture documents and papers. A change must be technically supported
and possible on the hardware; off-trail changes and bad patches are
forbidden. The step sits in the patch protocol of [AGENTS.md](AGENTS.md) and
[workflow.md](workflow.md); the ledger row and the upstream read carry the
record.

## D-19: is NVFP4 possible on XPU? (2026-12-19)

> Also i think any XPU lane cannot support any implementations of NVFP4,
> because NVFP4 is only for Nvidia. Do deep research for validating this.

**Effect.** The research is recorded in
[plan/revalidation.md](plan/revalidation.md#the-nvfp4-verdict). Native NVFP4
compute is NVIDIA Blackwell only, which is the part of the premise that
holds; upstream's NVFP4 paths on XPU are software format conversions with no
NVFP4 linear kernel, and no XPU lane has native NVFP4 compute. D-09's reason
is corrected to these facts; the closure itself is the owner's to keep. Rule
L14.

## D-20: the gemma checkpoint is the base model (2026-12-19)

> also master plan has wrong mode "Google/gemma-4-31B-it" why ? why not
> "Google/gemma-4-31B"?

**Effect.** D10 in [plan/README.md](plan/README.md) is reversed: the gemma
target is `google/gemma-4-31B`, the base checkpoint the owner's directives
named and the predecessor certified. The instruction-tuned twin (`-it`) is
upstream's recipe, XPU-page and test model of the same architecture, and
the fork's reference for it. The research is recorded in
[plan/revalidation.md](plan/revalidation.md#the-gemma-checkpoint); the
spelling follows the canonical lowercase repository id.

## D-21: every lane inline with the model's card (2026-12-20)

<!-- markdownlint-disable MD034 -->

> run comprehensive research of all qwen and gemma models card using
> "https://huggingface.co/" so all validations and tests are inline model
> capabilitys, i think any of these models do not support video, only text
> and image inputs are supported -> "The status mismatch returned expect
> before its pinned lines were ever evaluated either, so the six
> video=http_400 pins and the two n_ok=0 of 2 pins are also unproven.
> Checking them against the runner's own emission form."

<!-- markdownlint-enable MD034 -->

**Effect.** The research is recorded in
[plan/revalidation.md](plan/revalidation.md#the-model-cards). All three
served checkpoints, `Qwen/Qwen3.8-27B-FP8`, `Qwen/Qwen4-35B-A3B-FP8` and
`google/gemma-4-31B`, take text, image and video input by their own cards
and by the stock tag's registrations, and none takes audio: the video part
of the premise does not hold, the non-text lane (one image, one video per
model) is what the cards support, and no audio lane exists. The six video
errors of the third host leg were the runner's own one-byte request, not
the models (the history in [status.md](status.md)). Every lane of every
battery is read against the card before it runs (rule L24): the
modalities, the context window, the thinking switch and the sampling
recipe. A lane asks for nothing the checkpoint does not support, and a
limit a serving posture carries is recorded as the posture's, with its
cause: the recipe's own `--max-model-len 5120` for gemma on XPU, against
the card's 256K.

## D-22: XGrammar proven on XPU (2026-12-20)

<!-- markdownlint-disable MD034 -->

> Add XGrammar test and validation so can be sure XGrammar is supported on
> XPU  -> "Guided/structured decoding is a real serving feature the stock
> image likely supports out of the box, but it is outside every lane the
> plan certifies. If you want it proven, the minimal step is one guided-JSON
> request (response_format with a JSON schema) per posture in the battery,
> with the serve line passing --structured-outputs-config
> {"backend":"xgrammar","disable_any_whitespace":true} — a runner change
> (twin-proven, gated), and a line in P10's enumeration. I have not added
> it; say the word and it slots in after the stock-baseline bank."

<!-- markdownlint-enable MD034 -->

**Effect.** The guided-output lane joins the battery after the
stock-baseline bank (P0.3) and every later enumeration: a third boot
per posture, on the posture's arguments and the serve line's
structured-outputs configuration, `--structured-outputs-config` with
backend `xgrammar` and `disable_any_whitespace` — the two fields of
`StructuredOutputsConfig` (`vllm/config/structured_outputs.py:17` and
`:22`), upstream's own surface at the tag, installed in the stock image
(`xgrammar == 0.2.9`, `requirements/common.txt:32`). Three requests
through the chat endpoint — a JSON schema, a regular expression and a
choice list, the request forms of upstream's own entrypoint tests
(`tests/entrypoints/e2e/openai/chat_completion/test_chat.py`) — and
each answer is judged from its bytes against its grammar
(`tools/vllm-xpu/run_battery.sh`). The lane measures stock, never a
fork patch: the guided path runs the worker's own kernel
(`vllm/v1/worker/gpu/structured_outputs.py`) on the XPU device, and
the bank records what the stock image did. Rules L19 and L23; the plan
in [plan/phases.md](plan/phases.md) (P0.3, P10).

## D-23: the base gemma checkpoint stays; the non-text lane is its path proof (2026-12-20)

<!-- markdownlint-disable MD034 -->

> Selection is A -> "4. The gemma finding — needs your decision: gemma's
> non-text 2/2 is a path proof, not a description. google/gemma-4-31B is a
> base checkpoint; under the recipe's -it template the base model answers
> both assets with the template's own tail (thought + U+12000) looped to the
> 128-token bound — byte-identical for the image and the video. A
> description needs the instruction-tuned checkpoint, which the host does
> not hold. Options: (a) pull the -it checkpoint for the gemma lane (the
> recipe's own model), or (b) keep the base checkpoint and record the lane
> as "accepted, embedded, generated"." Nut important note! i think this is
> already valitaded on upstream
>
> Or maybe keep "google/gemma-4-31B" so selection B is better, but still
> important note! i think this is already valitaded on upstream.
>
> i think this is to already solved on upstream so is there on reality any
> issues, run realy deep research and analyse

<!-- markdownlint-enable MD034 -->

**Effect.** The second message supersedes the first: D-20 stands, the
gemma target is `google/gemma-4-31B`, and the non-text lane on it is
recorded as the path proof — the image and the video are accepted,
embedded and generated; the base model's answer under the recipe's chat
template is a loop on the template's own tail, not a description (the
section on the answers in
[results/2026-12-20-p0-stock-baseline](../../results/2026-12-20-p0-stock-baseline/VERDICT.md)).
The owner's note holds: upstream's validation of the architecture's
non-text input is on the recipe's `-it` checkpoint, `google/gemma-4-31B-it`
(the XPU page's row, the recipe verified on `arc_pro_b70`, the test
suite's image lanes), and no serving-stack defect is evidenced — the
analysis is in [plan/revalidation.md](plan/revalidation.md#the-gemma-checkpoint).
The base repository id appears nowhere in the tree at the tag, so no
upstream posture, test or fix exists for it; what the hardware host has
not yet shown is the `-it` checkpoint answering the same request, which
the host holds as the fork's reference: that measurement is P0.4, the
next rung after the guided-output leg. No runner change follows from
this directive.
