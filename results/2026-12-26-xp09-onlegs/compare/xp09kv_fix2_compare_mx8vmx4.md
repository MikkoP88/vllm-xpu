# The XP-09 on-leg greedy compare: the given batteries'
# answers vs the reference battery results/2026-12-26-xp09-onlegs/launch3-fix2/mx4kv-fix2/qwen3.8-27b-fp8_tp2_target_mxfp4kv/a/battery
# (id, created, system_fingerprint normalized; the whole
# remaining response compared).
battery (qwen3.8-27b-fp8_tp2_target_mxfp8kv vs the reference):
  prompt00_greedy_response.json SAME
  prompt01_greedy_response.json SAME
  prompt02_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=The vast ocean stretches endlessly, its surface shimmerin... on=The vast ocean stretches endlessly, its deep blue waters ...
    usage.completion_tokens: stock=19 on=128
    usage.total_tokens: stock=38 on=147
  prompt03_greedy_response.json SAME
  prompt04_greedy_response.json SAME
  prompt05_greedy_response.json SAME
  prompt06_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=The sky appears blue because shorter wavelengths of light... on=The sky appears blue because shorter wavelengths of light...
    usage.completion_tokens: stock=28 on=128
    usage.total_tokens: stock=51 on=151
  prompt07_greedy_response.json SAME
  prompt03_thinking_response.json DIFF
    choices.[0].message.reasoning: stock=We need answer simple. User says: " " " " " " " " " " " "... on=We need answer simple. User says: "





"
"
"
"
"
"
"
"
...
greedy_family_same=6/9

battery (qwen3.8-27b-fp8_tp2_target_mxfp4kv vs the reference):
  prompt00_greedy_response.json SAME
  prompt01_greedy_response.json SAME
  prompt02_greedy_response.json SAME
  prompt03_greedy_response.json SAME
  prompt04_greedy_response.json SAME
  prompt05_greedy_response.json SAME
  prompt06_greedy_response.json SAME
  prompt07_greedy_response.json SAME
  prompt03_thinking_response.json SAME
greedy_family_same=9/9

XP09KV_GREEDY_TOTAL same=15/18
