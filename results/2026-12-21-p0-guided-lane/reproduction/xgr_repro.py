"""Offline reproduction of the guided-lane red (leg 5, 2026-12-20 23:00Z):
xgrammar 0.2.9 (the stock image's pin, requirements/common.txt:32 at the tag)
compiles the SAME json schema three ways and the answer bytes are tested
against each compiled grammar with a crafted vocabulary:

  JSON_COMPACT  compile_json_schema(any_whitespace=False, separators=(",", ":"))
                -- the engine's JSON path with disable_any_whitespace=True
                (vllm/v1/structured_output/backend_xgrammar.py:136-140 at the tag)
  JSON_DEFAULT  compile_json_schema() with the library defaults
                -- the engine's JSON path with the flag False
  TAG / TAG_SEQ compile_structural_tag(...) of the schema wrapped in the
                structural-tag form the Rust frontend sends
                (rust/src/chat/src/output/structural_tag.rs apply_output_grammar:
                StructuralTag::new(format).to_json_string()), bare and behind
                the reasoning separator sequence[const "\\n\\n", schema]
                (rust/src/parser/src/reasoning/delimited.rs wrap_visible_format)
                -- the engine's STRUCTURAL_TAG path (backend_xgrammar.py:183-185),
                which passes no whitespace options

The answer bytes are the leg's own: {"verdict": "yes", "tone": "casual"}.
"""
import json
import sys

import xgrammar as xgr
from xgrammar.structural_tag import (
    ConstStringFormat,
    JSONSchemaFormat,
    SequenceFormat,
    StructuralTag,
)

SCHEMA = {
    "type": "object",
    "properties": {
        "verdict": {"type": "string", "enum": ["yes", "no"]},
        "tone": {"type": "string", "enum": ["formal", "casual"]},
    },
    "required": ["verdict", "tone"],
    "additionalProperties": False,
}
SPACED = '{"verdict": "yes", "tone": "casual"}'
COMPACT = '{"verdict":"yes","tone":"casual"}'
NL = chr(10)


def chars(*strings):
    out = []
    for s in strings:
        for ch in s:
            if ch not in out:
                out.append(ch)
    return out


vocab = chars(SPACED, COMPACT) + [
    NL,
    "verdict", "tone", "yes", "no", "formal", "casual",
    '":', '",', "yes\"", "casual\"", NL + NL, NL + NL + "{", '{"', '{"verdict',
    "<eos>",
]
# the stop token is dedicated: an id shared with "{" (the first form of this
# script) removes that token from every grammar and rejects the sequence form
info = xgr.TokenizerInfo(encoded_vocab=vocab, vocab_type=xgr.VocabType.RAW,
                         stop_token_ids=[vocab.index("<eos>")])
compiler = xgr.GrammarCompiler(info, max_threads=1)
schema_str = json.dumps(SCHEMA)


def tag_json(fmt):
    return json.dumps(StructuralTag(format=fmt).model_dump())


js_fmt = JSONSchemaFormat(json_schema=SCHEMA)
seq_fmt = SequenceFormat(elements=[ConstStringFormat(value=NL + NL), js_fmt])

CASES = [
    ("JSON_COMPACT", compiler.compile_json_schema(
        schema_str, any_whitespace=False, separators=(",", ":"))),
    ("JSON_DEFAULT", compiler.compile_json_schema(schema_str)),
    ("TAG", compiler.compile_structural_tag(tag_json(js_fmt))),
    ("TAG_SEQ", compiler.compile_structural_tag(tag_json(seq_fmt))),
]

print("xgrammar", xgr.__file__)
print("doc:", (xgr.GrammarCompiler.compile_structural_tag.__doc__ or "").strip()[:400])
fails = 0
for name, ctx in CASES:
    # the sequence form starts with its separator: the generated text the
    # model writes after a prompt that closed reasoning
    pre = NL + NL if name == "TAG_SEQ" else ""
    for label, s in (("SPACED", pre + SPACED), ("COMPACT", pre + COMPACT)):
        m = xgr.GrammarMatcher(ctx)
        accepted = m.accept_string(s)
        done = m.is_completed()
        expect = {
            "JSON_COMPACT": {"SPACED": (False, False), "COMPACT": (True, True)},
            "JSON_DEFAULT": {"SPACED": (True, True), "COMPACT": (True, True)},
            "TAG": {"SPACED": (True, True), "COMPACT": (True, True)},
            "TAG_SEQ": {"SPACED": (True, True), "COMPACT": (True, True)},
        }[name][label]
        ok = (accepted, done) == expect
        fails += not ok
        print(f"{name:13s} {label:8s} accepted={accepted} completed={done} "
              f"expect={expect} {'ok' if ok else 'FAIL'}")
print(f"XGR_REPRO: {fails} failed")
sys.exit(fails > 0)
