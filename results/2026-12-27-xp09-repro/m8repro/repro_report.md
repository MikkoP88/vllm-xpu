XP09_REPRO_LEG m8repro posture=qwen3.8-27b-fp8_tp2_target_mxfp8kv stems=17 a=battery b=battery_repeat c=repro_c d=repro_d e=repro_e f=repro_f
XP09_REPRO_MATRIX m8repro pair=ab same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m8repro pair=ac same=16/17 differs=prompt03_thinking
XP09_REPRO_MATRIX m8repro pair=ad same=17/17
XP09_REPRO_MATRIX m8repro pair=ae same=17/17
XP09_REPRO_MATRIX m8repro pair=af same=17/17
XP09_REPRO_MATRIX m8repro pair=bc same=8/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt03_thinking,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m8repro pair=bd same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m8repro pair=be same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m8repro pair=bf same=9/17 differs=prompt00_sampled:missing,prompt01_sampled:missing,prompt02_sampled:missing,prompt03_sampled:missing,prompt04_sampled:missing,prompt05_sampled:missing,prompt06_sampled:missing,prompt07_sampled:missing
XP09_REPRO_MATRIX m8repro pair=cd same=16/17 differs=prompt03_thinking
XP09_REPRO_MATRIX m8repro pair=ce same=16/17 differs=prompt03_thinking
XP09_REPRO_MATRIX m8repro pair=cf same=16/17 differs=prompt03_thinking
XP09_REPRO_MATRIX m8repro pair=de same=17/17
XP09_REPRO_MATRIX m8repro pair=df same=17/17
XP09_REPRO_MATRIX m8repro pair=ef same=17/17
XP09_REPRO_UNIQUE m8repro face=prompt00_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m8repro face=prompt00_sampled unique_texts=2 of 6 lens=128,missing,128,128,128,128
XP09_REPRO_UNIQUE m8repro face=prompt01_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m8repro face=prompt01_sampled unique_texts=2 of 6 lens=153,missing,153,153,153,153
XP09_REPRO_UNIQUE m8repro face=prompt02_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m8repro face=prompt02_sampled unique_texts=2 of 6 lens=82,missing,82,82,82,82
XP09_REPRO_UNIQUE m8repro face=prompt03_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m8repro face=prompt03_sampled unique_texts=2 of 6 lens=3,missing,3,3,3,3
XP09_REPRO_UNIQUE m8repro face=prompt03_thinking unique_texts=2 of 6 lens=1041,1041,1050,1041,1041,1041
XP09_REPRO_SPLIT m8repro pair=ac face=prompt03_thinking lens=1041,1050 first_diff=21
XP09_REPRO_SPLIT m8repro pair=bc face=prompt03_thinking lens=1041,1050 first_diff=21
XP09_REPRO_SPLIT m8repro pair=cd face=prompt03_thinking lens=1050,1041 first_diff=21
XP09_REPRO_SPLIT m8repro pair=ce face=prompt03_thinking lens=1050,1041 first_diff=21
XP09_REPRO_SPLIT m8repro pair=cf face=prompt03_thinking lens=1050,1041 first_diff=21
XP09_REPRO_UNIQUE m8repro face=prompt04_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m8repro face=prompt04_sampled unique_texts=2 of 6 lens=289,missing,289,289,289,289
XP09_REPRO_UNIQUE m8repro face=prompt05_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m8repro face=prompt05_sampled unique_texts=2 of 6 lens=8,missing,8,8,8,8
XP09_REPRO_UNIQUE m8repro face=prompt06_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m8repro face=prompt06_sampled unique_texts=2 of 6 lens=370,missing,370,370,370,370
XP09_REPRO_UNIQUE m8repro face=prompt07_greedy unique_texts=1 of 6
XP09_REPRO_UNIQUE m8repro face=prompt07_sampled unique_texts=2 of 6 lens=113,missing,113,113,113,113
XP09_REPRO_MARGIN m8repro pair=cd face=prompt03_thinking split_tok=4 a_chosen=' arithmetic' a_top=[(' arithmetic', -0.9669522643089294), ('.', -1.0919523239135742)] b_chosen='.' b_top=[('.', -0.9035057425498962), (' arithmetic', -1.153505802154541)] rank_flip=1 top1_gap=0.0634 a_gap=0.1250 b_gap=0.2500 near_tie=0
XP09_REPRO_MARGIN m8repro pair=ce face=prompt03_thinking split_tok=4 a_chosen=' arithmetic' a_top=[(' arithmetic', -0.9669522643089294), ('.', -1.0919523239135742)] b_chosen='.' b_top=[('.', -0.8960798978805542), (' arithmetic', -1.0210798978805542)] rank_flip=1 top1_gap=0.0709 a_gap=0.1250 b_gap=0.1250 near_tie=0
XP09_REPRO_MARGIN m8repro pair=cf face=prompt03_thinking split_tok=4 a_chosen=' arithmetic' a_top=[(' arithmetic', -0.9669522643089294), ('.', -1.0919523239135742)] b_chosen='.' b_top=[('.', -0.9449255466461182), (' arithmetic', -1.0699255466461182)] rank_flip=1 top1_gap=0.0220 a_gap=0.1250 b_gap=0.1250 near_tie=0
XP09_REPRO_VERDICT m8repro call=(b) WIDE-MARGIN REFUTATION -- a perturbation beyond the class band at every split
XP09_REPRO_CONTROL m8repro face_control_thinking_only_diverges=0 lane_label=m8repro
