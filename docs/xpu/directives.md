# Owner directives

The directives the owner has issued for this project, with the effect each
one has. The laws in [rules.md](rules.md) implement them; when a rule and a
directive seem to disagree, the directive wins and the rule is corrected.
Machine-local details are deliberately absent here: tracked files never
carry addresses or identities.

The directives issued for this fork (D-01 to D-06, D-15) are quoted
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
scheme. NVFP4 is closed: the hardware cannot run it, and the FP8 KV cache is
the permanent fallback. Rule L14; the phases in
[plan/phases.md](plan/phases.md).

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
