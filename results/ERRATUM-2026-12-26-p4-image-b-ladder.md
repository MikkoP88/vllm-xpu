# Erratum: the image-B ladder bank's closing GA-tag paragraph (2026-12-26)

The bank
[results/2026-12-26-p4-image-b-ladder](2026-12-26-p4-image-b-ladder/VERDICT.md)
and its commit message (`22a8f01842`) close with a wrong claim: the
GA tag `v0.36.0` "appeared upstream during the ladder run (02:13Z)"
and "the fork's rebase onto it is the next rung, independent of
this bank."

The refuting bytes, measured from this repository:

- the tag is two days older than the ladder: `v0.36.0` is the
  commit `770a0d5eab`, dated 2026-12-24 22:26:14Z (lightweight; the
  ladder's 02:13Z `ls-remote` on 2026-12-26 re-observed a tag that
  had been published two nights earlier and consumed the same
  night);
- the rebase already landed: `git describe --tags main` prints
  `v0.36.0-77-g22a8f01842`, and the bank's own image-B build commit
  describes as `v0.36.0-72-g36b672023f` — consistent with the
  served image's own version line `v0.36.1.dev72+g36b672023`, which
  the bank's VERDICT itself quotes. The banked image IS the
  GA-rebased build, not a predecessor of one.

Root cause (law 13, the root-cause-before-fix law): the standing
watch's tag rule — check the GA tag every fire, and on its
appearance record that the rebase rung opens — was authored for the
era before the tag existed. P0.0 had already closed on it two
nights earlier (the rebase landed 2026-12-24 23:30Z: all 63 fork
commits replayed clean onto the tag, gates green, the whole-tree
diff exactly GA's own eight files), so the 02:13Z observation read
an existing, consumed tag as a new appearance, and the wrong
next-rung claim propagated from that ledger note into the bank's
VERDICT and its commit message. The class: a stale conditional rule
applied past its era, caught at the landing's document pass against
the ledger's own base-tag record.

The correction: no rebase rung is open. The continuous rebase rung
applies only at a NEW upstream release tag; none has appeared since
`v0.36.0`. The fork's next rung is the plan's P8 kernel series
(XK-01, the prerequisite XP-09 needs). No banked byte is edited
(frozen banks are never edited); this note stands beside the bank as
the correction of record.
