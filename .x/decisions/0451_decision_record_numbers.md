# Keep shared record numbers and take the next free one after rebasing

On 2026-12-11, fourteen numbers each named two records on `main`, from 0035
to 0424. About thirteen lanes were adding records at once. Each chose a number
from its own checkout, so two lanes that branched from the same head picked
the same one. Lanes had resolved some collisions by renumbering. Two such
renumberings crossed and needed `b67ebc4` to settle 0105 to 0109.

Keep the fourteen pairs as they are. The full filename identifies a record,
and the existing references already use it. The three links to records with
a shared number, in `CONTRIBUTING.md` and two benchmark histories, name the
file. Commit messages on `main` cannot be rewritten, so renumbering a pushed
record leaves the references in them stale. Renumbering would also touch
records that other lanes may be editing.

For new records, rebase onto `origin/main` just before the push that adds
one and take the number after the highest there. If the push is rejected and
the rebase brings in the same number, renumber the unpushed record and its
references in one commit. Gaps stay unused, so a number never moves to an
unrelated record. The [decision README](README.md) states the rule and
lists the shared numbers. Cite a shared number by its filename.

This rule narrows the race to the time between the rebase and the push. It
does not remove it. An `./x check` audit that rejects a new duplicate number,
with the fourteen existing pairs listed as known, would catch a collision at
the next check of `main`. That audit is task code and is left open for the
owner to decide.
