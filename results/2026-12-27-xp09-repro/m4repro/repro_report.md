XP09_REPRO_LEG m4repro posture=qwen3.8-27b-fp8_tp2_target_mxfp4kv stems=17 a=battery b=battery_repeat c=repro_c d=repro_d e=repro_e f=repro_f
XP09_REPRO_MATRIX m4repro pair=ab same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m4repro pair=ac same=17/17
XP09_REPRO_MATRIX m4repro pair=ad same=17/17
XP09_REPRO_MATRIX m4repro pair=ae same=17/17
XP09_REPRO_MATRIX m4repro pair=af same=17/17
XP09_REPRO_MATRIX m4repro pair=bc same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m4repro pair=bd same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m4repro pair=be same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m4repro pair=bf same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m4repro pair=cd same=17/17
XP09_REPRO_MATRIX m4repro pair=ce same=17/17
XP09_REPRO_MATRIX m4repro pair=cf same=17/17
XP09_REPRO_MATRIX m4repro pair=de same=17/17
XP09_REPRO_MATRIX m4repro pair=df same=17/17
XP09_REPRO_MATRIX m4repro pair=ef same=17/17
XP09_REPRO_UNIQUE m4repro face=prompt00_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt00_sampled unique_texts=2 of 6 lens=128,missing,128,128,128,128
XP09_REPRO_UNIQUE m4repro face=prompt01_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt01_sampled unique_texts=2 of 6 lens=132,missing,132,132,132,132
XP09_REPRO_UNIQUE m4repro face=prompt02_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt02_sampled unique_texts=2 of 6 lens=82,missing,82,82,82,82
XP09_REPRO_UNIQUE m4repro face=prompt03_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt03_sampled unique_texts=2 of 6 lens=3,missing,3,3,3,3
XP09_REPRO_UNIQUE m4repro face=prompt03_thinking unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt04_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt04_sampled unique_texts=2 of 6 lens=507,missing,507,507,507,507
XP09_REPRO_UNIQUE m4repro face=prompt05_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt05_sampled unique_texts=2 of 6 lens=8,missing,8,8,8,8
XP09_REPRO_UNIQUE m4repro face=prompt06_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt06_sampled unique_texts=2 of 6 lens=140,missing,140,140,140,140
XP09_REPRO_UNIQUE m4repro face=prompt07_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m4repro face=prompt07_sampled unique_texts=2 of 6 lens=113,missing,113,113,113,113
XP09_REPRO_VERDICT m4repro call=NO-SPLIT -- the ladder's passes matched on every face (the banked class did not fire)
XP09_REPRO_CONTROL m4repro face_control_thinking_only_diverges=0 lane_label=m4repro
