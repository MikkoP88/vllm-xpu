# Trap laws

Classes of failure that were paid for with a validation leg, a boot cycle,
or a wrong banked claim. Each entry names the mechanism, so that the next
occurrence is recognized before it costs anything. New classes are added
when a root cause is proven ([rules.md](rules.md) L8), never from a
hypothesis.

## Gates and runners

- **Existence-only gates pass over dead engines.** A gate that passes when
  a file exists or a log line is present is green over a corpse. Every gate
  asserts a count of real successes (`n_ok > 0`) and is proven both ways.
- **Boot-snapshot markers are vacuous.** A line that a component emits at
  first use cannot be present in a snapshot taken at boot. Census after the
  event that produces the evidence, not before it.
- **A form carried across an image boundary reds a healthy engine.** A gate
  pattern is only valid for the bytes of the image that emitted the bank it
  was copied from. Derive the pattern from the bytes the image under test
  emits; match on the stable prefix, never on the closing punctuation.
- **A log tag is a prefix of a longer tag.** A selector for one tag also
  matches every longer tag that starts with it; name the full tag, closing
  bracket included, in every selector.
- **A phantom form.** A gate that demands a line no emitter produces reds
  every healthy run. A summary's "verified" is not evidence; grep the
  emitters.
- **Field order.** A pattern bridged with `.*` must follow the emitted
  line's byte order; a pattern authored from memory reds healthy boots.
- **A census thread must start where the roles are, not where a guess says.**
  A condition such as "module X is not yet imported" is false in every live
  process when the platform imports X early. Start the instrument in every
  armed process, and record the fact instead of gating on it.
- **Whole-runner twins before the hardware.** A runner defect is discovered
  one boot cycle too late. The twin drives the whole runner with stubs, with
  one negative arm per gate, proven both ways, green twice, byte-identical.
- **An instrument's budget is per process.** A fill ratio computed against
  a cross-process minimum hides a full pool behind a larger one. Key every
  budget by process, tier, and backend.
- **Retyped commands carry the seat's quoting.** A `python3 -c` or a
  shell-quoted pattern retyped from a summary changes meaning. Slice the
  command from the source bytes; pin the quoting form in a census.
- **A telemetry-only fix is a no-op.** A flag that is read under another
  name changes nothing; verify the argument list and the read site, not the
  log lines.
- **A logger prefix blinds a reader.** vLLM's logger prefixes lines with
  its own format; a reader that tests `startswith` on the bare message never
  matches. Prove through the live form.
- **A failed scanner is a clean pass.** A gate that pipes a scanner's output
  into a reader never sees the scanner's exit status. The leak sweep passed
  `git grep` an option it does not take; the command refused, the error went
  to stderr, and the tracked and staged passes reported clean over zero
  bytes, the moment the bytes were staged. A gate captures the scanner's
  status and exits "cannot run" on a failure, and it is proven with a probe
  in the exact state it gates (a staged probe for the staged pass).
- **A second configuration file replaces the first.** The `typos` crate
  reads one configuration; a root `_typos.toml` written for the fork's one
  excluded file silently dropped upstream's allowlists from `pyproject.toml`
  and would have failed upstream's own words. Extend upstream's own
  configuration, and prove a configuration fix against upstream's bytes,
  not only against the file it was written for.
- **A gate is never trusted before its passing arm has run.** The series
  gate's subject pattern held one bracket too many (`^\[[^]]+]\]`: a
  bracket expression, a literal bracket, and a quantifier, which matches
  only a one-character tag), so it failed every subject, and nothing had
  ever run it over a tagged product commit before the first one landed. The
  first cause written for it was also wrong: a summary's rendering of the
  line had dropped a bracket, and the backslash bash consumes from `\]` in
  an unquoted `[[ =~ ]]` pattern word was blamed, until a probe of the
  well-formed escaped pattern over the real subjects matched every one and
  `od -c` of the line showed the third bracket. Read a pattern's bytes,
  never a rendering of them; write a literal bracket as a bracket expression
  (`[[]`, `[]]`), which is processed the way it is written; and prove every
  gate with its twin, green over the fixed bytes and red over the broken
  ones, before it gates anything.

## Measurement

- **Instrumented baselines overstate gains.** Probes cost time, so the
  reference for a change is an uninstrumented run, and the change is proven
  by its own on and off pair on the same image.
- **The numerator is the actual tokens.** Speculative decoding prints a
  rate per step; the per-token rate divides by the tokens really produced,
  on both sides of the comparison.
- **"Average prompt throughput" is flat by formula.** The logger's figure
  is not cost evidence; measure prefill with real token counts.
- **A measurement never reuses an engine.** A warm engine hides a boot
  cost and carries a filled cache.
- **A same-context face needs per-prompt seeds.** Otherwise a different
  sampling seed is the only difference between two faces.
- **A classifier's baseline is the native path.** A loop or spam classifier
  scores the model's own output on the native KV path; its gates are
  comparative, never absolute.
- **An in-process sampler is starved by the boot.** A sampling thread in
  the driver rank reports a long first gap that is entirely the boot's work;
  it is an instrument fact, never a gate.

## Banking and evidence

- **The manifest hashes itself.** Redirecting `sha256sum` output into
  `SHA256SUMS` creates the empty file before the enumeration, and line one
  is the hash of an empty file. Generate the manifest last from an explicit
  list that excludes itself.
- **A bank is born complete.** Evidence counts are read from directories on
  disk; a bank committed incomplete never becomes complete.
- **The read-the-tail trap.** A manifest's keys are read by grep, never by
  taking the last line.
- **`uniq -c` prints no zero row.** A missing key means a count of zero,
  not "unreadable".
- **Set iteration is nondeterministic.** Sort every set before it enters a
  record line, and compare two runs before banking.
- **A frozen bank is never edited.** A correction is a new bank with the
  refuting bytes; the old one stays as written.
- **Counts come from two readers.** A number that lands in a claim is
  computed twice, by two independent methods, before it is written.
- **A twin value masks a drifted cell.** When two cells share a value, a
  carrier collision hides a drift; compare per cell, not by totals.
- **Display truncation hides the token.** A census prints the matched token
  and its context, never a truncated rendering.
- **Event counts need transcript or banked-log evidence.** A "first time"
  or "N times" claim cites the lines it was counted from.
- **A push claim is not a push.** A status line that said the commits were
  pushed had been written from the intended flow while the fork's remote
  held no commits: the branch tracked the upstream mirror, so `git status`
  measured against the wrong remote and no gate read the fork's own. Write
  the line after `git ls-remote origin` prints the commit that
  `git rev-parse main` prints.

## Shells, Windows hosts, and transport

- **MSYS `sed` injects CRLF.** Redaction on a Windows checkout uses `perl
  -pi`; the CR count is verified after the pass with `tr`, never with a
  grep for `\r` (which matches every line).
- **System `core.autocrlf` turns the whole tree CRLF.** A script shipped to
  a Linux host with CRLF bytes fails. The repository sets `core.autocrlf
  false` locally; a tracked file with CRLF in the working tree is a defect.
- **A stray quote swallows host lines.** A single unmatched quote in a
  shipped script consumes the lines after it; `bash -n` stays green. Prove
  the emitted bytes with a stubbed execution and hard stops, not only with a
  syntax check.
- **A dropped trailing newline fuses statements.** A spliced block without
  its final newline joins the next statement; `bash -n` is blind to it. Pin
  a boundary needle after every splice.
- **Editing a running script kills it.** The shell reads by offset; never
  edit a runner mid-flight.
- **Ship and launch in separate calls.** A launch in the same call as the
  copy can start on a partial file; verify the checksum between them.
- **Redirects apply left to right.** A `2>/dev/null` after a failing input
  redirect comes too late; suppress stderr before the fallible read.
- **`wget -P` saves the basename.** Use an explicit output path.
- **A case-insensitive filesystem collapses names.** Two files that differ
  only by case exist on the host and become one on the checkout; fetch them
  under distinct names and gate on case-unique write targets.
- **Windows temporary paths are invisible to the other shells.** Use the
  POSIX path of the Windows temp directory; `perl -e` cannot carry
  backslashes through the tool's quoting; derive backslashes with `chr(92)`
  or write the script with a file tool.
- **A background `&` ends an `&&` list.** Commands after it run at once.
- **A trailing `>` clobbers the log on the second launch.** Pre-create the
  directory and write per-launch files; kill by process id, never by name.
- **`ls | wc -l` and globbed temp patterns are vacuous or fragile.** Count
  with `find`; never glob a temp pattern on Windows.
- **A mutable module's cache is keyed by the second.** A test that rewrites
  a module and reimports it within the same second reads the stale bytecode;
  `compile()` and `exec()` the mutated text.
- **Upstream's hooks read the platform.** On a Windows checkout
  `check-agent-files` builds its directory set from `Path.parents`
  (backslashes, so every directory link is reported missing), `ty` reads the
  Windows stdlib stubs (POSIX-only attributes are reported), and
  `update-dockerfile-graph` needs `/bin/bash`. Each reports upstream's own
  bytes there; re-run the check with POSIX strings before reading a finding
  as a defect.

## GPU and XPU runtime

- **Pageable host-to-device copies under graph capture error.** Building a
  tensor from a Python list on the device inside a capture is a pageable
  copy; pin the source or build it before the capture.
- **`.item()` is a hidden device sync.** A per-call `.item()` in a hot path
  is a synchronization; hoist it or keep the value on the device.
- **A stride-zero `expand` view reads null rows and over-reads.** An
  expanded view with a zero stride is not a materialized tensor; use a
  stride-safe consumer.
- **An out-of-kernel in-place broadcast is rank-strict.** A `mul_` on a
  broadcast view after the kernel diverges between ranks.
- **K and V have independent layouts.** A KV-store check is per head and
  per tensor; one stride proves nothing about the other.
- **Renamed workers evade name searches.** Find the GPU holders by the
  render node descriptors they hold.
- **A young restore boot holds a stale lock.** Never stop a restore inside
  its first minutes; the next boot would wait on its lock until the
  watchdog ends it.
- **The oneCCL allreduce cliff.** Default-algorithm allreduce of 20 MiB or
  more hangs on multiple Battlemage cards; the TP2 ring posture is immune.
  Any posture change is probed for this before it is trusted.
- **A boot-time role guess is false everywhere.** See the census-thread law
  above; the same condition in a library's own base code is a banked finding,
  never an edit to frozen bytes.
- **The identity endpoint is `/v1/models`.** `/health` is answered by
  whatever holds the port.
- **A probe inside the serving container perturbs the engine.** Transient
  GPU probes run from a separate container.
- **The API length rule.** A request whose prompt plus `max_tokens` exceeds
  the model length is refused with a 400 before any generation; compute the
  token counts with the tokenizer, not from characters.

## LMCache and prefix caching

- **The configuration is a process-wide singleton.** A walk that forces a
  chunk size mutates it for the whole process; re-arm the configuration
  after the walk.
- **A meter line carries two rates.** Filtering on the native rate drops
  lines whose external rate is non-zero; read the external field and the
  external counters explicitly. The metrics window is a request count, not
  a time.
- **A mamba boundary state is captured once per prefill step.** A shared
  prefix shorter than the first captured boundary is a structural miss,
  never an eviction; measure the pool fill before blaming the policy.
- **An MX KV posture combined with LMCache is a confound.** Audit the boot
  warnings and the zero-LMCache lines before reading a result as a cache
  effect.

## Quantization and kernels

- **`torch.dtype` objects have `itemsize`; tensors have `element_size()`.**
- **Read the compiler's first error, not its tail.** The tail shows the
  cascade; the first error names the cause.
- **No native FP8 dot on Xe2.** The XMX dot datatypes are FP16, BF16, and
  INT8; an FP8 operand is converted on the way in. An FP8-activation W4A8
  linear measured slower than weight-only W4A16 everywhere (decode
  throughput down 34 to 44 percent, time to first token up 37 to 88
  percent) and is closed on this hardware. The lanes are W8A8 FP8, W8A16,
  MXFP8, MXFP4; upstream's `XPUW4A8IntLinearKernel` (INT8 activations) is
  a different scheme.

## Python and quoting

- **A chained comparison swallows a membership test.** `x in s == c` parses
  as a chain; parenthesize the membership test.
- **`grep` basic regex is not Python `re`.** A pattern lives in a file,
  never in an argument that the shell can reinterpret; count with two
  readers.

## Documentation and generated files

- **An escaped pipe still splits a table cell.** Write a slash, never a pipe
  inside a cell.
- **A blank line splits a table or glues a record.** Check the shape of a
  spliced block before freezing.
- **Claims derive from regenerated data.** A generated report's numbers and
  ranges come from the regeneration, never from a draft; a refactor of a
  generator is proven by an oracle diff of its outputs.
- **A currency check counts directories on disk.** A push is never chained
  after a gate on the strength of an earlier run.
- **A splice is derived, never retyped.** Pins come from the emitted bytes;
  equal prefixes hide a one-character hex difference.
