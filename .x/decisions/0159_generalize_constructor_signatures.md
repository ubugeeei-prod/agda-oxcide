# Generalize variables in constructor signatures

Elaborate constructor signatures through the same generalization path as
record fields. Variables declared in a `variable` block become ordinary hidden
constructor arguments when their occurrences remain unsolved. The datatype's
parameter telescope stays fixed. Peeling the constructor type therefore
counts each new hidden argument as a field and preserves the existing field
numbering rules for positivity, termination, and indexed pattern matching.

Recompute the sort of the generalized constructor telescope so that its
new domains count in the universe check. Keep the established target and
parameter checks. Both Agda and agx accept a recursive consumer of an
indexed family whose constructor fields use the generalized index.
Independent Agda cases reject changes to a declared parameter, a different
result family, and a generalized constructor whose sort exceeds the
datatype's universe.
[Agda variable generalization](../fixtures/git/agda/doc/user-manual/language/generalization-of-declared-variables.lagda.rst)

The pinned `Data.Fin.Base` and the target `Data.List.Base` now advance
past the generalized index of `zero` at `Data.Fin.Base:35:19`. Both reach
the overlapping constructor name in the anonymous module's equality
telescope at `Data.Fin.Base:59:18`, where its expected type is still unknown.
