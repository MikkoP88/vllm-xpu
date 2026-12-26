# The XP-09 on-leg greedy compare: the given batteries'
# answers vs the reference battery results/2026-12-26-p4-image-b-ladder/ib-xp20-on/qwen3.8-27b-fp8_tp2_target/a/battery
# (id, created, system_fingerprint normalized; the whole
# remaining response compared).
battery (qwen3.8-27b-fp8_tp2_target_mxfp8kv vs the reference):
  prompt00_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=2, 3, 5 done on=2, 3, 5
3333333333333333333333333333333333333333333333333...
    usage.completion_tokens: stock=9 on=128
    usage.total_tokens: stock=32 on=151
  prompt01_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=The capital of Finland is **Helsinki**. on=The capital of Finland is **Helsinki**.

It is the larges...
    usage.completion_tokens: stock=10 on=128
    usage.total_tokens: stock=27 on=145
  prompt02_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=The vast, undulating sea stretches endlessly to the horiz... on=The vast ocean stretches endlessly, its deep blue waters ...
    usage.completion_tokens: stock=25 on=128
    usage.total_tokens: stock=44 on=147
  prompt03_greedy_response.json SAME
  prompt04_greedy_response.json DIFF
    choices.[0].message.content: stock=The Fibonacci sequence is a series of numbers where each ... on=The first five numbers in the Fibonacci sequence are:

**...
  prompt05_greedy_response.json DIFF
    choices.[0].message.content: stock=Bonjour on=Bonjour.
    choices.[0].stop_reason: stock=None on=248044
    usage.completion_tokens: stock=2 on=3
    usage.total_tokens: stock=22 on=23
  prompt06_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=The sky appears blue because shorter wavelengths of sunli... on=The sky appears blue because shorter wavelengths of light...
    usage.completion_tokens: stock=40 on=128
    usage.total_tokens: stock=63 on=151
  prompt07_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=The sequence is a geometric progression where each term i... on=The sequence is a geometric progression where each term i...
    usage.completion_tokens: stock=91 on=128
    usage.total_tokens: stock=120 on=157
  prompt03_thinking_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=391 on=None
    choices.[0].message.reasoning: stock=We need answer user's request: "What is 17 multiplied by ... on=We need answer simple. User says: "





"
"
"
"
"
"
"
"
...
    usage.completion_tokens: stock=54 on=512
    usage.completion_tokens_details.reasoning_tokens: stock=47 on=512
    usage.total_tokens: stock=123 on=581
greedy_family_same=1/9

battery (qwen3.8-27b-fp8_tp2_target_mxfp4kv vs the reference):
  prompt00_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=2, 3, 5 done on=2, 3, 5
3333333333333333333333333333333333333333333333333...
    usage.completion_tokens: stock=9 on=128
    usage.total_tokens: stock=32 on=151
  prompt01_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=The capital of Finland is **Helsinki**. on=The capital of Finland is **Helsinki**.

It is the larges...
    usage.completion_tokens: stock=10 on=128
    usage.total_tokens: stock=27 on=145
  prompt02_greedy_response.json DIFF
    choices.[0].message.content: stock=The vast, undulating sea stretches endlessly to the horiz... on=The vast ocean stretches endlessly, its surface shimmerin...
    usage.completion_tokens: stock=25 on=19
    usage.total_tokens: stock=44 on=38
  prompt03_greedy_response.json SAME
  prompt04_greedy_response.json DIFF
    choices.[0].message.content: stock=The Fibonacci sequence is a series of numbers where each ... on=The first five numbers in the Fibonacci sequence are:

**...
  prompt05_greedy_response.json DIFF
    choices.[0].message.content: stock=Bonjour on=Bonjour.
    choices.[0].stop_reason: stock=None on=248044
    usage.completion_tokens: stock=2 on=3
    usage.total_tokens: stock=22 on=23
  prompt06_greedy_response.json DIFF
    choices.[0].message.content: stock=The sky appears blue because shorter wavelengths of sunli... on=The sky appears blue because shorter wavelengths of light...
    usage.completion_tokens: stock=40 on=28
    usage.total_tokens: stock=63 on=51
  prompt07_greedy_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=The sequence is a geometric progression where each term i... on=The sequence is a geometric progression where each term i...
    usage.completion_tokens: stock=91 on=128
    usage.total_tokens: stock=120 on=157
  prompt03_thinking_response.json DIFF
    choices.[0].finish_reason: stock=stop on=length
    choices.[0].message.content: stock=391 on=None
    choices.[0].message.reasoning: stock=We need answer user's request: "What is 17 multiplied by ... on=We need answer simple. User says: " " " " " " " " " " " "...
    usage.completion_tokens: stock=54 on=512
    usage.completion_tokens_details.reasoning_tokens: stock=47 on=512
    usage.total_tokens: stock=123 on=581
greedy_family_same=1/9

XP09KV_GREEDY_TOTAL same=2/18
