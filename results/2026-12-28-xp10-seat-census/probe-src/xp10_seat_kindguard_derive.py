# XP-10 seat face, part 2: the completion-kind skip guard. The posture
# census (posture_spec): the gemma postures are P_KIND=completion (no
# thinking face -- the repro ladder's own 16-vs-17 request counts prove
# it), while the seat arms ride the thinking face alone. A full-posture
# FACES=seat leg would redden the two gemma postures by construction:
# the face adds a graceful skip instead (a record, never a gate, the
# non-text repeat's own law), via a SEAT_SKIP sentinel the face's gate
# reads. Run from the repository root (idempotence guard: refuses a
# second pass):
#   python .scratch/xp10_seat_kindguard_derive.py
P = "tools/vllm-xpu/run_battery.sh"
s = open(P, encoding="utf-8", newline="").read()
assert "SEAT_SKIP" not in s, "the kind guard already present"
assert "\r" not in s


def rep(old, new, n=1):
    global s
    c = s.count(old)
    assert c == n, "anchor count %d != %d for %r" % (c, n, old[:70])
    s = s.replace(old, new)


# -- 1. the header env doc: the skip note ---------------------------------
A1 = (
    "#                        again (warm). A second boot selects a1 alone\n"
    "#                        for the cross-boot pair.\n"
)
R1 = (
    "#                        again (warm). A second boot selects a1 alone\n"
    "#                        for the cross-boot pair. A completion-kind\n"
    "#                        posture records the arms skipped -- the\n"
    "#                        thinking face is a chat-kind face alone; the\n"
    "#                        skip is a record, never a gate.\n"
)
rep(A1, R1)

# -- 2. the function comment: the sentinel joins the documented sets ------
A2 = (
    "# only when a request fails. Sets SEAT_N, SEAT_N_OK and SEAT_FIRST;\n"
    "# each arm writes its own SHA256RESPONSES and SHA256CONTENT.\n"
)
R2 = (
    "# only when a request fails. Sets SEAT_N, SEAT_N_OK, SEAT_FIRST and\n"
    "# SEAT_SKIP; each arm writes its own SHA256RESPONSES and\n"
    "# SHA256CONTENT.\n"
)
rep(A2, R2)

# -- 3. the guard at the function head -------------------------------------
A3 = (
    "  local arms_given\n"
    "  SEAT_N=0 SEAT_N_OK=0 SEAT_FIRST=-\n"
    "  IFS=, read -r -a arms_given <<<\"$SEAT_ARMS\"\n"
)
R3 = (
    "  local arms_given\n"
    "  if [ \"$kind\" != chat ]; then\n"
    "    # The arms ride the thinking face, a chat-kind face alone: a\n"
    "    # completion-kind posture records the skip, never a red (the\n"
    "    # non-text repeat's own law -- a record, never a gate).\n"
    "    SEAT_N=0 SEAT_N_OK=0 SEAT_FIRST=- SEAT_SKIP=1\n"
    "    return 0\n"
    "  fi\n"
    "  SEAT_N=0 SEAT_N_OK=0 SEAT_FIRST=- SEAT_SKIP=0\n"
    "  IFS=, read -r -a arms_given <<<\"$SEAT_ARMS\"\n"
)
rep(A3, R3)

# -- 4. the face gate reads the sentinel ------------------------------------
A4 = (
    "    run_seat_arms \"$adir\" \"$P_MODEL\" \"$P_KIND\" \"$P_SAMPLE\"\n"
    "    if [ \"$SEAT_N\" -gt 0 ] && [ \"$SEAT_N_OK\" -eq \"$SEAT_N\" ]; then\n"
    "      pass \"SEAT_ARMS_$a\" \"n_ok=$SEAT_N_OK\"\n"
    "    else\n"
    "      red \"SEAT_ARMS_$a\" \"n_ok=$SEAT_N_OK of $SEAT_N first=$SEAT_FIRST\"\n"
    "    fi\n"
)
R4 = (
    "    run_seat_arms \"$adir\" \"$P_MODEL\" \"$P_KIND\" \"$P_SAMPLE\"\n"
    "    if [ \"${SEAT_SKIP:-0}\" = 1 ]; then\n"
    "      echo \"SEAT_ARMS_$a skip kind=$P_KIND (no thinking face)\"\n"
    "    elif [ \"$SEAT_N\" -gt 0 ] && [ \"$SEAT_N_OK\" -eq \"$SEAT_N\" ]; then\n"
    "      pass \"SEAT_ARMS_$a\" \"n_ok=$SEAT_N_OK\"\n"
    "    else\n"
    "      red \"SEAT_ARMS_$a\" \"n_ok=$SEAT_N_OK of $SEAT_N first=$SEAT_FIRST\"\n"
    "    fi\n"
)
rep(A4, R4)

# -- post-asserts ----------------------------------------------------------
assert s.count("SEAT_SKIP") == 4  # comment + skip=1 + reset=0 + the gate read
assert s.count('if [ "$kind" != chat ]; then') == 1
assert s.count("no thinking face") == 1
assert "\r" not in s
open(P, "w", encoding="utf-8", newline="").write(s)
print("SEAT_KINDGUARD_OK len %d SEAT_SKIP=%d" % (len(s), s.count("SEAT_SKIP")))
