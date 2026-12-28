# One-off measurement: exec the smoke derive's assembly (everything
# before its post-assert block) and print the true counts, so a fired
# count-assert is corrected from measured bytes, never by hand.
body = open(".scratch/xp10_seat_smoke_derive.py", encoding="utf-8").read()
cut = body.index("# -- post-asserts")
ns = {}
exec(body[:cut], ns)
s2 = ns["s2"]
for pat in ("def build_boot", "build_boot(", "def probes", "probes(",
            "XP10_SEAT_VERDICT", "XP10_SEAT_PAIR", "XP10_SEAT_WARM",
            "XP10_SEAT_CHURN", "XP10_SEAT_LEG", "INSTRUMENT-FAIL", "NO-DATA"):
    print("%-22s %d" % (pat, s2.count(pat)))
for m in ("call=V1", "call=V2", "call=V3", "call=NO-TABLE-MATCH"):
    print("%-22s %d" % (m, s2.count(m)))
print("--- probes( call lines:")
for ln in s2.splitlines():
    if "probes(" in ln:
        print(ln.strip())
