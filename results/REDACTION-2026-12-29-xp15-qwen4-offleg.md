# Redaction note — results/2026-12-29-xp15-qwen4-offleg (born-redacted, law 8)

The bank was redacted BEFORE its first commit. The wholesale census
(the sweep's class list is the authority; the hand-rolled census is the
probe) enumerated the three RFC1918 classes (10/8, 172.16/12,
192.168/16) plus the sweep's remaining classes (root-at-host,
private keys, passwords, tokens, the local subnet
and identity patterns) over ALL 70 fetched files.

- **One file carried address forms**: the leg's serve log
  (`results/2026-12-29-xp15-qwen4-offleg/offleg/qwen4-35b-a3b-fp8_tp2_target/b/serve.log`)
  — 6 lines of the pool form (one client seat) and 71 lines of the
  docker bridge forms. Zero rig-form lines anywhere in the bank; every
  other sweep class: zero hits across all 70 files.
- **The pass**: byte-exact perl (never sed — MSYS sed injects CRLF),
  `results/2026-12-29-xp15-qwen4-offleg/probe-src/xp15_redact.pl`.
  Pool form → `10.100.8.<client>` (+7 per occurrence), bridge forms →
  `<bridge-addr>` (+3 per occurrence). Measured counts: pool=6,
  bridge=70+1. The byte delta derived from the measured counts:
  7×6 + 3×71 = +255 bytes (86098 → 86353), asserted in the perl itself.
- **The CR census preserved**: the serve log's native 201 CR bytes
  unchanged before and after (the binary preflight assets' CR bytes
  are content, untouched).
- **The re-census**: zero RFC1918 hits across the whole bank after
  the pass; the mask forms do not self-trigger (the sweep matches
  numeric octets only).
- The fetch integrity is banked separately
  (`probe-src/rigfetch_md5.list`, the pre-redaction rig-side md5s);
  the serve log's banked bytes differ from that list by exactly this
  note's +255-byte pass.
