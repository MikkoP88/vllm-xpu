# Redaction note — results/2026-12-26-xp09-probe

Born-redacted before the first commit (the bank-at-write law). The
pass ran over the staged tree (330 files) in binary mode — byte-exact
substitution, line endings untouched, the CR census preserved.

| File | rig-class | pool-class | other | byte delta |
| --- | --- | --- | --- | --- |
| m4probe/qwen3.8-27b-fp8_tp2_target_mxfp4kv/a/serve.log | 7 | 30 | 2 | +30 |
| m4probe/qwen3.8-27b-fp8_tp2_target_mxfp4kv/b/serve.log | 0 | 77 | 2 | +77 |
| m8probe/qwen3.8-27b-fp8_tp2_target_mxfp8kv/a/serve.log | 0 | 29 | 2 | +29 |
| m8probe/qwen3.8-27b-fp8_tp2_target_mxfp8kv/b/serve.log | 7 | 78 | 2 | +78 |

Substitution forms: the rig-class literal → `<rig-addr>`; every
private (RFC1918) dotted quad → `<pool-addr>`. The "other" entries
are the loopback (`127.0.0.1`) and bind (`0.0.0.0`) constants — not
host addresses, left as-is. Post-pass verification: zero remaining
private-class quads or token-shaped strings in the tree. No other
file in the bank carried host forms.
