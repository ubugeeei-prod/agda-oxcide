# Resolve constructor overloads using rigid type heads

Use the expected result datatype first. When a function type supplies
the result, inspect beneath its binders using fresh rigid variables.
Only a datatype expected directly supplies actual parameter values.

For remaining overloads, compare the types of visible arguments with
candidate domains. A simple local, defined, or generalizable identifier
can supply a rigid datatype head without elaborating its term against a
candidate. A clash of known heads excludes a candidate. Unknown heads,
including literal and hole arguments, supply no such evidence. Keep arity
and head comparisons within the existing typing-step budget, and stop
once two candidates remain possible.

Check the unique winner through ordinary constructor elaboration.
That check still enforces indices, implicit arguments, relevance, and
the expected type. A remaining tie reports an ambiguity. Upstream Agda
can delay a tie while it waits for additional information.
[Agda constructor disambiguation](../fixtures/git/agda/src/full/Agda/TypeChecking/Rules/Application.hs)

The colocated safe proof exercises a generalized index and an overloaded
constructor used at a function type. Agda and agx check it. Upstream probes
also reject ambiguous, hole-only, literal-only, and wrong-domain examples.

The original pinned `Data.Fin.Base` advances past `suc m` in the
equality telescope at 59:18. It now reaches incomplete matching in
`inject!` at 119:1, with the uncovered arguments `(0) (i) (_)`.
The pinned `Data.List.Base` reaches the same dependency error.
