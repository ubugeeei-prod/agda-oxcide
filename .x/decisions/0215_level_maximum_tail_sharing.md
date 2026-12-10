# 0215 Share a universe maximum's independent tail

When the domain of a function contributes a single level atom, adding it
to the codomain's maximum used to insert every codomain atom into a
growing list and repeatedly quote atoms for equality. That dominates
checking large signatures with many independent levels.

Reuse an existing maximum when the other side has no atoms. When adding
one new atom at the front, scan the other side once and share its list
if the atom is absent. If it is present, the existing merge keeps the
first occurrence and the greatest offset. Skip the offset scan when
the constant is already zero. The two forced bare variable heads have
equal quotes exactly when their tags and identifiers agree. Applied
heads and other neutrals still compare their quotes.

The executable cases check physical sharing of the tail and the
result when a distinct value denotes a repeated atom. The colocated
Agda examples check conversion for independent and repeated levels.

[Scaling and corpus evidence](../bench/history/2026_12_11_level_maximum/README.md)
