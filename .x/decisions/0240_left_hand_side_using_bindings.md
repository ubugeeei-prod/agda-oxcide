# 0240 Elaborate left-hand side using bindings

The [Agda 2.8.0 language reference](https://agda.readthedocs.io/en/v2.8.0/language/with-abstraction.html#left-hand-side-let-bindings)
defines `using` as the left-hand side counterpart of a let. Each binding
is visible in the bindings to its right, the clause body, and subsequent
with-clauses. This increment handles a sequence of bindings before the next
with group or the right-hand side, including existing leading rewrites.

Infer the scrutinee once and keep it in an unnamed case-tree slot. Reuse
the record binder traversal to introduce typed aliases by projection.
The traversal borrows its callback and checks record parameters once.
Carry visible aliases into with-clauses as definitions so they need no
additional pattern arguments. A refutable pattern or repeated binding in
the same pattern is an error.

The parser tests inspect the retained bindings around a with-clause.
Executable tests check ordered bindings, projection reduction, capture in
with-clauses, and diagnostics. The colocated example checks against both
Agda 2.8.0 and agx.

[Corpus and timing results](../bench/history/2026_12_11_clause_using/README.md)
