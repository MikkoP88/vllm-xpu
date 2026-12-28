XP10_SEAT_LEG boot1=seat5 boot2=seat1 posture=qwen3.8-27b-fp8_tp2_target_mxfp8kv_headf32 entries a1=512 a2=512 a3=512 w1=512 a1x=512 churn_text=missing
XP10_SEAT_PAIR pair=A1A2 axis=inboot-backtoback n=512 first_val_diff=0 val_neq=512 tok_neq=0 first_tok_diff=-1 nz_top1=512 dmin=4.76604e-07 dmax=0.183955
XP10_SEAT_PAIR pair=A1A3 axis=inboot-around-churn n=512 first_val_diff=0 val_neq=512 tok_neq=0 first_tok_diff=-1 nz_top1=512 dmin=3.57453e-07 dmax=0.14943
XP10_SEAT_PAIR pair=A2A3 axis=churn-interleaved n=512 first_val_diff=0 val_neq=512 tok_neq=0 first_tok_diff=-1 nz_top1=512 dmin=2.3772e-07 dmax=0.0841095
XP10_SEAT_PAIR pair=A1W1 axis=warm-on-a1-blocks n=512 first_val_diff=0 val_neq=512 tok_neq=0 first_tok_diff=-1 nz_top1=512 dmin=8.33999e-07 dmax=0.12557
XP10_SEAT_PAIR pair=XBOOT axis=cross-boot n=512 first_val_diff=0 val_neq=512 tok_neq=0 first_tok_diff=-1 nz_top1=512 dmin=2.38069e-07 dmax=0.112656
XP10_SEAT_WARM w1_vs_a1 val_neq=512 dmin=8.33999e-07 dmax=0.12557 (the warm-vs-cold roundtrip; the plan's own record class)
XP10_SEAT_CHURN churn_len=-1 interleaved_dmax=0.0841095 backtoback_dmax=0.183955 axis=equal-class (the stale-byte corroboration class, a record)
XP10_SEAT_VERDICT call=V2 RUN-TO-RUN -- the cross-boot pair differs (dmax 0.1127) at the in-boot colds' own class (in-boot dmax 0.1840): the GEMM stack is not bit-reproducible run-to-run, the perturbation an irreducible kernel-noise class the bf16 head cast amplifies at sub-margin seats; the census closes with the amplifier account complete, no engine change (law 13)
