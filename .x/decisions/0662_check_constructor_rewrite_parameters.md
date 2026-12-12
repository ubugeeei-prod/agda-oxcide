# Check parameters of constructor rewrite rules

Recover the constructor result type from the domain of the rewrite
relation’s first endpoint after instantiating the relation’s prefix.
Its datatype parameters must be distinct variables of the proof’s
telescope. Instantiate the constructor type with those parameters
before checking its field patterns. A parameter may account for a
variable used by the proof, but it may not be bound again in a field
or needed as an argument of the right side.

Agda 2.8.0 registers rules that meet these checks. Its matcher requires
a complete substitution and has no entries for the erased parameters
of these constructor values. For example a rule from `raw x` to
`cooked x` at type `Box A` is admitted, and `refl` still fails at that
equality. Keep that result and match Agda’s diagnostics for a
specialized parameter, a repeated parameter, and a missing binding
needed by the right side.

The safe model establishes that one absent binding prevents a
complete substitution. Dependent matching and implementation
refinement remain outside the model.

[Pinned Agda matcher](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Rewriting/NonLinMatch.hs#L401)

[Unchanged rewrite workload control](../bench/history/2026_12_12_rewrite_view_reuse/README.md)
