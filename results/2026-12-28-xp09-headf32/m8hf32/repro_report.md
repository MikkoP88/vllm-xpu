XP09_HF32_LEG m8hf32 posture=qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32 stems=17 a=battery b=battery_repeat c=repro_c d=repro_d e=repro_e f=repro_f
XP09_HF32_MATRIX m8hf32 pair=ab same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_HF32_MATRIX m8hf32 pair=ac same=17/17
XP09_HF32_MATRIX m8hf32 pair=ad same=17/17
XP09_HF32_MATRIX m8hf32 pair=ae same=17/17
XP09_HF32_MATRIX m8hf32 pair=af same=17/17
XP09_HF32_MATRIX m8hf32 pair=bc same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_HF32_MATRIX m8hf32 pair=bd same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_HF32_MATRIX m8hf32 pair=be same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_HF32_MATRIX m8hf32 pair=bf same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_HF32_MATRIX m8hf32 pair=cd same=17/17
XP09_HF32_MATRIX m8hf32 pair=ce same=17/17
XP09_HF32_MATRIX m8hf32 pair=cf same=17/17
XP09_HF32_MATRIX m8hf32 pair=de same=17/17
XP09_HF32_MATRIX m8hf32 pair=df same=17/17
XP09_HF32_MATRIX m8hf32 pair=ef same=17/17
XP09_HF32_UNIQUE m8hf32 face=prompt00_greedy unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt00_sampled unique_texts=2 of 6 lens=128,missing,128,128,128,128
XP09_HF32_UNIQUE m8hf32 face=prompt01_greedy unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt01_sampled unique_texts=2 of 6 lens=153,missing,153,153,153,153
XP09_HF32_UNIQUE m8hf32 face=prompt02_greedy unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt02_sampled unique_texts=2 of 6 lens=82,missing,82,82,82,82
XP09_HF32_UNIQUE m8hf32 face=prompt03_greedy unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt03_sampled unique_texts=2 of 6 lens=3,missing,3,3,3,3
XP09_HF32_UNIQUE m8hf32 face=prompt03_thinking unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt04_greedy unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt04_sampled unique_texts=2 of 6 lens=920,missing,920,920,920,920
XP09_HF32_UNIQUE m8hf32 face=prompt05_greedy unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt05_sampled unique_texts=2 of 6 lens=8,missing,8,8,8,8
XP09_HF32_UNIQUE m8hf32 face=prompt06_greedy unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt06_sampled unique_texts=2 of 6 lens=370,missing,370,370,370,370
XP09_HF32_UNIQUE m8hf32 face=prompt07_greedy unique_texts=1 of 6
XP09_HF32_UNIQUE m8hf32 face=prompt07_sampled unique_texts=2 of 6 lens=130,missing,130,130,130,130
XP09_HF32_GRID m8hf32 pass=c entries=512 on_grid=0 exact_ties=0 frac=0.000
XP09_HF32_GRID m8hf32 pass=d entries=512 on_grid=0 exact_ties=0 frac=0.000
XP09_HF32_GRID m8hf32 pass=e entries=512 on_grid=0 exact_ties=0 frac=0.000
XP09_HF32_GRID m8hf32 pass=f entries=512 on_grid=0 exact_ties=0 frac=0.000
XP09_HF32_HEADGAP m8hf32 pass=c tok4_gap=0.12377166748046875 min_head_gap=0.12377166748046875
XP09_HF32_HEADGAP m8hf32 pass=d tok4_gap=0.06527328491210938 min_head_gap=0.06527328491210938
XP09_HF32_HEADGAP m8hf32 pass=e tok4_gap=0.10341453552246094 min_head_gap=0.10341453552246094
XP09_HF32_HEADGAP m8hf32 pass=f tok4_gap=0.23582643270492554 min_head_gap=0.23582643270492554
XP09_HF32_VERDICT m8hf32 call=(A-MID) GRID-AMPLIFIED, BETWEEN BANDS -- no divergence under f32, the tok4 continuous margin 0.0653 (0.06-0.25): the bank reads the exact head gaps beside this call
XP09_HF32_CONTROL m8hf32 face_control_thinking_only_diverges=0 lane_label=m8hf32
