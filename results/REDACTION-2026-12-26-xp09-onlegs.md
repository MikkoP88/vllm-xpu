# Redaction: XP-09 on-legs bank (2026-12-26)

- launch2-keyerror\mx4kv-fix\qwen3.8-27b-fp8_tp2_target_mxfp4kv\a\serve.log: 172\.17\.0\.\d+=1 cr=97 delta=+1
- launch2-keyerror\mx8kv-fix\qwen3.8-27b-fp8_tp2_target_mxfp8kv\a\serve.log: 172\.17\.0\.\d+=1 cr=97 delta=+1
- launch3-fix2\mx4kv-fix2\qwen3.8-27b-fp8_tp2_target_mxfp4kv\a\serve.log: 172\.17\.0\.1(?![0-9])=28 172\.17\.0\.\d+=1 cr=243 delta=+29
- launch3-fix2\mx4kv-fix2\qwen3.8-27b-fp8_tp2_target_mxfp4kv\b\serve.log: 172\.17\.0\.1(?![0-9])=71 172\.17\.0\.\d+=1 10\.100\.8\.\d+=6 10\.20\.3\.65=7 cr=245 delta=+114
- launch3-fix2\mx8kv-fix2\qwen3.8-27b-fp8_tp2_target_mxfp8kv\a\serve.log: 172\.17\.0\.1(?![0-9])=28 172\.17\.0\.\d+=1 cr=245 delta=+29
- launch3-fix2\mx8kv-fix2\qwen3.8-27b-fp8_tp2_target_mxfp8kv\b\serve.log: 172\.17\.0\.1(?![0-9])=71 172\.17\.0\.\d+=1 10\.20\.3\.65=7 cr=245 delta=+72

Total: 14 rig (length-neutral), 6 pool (+7 each), 198 gateway, 6 bridge-ip forms over 6 files, total byte delta +246. Line counts unchanged, native CR counts preserved per file (proof above). Loopback/bind-all forms censused and left as-is (not host addresses). The HF token never appears (mode-600, censused rig-side before transfer).
