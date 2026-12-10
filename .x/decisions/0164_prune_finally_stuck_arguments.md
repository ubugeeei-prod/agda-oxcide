# Prune unused arguments that are finally stuck

The pattern solver can leave an equation such as
`?f Γ (trans p q) = r`. Both `p` and `q` are rigid. The first argument
keeps `trans p q` stuck, so a solution cannot inspect that value by
pattern matching. When a direct rigid head in its application spine is
absent from the right-hand side, the stuck argument can be dropped.

Apply this rule only when every argument of the metavariable is
neutral. A constructor or an argument blocked on an unsolved
metavariable prevents pruning. A projected application supplies no
head evidence. The restricted metavariable still has to satisfy the
original equation through the ordinary constraint queue.

Reuse the existing restriction mechanism and trail. Keep the argument
plan in a local OxCaml list. Charge every spine visit and variable
membership probe to the typing budget.

Native and safe Agda regressions cover the constant function inferred
by `cong _`, speculative rollback, retained dependencies, matchable
neighbours and projections. The complete pinned
`Relation/Binary/PropositionalEquality.agda` checks all 15 definitions.
Agda Categories Core advances to operator parsing at line 27.

The focused corpus replay preserves all 308 previously accepted
modules. All 29 sampled dependents leave the old blocker, and
`Categories/Utils/Product.agda` now checks.

- [Pinned Agda occurs check and pruning](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/MetaVars/Occurs.hs#L677)
- [Paired native measurements](../bench/history/2026_12_10_stuck_argument/README.md)
