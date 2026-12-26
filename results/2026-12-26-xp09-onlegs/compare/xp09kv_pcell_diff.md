# The XP-09 per-cell drift diff (battery vs battery_repeat).
## qwen3.8-27b-fp8_tp2_target_mxfp8kv
  a/prompt03_thinking_response.json DIFF
    reasoning lens 692 vs 872 first_diff_at=204
    battery  ...'\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"'
    repeat   ...'\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n"\n" " " " " " " " " " " " " " " " " " " " "'
a: repeat_diffs=1/9
b: no battery_repeat dir

## qwen3.8-27b-fp8_tp2_target_mxfp4kv
a: repeat_diffs=0/9
b: no battery_repeat dir

