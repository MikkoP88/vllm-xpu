# one-off: measure the smoke derive's assembled s2 counts (exec the
# assembly head only -- the write + asserts live after the marker)
src = open(".scratch/xp10_seat_smoke_derive.py", encoding="utf-8").read()
head = src[: src.index("# -- post-asserts")]
g = {}
exec(head, g)
s2 = g["s2"]
for pat in ("NO-DATA", "XP10_SEAT_LEG", "build_boot(", "probes(",
            "XP10_SEAT_VERDICT", "INSTRUMENT-FAIL"):
    print(pat, s2.count(pat))
print("---- NO-DATA lines:")
for l in s2.splitlines():
    if "NO-DATA" in l:
        print("LINE:", l)
