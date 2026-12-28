# XP-10 seat face: the count-asserted runner splice (the derivation
# source, never a retype). Adds the `seat` face to tools/vllm-xpu/
# run_battery.sh per the D-35 plan .scratch/xp09_seat_plan.md: the five
# arms (a1/a2/churn/a3/w1), the SEAT_ARMS env knob, the preflight arm
# validation, the boot-a gating, and the face gate. Run from the
# repository root (idempotence guard: refuses a second pass):
#   python .scratch/xp10_seat_runner_derive.py
P = "tools/vllm-xpu/run_battery.sh"
s = open(P, encoding="utf-8", newline="").read()
orig_len = len(s)
assert s.count("has_face seat") == 0, "the seat face already present"
assert "\r" not in s


def rep(old, new, n=1):
    global s
    c = s.count(old)
    assert c == n, "anchor count %d != %d for %r" % (c, n, old[:70])
    s = s.replace(old, new)


# -- 1. the header env doc: the SEAT_ARMS knob, after the FACES block ----
A1 = (
    "#                        leaves empty is not made, and a skipped model reds\n"
    "#                        the selected faces alone (D-35, D-36).\n"
)
R1 = (
    "#                        a skipped model reds\n"
    "#                        the selected faces alone (D-35, D-36).\n"
    "#   SEAT_ARMS           optional: a comma-separated subset of the seat\n"
    "#                        face's arms a1,a2,churn,a3,w1; default: all\n"
    "#                        five, in this order. The arms name the XP-10\n"
    "#                        seat census's probes (the D-35 plan\n"
    "#                        .scratch/xp09_seat_plan.md): a1/a2/a3 the\n"
    "#                        thinking probe under three fresh salts, churn\n"
    "#                        a different prompt's own 512-token thinking\n"
    "#                        generation between the colds, w1 the a1 salt\n"
    "#                        again (warm). A second boot selects a1 alone\n"
    "#                        for the cross-boot pair.\n"
)
rep(A1, R1)

# -- 2. the env read, after the FACES read ------------------------------
A2 = "FACES=${VLLM_TEST_XPU_FACES:-battery,nontext,census,guided,bench}\n"
R2 = (
    "FACES=${VLLM_TEST_XPU_FACES:-battery,nontext,census,guided,bench}\n"
    "SEAT_ARMS=${VLLM_TEST_XPU_SEAT_ARMS:-a1,a2,churn,a3,w1}\n"
)
rep(A2, R2)

# -- 3. the FACES_ALL comment + the table --------------------------------
A3 = (
    "# battery, its warm passes on the battery's own cached blocks. The in-boot\n"
    "# repeats ride their faces.\n"
    "FACES_ALL=(battery nontext census guided bench repro)\n"
)
R3 = (
    "# battery, its warm passes on the battery's own cached blocks; the XP-10\n"
    "# seat arms (the D-35 plan .scratch/xp09_seat_plan.md) ride boot a\n"
    "# alone, every arm under its own salt, no battery owed. The in-boot\n"
    "# repeats ride their faces.\n"
    "FACES_ALL=(battery nontext census guided bench repro seat)\n"
)
rep(A3, R3)

# -- 4. the preflight arm validation, after the repro refusal ------------
A4 = (
    "  if has_face repro && ! has_face battery; then refuse repro_needs_battery; fi\n"
)
R4 = (
    "  if has_face repro && ! has_face battery; then refuse repro_needs_battery; fi\n"
    "  # The seat arms' names validate with the faces: a typo'd arm refuses\n"
    "  # the leg before any boot is paid (the seat face owes no battery; its\n"
    "  # cold arms ride fresh salts and its warm arm its own a1 blocks).\n"
    "  local seat_arm seat_arms_given\n"
    "  IFS=, read -r -a seat_arms_given <<<\"$SEAT_ARMS\"\n"
    "  for seat_arm in \"${seat_arms_given[@]}\"; do\n"
    "    case \"$seat_arm\" in\n"
    "      a1|a2|churn|a3|w1) ;;\n"
    "      *) refuse \"unknown_seat_arm_${seat_arm:-empty}\" ;;\n"
    "    esac\n"
    "  done\n"
)
rep(A4, R4)

# -- 5. the run_seat_arms function, after run_repro_ladder ---------------
A5 = (
    "content_hashes \"$dir\" \"$kind\"\n"
    "    echo \"REPRO_PASS_$p n_ok=$pok of $ptotal\"\n"
    "  done\n"
    "}\n"
)
R5 = (
    "content_hashes \"$dir\" \"$kind\"\n"
    "    echo \"REPRO_PASS_$p n_ok=$pok of $ptotal\"\n"
    "  done\n"
    "}\n"
    "\n"
    "# The XP-10 seat arms (the D-35 plan .scratch/xp09_seat_plan.md): the\n"
    "# cross-pass logit perturbation's carrier census. A1/A2/A3 send the\n"
    "# battery's own thinking probe under three fresh salts (cold namespaces\n"
    "# no earlier request populated), the churn is a different prompt's own\n"
    "# 512-token thinking generation under its own fresh salt between the\n"
    "# colds (no logprobs: its bytes are engine state, never evidence), and\n"
    "# W1 sends the probe under the a1 salt again (warm, rides A1's blocks).\n"
    "# The probe arms carry the top-2 logprob margin instrument exactly as\n"
    "# the repro ladder's thinking requests do. The arms' logit deltas are\n"
    "# DATA for the leg's analyzer, never this face's gate: the face reddens\n"
    "# only when a request fails. Sets SEAT_N, SEAT_N_OK and SEAT_FIRST;\n"
    "# each arm writes its own SHA256RESPONSES and SHA256CONTENT.\n"
    "run_seat_arms() {  # run_seat_arms <adir> <model> <kind> <sample>\n"
    "  local adir=$1 model=$2 kind=$3 sample=$4 arm salt lp i prompt stem reason\n"
    "  local arms_given\n"
    "  SEAT_N=0 SEAT_N_OK=0 SEAT_FIRST=-\n"
    "  IFS=, read -r -a arms_given <<<\"$SEAT_ARMS\"\n"
    "  for arm in \"${arms_given[@]}\"; do\n"
    "    case $arm in\n"
    "      a1|w1) i=$BATTERY_THINKING_PROMPT; salt=vllm-xpu-seat-a1; lp=1 ;;\n"
    "      a2) i=$BATTERY_THINKING_PROMPT; salt=vllm-xpu-seat-a2; lp=1 ;;\n"
    "      a3) i=$BATTERY_THINKING_PROMPT; salt=vllm-xpu-seat-a3; lp=1 ;;\n"
    "      churn) i=$(( ${#BATTERY_PROMPTS[@]} - 1 )); salt=vllm-xpu-seat-churn; lp= ;;\n"
    "      *) echo \"seat_arm_$arm\"; return 1 ;;\n"
    "    esac\n"
    "    prompt=${BATTERY_PROMPTS[$i]}\n"
    "    stem=$(printf 'prompt%02d_thinking' \"$i\")\n"
    "    dir=$adir/seat_$arm\n"
    "    mkdir -p \"$dir\"\n"
    "    SEAT_N=$((SEAT_N + 1))\n"
    "    if reason=$(battery_request \"$dir\" \"$stem\" \"$model\" \"$kind\" thinking \"$prompt\" $((1000 + i)) \"$sample\" \"$salt\" \"$lp\"); then\n"
    "      SEAT_N_OK=$((SEAT_N_OK + 1))\n"
    "      echo \"SEAT_ARM_$arm n_ok=1 of 1\"\n"
    "    else\n"
    "      [ \"$SEAT_FIRST\" = \"-\" ] && SEAT_FIRST=\"$arm.$stem.$reason\"\n"
    "      echo \"SEAT_ARM_$arm n_ok=0 of 1 reason=$reason\"\n"
    "    fi\n"
    "    (cd \"$dir\" && sha256sum ./*_response.json) > \"$dir/SHA256RESPONSES\" 2>/dev/null\n"
    "    content_hashes \"$dir\" \"$kind\"\n"
    "  done\n"
    "}\n"
)
rep(A5, R5)

# -- 6. the invocation block, after the repro face block ------------------
A6 = (
    "    stamp \"$a repro done\"\n"
    "  fi\n"
)
R6 = (
    "    stamp \"$a repro done\"\n"
    "  fi\n"
    "  if has_face seat; then\n"
    "    stamp \"$a seat start\"\n"
    "    run_seat_arms \"$adir\" \"$P_MODEL\" \"$P_KIND\" \"$P_SAMPLE\"\n"
    "    if [ \"$SEAT_N\" -gt 0 ] && [ \"$SEAT_N_OK\" -eq \"$SEAT_N\" ]; then\n"
    "      pass \"SEAT_ARMS_$a\" \"n_ok=$SEAT_N_OK\"\n"
    "    else\n"
    "      red \"SEAT_ARMS_$a\" \"n_ok=$SEAT_N_OK of $SEAT_N first=$SEAT_FIRST\"\n"
    "    fi\n"
    "    stamp \"$a seat done\"\n"
    "  fi\n"
)
rep(A6, R6)

# -- 7. the three gating sites: boot make, boot stop, skipped-model red ---
A7 = 'if has_face battery || has_face nontext || has_face census || has_face repro; then\n    boot_engine "$a" "$adir" "vllm-xpu-$a" || return 1'
rep(A7, A7.replace("has_face repro;", "has_face repro || has_face seat;"))
A8 = 'if has_face battery || has_face nontext || has_face census || has_face repro; then\n    stop_engine "$a" "$CID" "$adir" 0'
rep(A8, A8.replace("has_face repro;", "has_face repro || has_face seat;"))
A9 = 'if has_face battery || has_face nontext || has_face census || has_face repro; then\n        red "OUTPUT_BATTERY_${name}-a" skipped_model_absent'
rep(A9, A9.replace("has_face repro;", "has_face repro || has_face seat;"))

# -- post-asserts ----------------------------------------------------------
assert s.count("has_face seat") == 4, s.count("has_face seat")  # 1 invocation + 3 gating sites
assert s.count("run_seat_arms") == 3  # def name + usage comment + the invocation
assert s.count("vllm-xpu-seat-") == 4  # a1 (a1|w1 share the arm) + a2 + churn + a3
assert s.count("SEAT_ARMS=${VLLM_TEST_XPU_SEAT_ARMS:-a1,a2,churn,a3,w1}") == 1
assert s.count("unknown_seat_arm_") == 1
assert s.count("FACES_ALL=(battery nontext census guided bench repro seat)") == 1
assert "\r" not in s
open(P, "w", encoding="utf-8", newline="").write(s)
print("SEAT_RUNNER_OK len %d -> %d has_seat=%d"
      % (orig_len, len(s), s.count("has_face seat")))
