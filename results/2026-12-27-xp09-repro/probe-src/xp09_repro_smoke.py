# The smoke for the XP-09 repro analyzer: a synthetic leg over the exact
# response shapes the runner writes (chat, the battery's text filter, the
# ladder's logprobs on the thinking face alone), every output class
# asserted: the matrix, the unique counts, the splits, a near-tie margin
# with a rank flip, the verdict call, and the NO-DATA refusal over an empty
# root. Run from the repository root: python .scratch/xp09_repro_smoke.py
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ANALYZER = os.path.join(HERE, "xp09_repro_analyze.py")
WORK = os.path.join(HERE, "xp09_repro_smoke_leg")
POSTURE = "qwen3.8-27b-fp8_tp2_target_mxfp8kv"
PASSES = ["battery", "battery_repeat", "repro_c", "repro_d", "repro_e", "repro_f"]
THINKING = "prompt03_thinking"

# The crafted texts: the greedy faces stable everywhere; the thinking face
# unique per cold pass with the warm passes matching their namespaces
# (e rides a, f rides b -- the (c) axis the matrix must name)
REASON = {
    "battery": "The sequence continues: two, four, eight.",
    "battery_repeat": "The sequence continues: two, four, and eight again.",
    "repro_c": "The sequence continues: two, then four.",
    "repro_d": "The sequence continues: two, later four.",
    "repro_e": "The sequence continues: two, four, eight.",
    "repro_f": "The sequence continues: two, four, and eight again.",
}

# The crafted margins: the c/d thinking pair splits at token 1 with a
# rank flip inside the 0.05 band -- the (a) class the verdict must call
def entry(tok, lp, tops):
    return {"token": tok, "logprob": lp, "top_logprobs": tops}


def thinking_logprobs(text):
    # c and d split at token 1 inside one near-tie pair (the (a) class); e
    # splits wide against them (the (b) class); f carries no logprobs at
    # all (the honest NO-LOGPROBS class) -- every output form asserted
    if text == REASON["repro_c"]:
        return [
            entry("The", -0.10, [{"token": "The", "logprob": -0.10},
                                  {"token": "This", "logprob": -0.11}]),
            entry("then", -0.20, [{"token": "then", "logprob": -0.20},
                                  {"token": "later", "logprob": -0.21}]),
        ]
    if text == REASON["repro_d"]:
        return [
            entry("The", -0.10, [{"token": "The", "logprob": -0.10},
                                  {"token": "This", "logprob": -0.11}]),
            entry("later", -0.21, [{"token": "then", "logprob": -0.20},
                                    {"token": "later", "logprob": -0.21}]),
        ]
    if text == REASON["repro_e"]:
        return [
            entry("The", -0.10, [{"token": "The", "logprob": -0.10},
                                  {"token": "This", "logprob": -0.11}]),
            entry("four", -0.15, [{"token": "four", "logprob": -0.15},
                                  {"token": "then", "logprob": -0.16}]),
        ]
    return None


def response(stem, reasoning):
    resp = {
        "choices": [{
            "message": {"content": " 2, 4, 8.", "reasoning": reasoning or ""},
            "finish_reason": "length",
        }],
        "usage": {"completion_tokens": 12},
    }
    if stem == THINKING and reasoning is not None and thinking_logprobs(reasoning):
        resp["choices"][0]["logprobs"] = {"content": thinking_logprobs(reasoning)}
    return resp


def build():
    shutil.rmtree(WORK, ignore_errors=True)
    stems = [f"prompt{i:02d}_{face}" for i in range(8) for face in ("greedy", "sampled")]
    stems.append(THINKING)
    stems.sort()
    for p in PASSES:
        d = os.path.join(WORK, POSTURE, "a", p)
        os.makedirs(d)
        for stem in stems:
            reasoning = REASON[p] if stem == THINKING else None
            with open(f"{d}/{stem}_response.json", "w", encoding="utf-8", newline="\n") as fh:
                json.dump(response(stem, reasoning), fh)


def run(root, lane):
    proc = subprocess.run([sys.executable, ANALYZER, root, lane],
                          capture_output=True, text=True)
    return proc.returncode, proc.stdout, proc.stderr


def main():
    build()
    rc, out, err = run(WORK, "m8repro")
    assert rc == 0, f"analyzer rc={rc} err={err}"
    lines = out.splitlines()
    # each want is a set of substrings that must all appear in ONE line
    # (the margin lines carry the chosen/top fields between the parts the
    # smoke pins)
    want = [
        ("XP09_REPRO_LEG m8repro posture=" + POSTURE + " stems=17",),
        ("XP09_REPRO_MATRIX m8repro pair=ab same=16/17 differs=" + THINKING,),
        ("XP09_REPRO_MATRIX m8repro pair=ac same=16/17 differs=" + THINKING,),
        ("XP09_REPRO_MATRIX m8repro pair=ef same=16/17 differs=" + THINKING,),
        ("XP09_REPRO_UNIQUE m8repro face=" + THINKING + " unique_texts=4 of 6",),
        ("XP09_REPRO_UNIQUE m8repro face=prompt00_greedy unique_texts=1 of 6",),
        ("XP09_REPRO_SPLIT m8repro pair=cd face=" + THINKING,),
        ("XP09_REPRO_MARGIN m8repro pair=cd face=" + THINKING + " split_tok=1",
         "rank_flip=1 top1_gap=0.0000 a_gap=0.0100 b_gap=0.0100 near_tie=1"),
        ("XP09_REPRO_MARGIN m8repro pair=ce face=" + THINKING + " split_tok=1",
         "rank_flip=0 top1_gap=0.0500 a_gap=0.0100 b_gap=0.0100 near_tie=0"),
        ("XP09_REPRO_MARGIN m8repro pair=cf face=" + THINKING + " NO-LOGPROBS side=b",),
        ("XP09_REPRO_VERDICT m8repro call=MIXED -- near_tie pairs=1 wide pairs=2"
         + ", both classes present, name each; logprobs absent on 3 pairs",),
        ("XP09_REPRO_CONTROL m8repro face_control_thinking_only_diverges=1 lane_label=m8repro",),
    ]
    miss = [" & ".join(w) for w in want if not any(all(p in l for p in w) for l in lines)]
    assert not miss, "missing lines:\n  " + "\n  ".join(miss) + "\noutput:\n" + out
    # the warm axis named: e matches a, f matches b, the matrix says so
    assert any(l.startswith("XP09_REPRO_MATRIX m8repro pair=ae same=17/17") for l in lines), out
    assert any(l.startswith("XP09_REPRO_MATRIX m8repro pair=bf same=17/17") for l in lines), out
    # the instrument-absent pairs are exactly the f-carrying three
    n_nolp = sum(1 for l in lines if l.startswith("XP09_REPRO_MARGIN") and "NO-LOGPROBS" in l)
    assert n_nolp == 3, f"NO-LOGPROBS pairs={n_nolp}\n" + out
    # the refusal class over an empty root
    empty = os.path.join(HERE, "xp09_repro_smoke_empty")
    shutil.rmtree(empty, ignore_errors=True)
    os.makedirs(empty)
    rc, out, _ = run(empty, "m4repro")
    assert rc == 2 and "NO-DATA" in out, f"empty root rc={rc} out={out}"
    shutil.rmtree(empty, ignore_errors=True)
    print("SMOKE_OK: matrix/unique/split/margin/verdict/control + NO-DATA all asserted")
    return 0


if __name__ == "__main__":
    sys.exit(main())
