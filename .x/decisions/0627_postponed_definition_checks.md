# Postpone a definition whose signature is still open

`Reflection.AST.Term` stopped at 252:15, and 27 standard library modules
with it:

```agda
lit-injective : ∀ {x y} → lit x ≡ lit y → x ≡ y
lit-injective refl = refl
```

`lit` is a constructor of `Term`, `Sort`, and `Pattern`, all opened in
scope. With the type of `x` unknown, the overloaded applications wait for
their type, so matching `refl` against `_19 ≡ _21` cannot decide its
indices. agx reported `cannot decide whether the constructor refl
applies`.

## What Agda does

Pinned Agda 2.8.0 also gets stuck: checking the file cut after line 252
reports `UnsolvedConstraints` with `Check definition of lit-injective ...
stuck because ... SplitError.UnificationStuck`, blocked on the
metavariables of the signature. Upstream does not report the stuck split.
It postpones the whole definition check as a constraint. In the full
module, `_≟_ : DecidableEquality Term` is declared at line 141 and defined
at line 284, so the mutual block reaches past `lit-injective`. Its clause
`lit l ≟ lit l′ = map′ (cong lit) lit-injective (l Literal.≟ l′)` solves
the signature's metavariables (`x : Literal`), and the postponed check then
succeeds. Without such a block, the metavariables are frozen when the
declaration ends, and the check stays stuck. The same use in a later,
separate declaration is rejected.

## Decision

- `Clauses.compile ~postpone:true` lets a split that no clause could
  decide escape as `Stuck_split`. Other callers report it as before.
- `Definitions.define_function` postpones a top-level definition whose
  signature still has open metavariables when its split is stuck, if
  another function of its block is declared without its clauses yet, as a
  forward declaration keeps upstream's mutual block open. Its
  assignments, metavariables, postponed equations, and obligations are
  undone (`Core.undo_on_error`), and the clauses are kept in
  `e.postponed_definitions`.
- After each declaration of the block, a postponed definition whose
  signature has fewer open metavariables is checked again. When no other
  function of the block waits for its clauses, as when upstream's mutual
  block ends, or when the declaration block ends, it is checked a final
  time. A split that is still stuck is reported then.
- A retried definition is checked in the scope where its clauses are
  written, as upstream's postponed check keeps the scope in its closure.
  `postponed_definition.written_in` keeps the names, fixities, and
  instances in scope at the first attempt, and `Definitions.in_scope`
  restores them while the clauses are compiled again. Modules defined
  by the clauses' where blocks are still added to the current scope.

  The first version checked a retry in the scope of the retry. agx then
  accepted a stuck definition whose body used a name declared, or
  opened by `open M`, later in the block; pinned Agda 2.8.0 rejects both
  with `NotInScope`. A first attempt that stops at a stuck split never
  reaches the body's names, so nothing reported them.

## Evidence

- A `metas` test accepts the reduced program with the forward-declared
  `_≟_`. It rejects it when `_≟_` is declared after `lit-injective`, and
  when a separate later function uses it. Pinned Agda 2.8.0 accepts the
  first and reports `UnsolvedConstraints` for the other two.
- `Reflection.AST.Term` checks (228 definitions).
- The same `metas` test rejects the forward-declared program when the
  body uses `later`, declared after `lit-injective` or opened from a
  module after it, with `not in scope: later`. Pinned Agda 2.8.0 reports
  `NotInScope` for both. Checked by hand, both agx and Agda accept the
  use in an explicit `mutual` block, which scopes its names together.

## Corpus

On the testbox, this change and 0626 take the standard library from 995
to 1021 accepted modules: `Reflection.AST.Term` and 22 modules that import
it, such as `Reflection`, `Reflection.TCM`, `Tactic.Cong`, and
`Data.Nat.Reflection`, and `Data.List.Fresh.Relation.Unary.Any` with the
two `Membership` modules (0626). agda-categories adds
`Categories.Tactic.Category`. No module was lost. The ring solvers now
stop at `Tactic.RingSolver.Core.Polynomial.Homomorphism.Addition` 37:3.
