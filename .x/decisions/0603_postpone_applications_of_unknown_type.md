# Postpone an application until its function type is known

The proof lane found that agx accepted

```agda
data P : Set where a b : P
f : ∀ (n : Nat) p → p n ≡ a → Nat
f n p e = n
```

while pinned Agda 2.8.0 rejects it with UnsolvedConstraints and
UnsolvedMetaVariables. The type of `p` is a metavariable `_T n`. agx refined
it at the application `p n` to `(x : _A n) → _B n x` and solved `_T` with
that function type, so `p n ≡ a` then solved `_B`. Agda never invents a
function type for an application: it postpones the application until
something else determines the type of the head. Nothing does here.

The wrong acceptance predates fb7cf435. Before that commit the refinement
already solved `_T` over a pattern spine; fb7cf435 only added the
non-pattern case, where the equation waited.

## Decision

An application whose function type is a metavariable now continues at a
fresh function type, as before, but the equation between the metavariable
and that function type is postponed under a guard. `Unify.retry` and
`Unify.wake` skip a guarded equation while its left side is still a
metavariable, so the application itself never solves the type of its
head. Once another constraint solves the metavariable, the equation is
checked as any postponed one. If nothing does, the declaration ends with
the metavariable unsolved and is rejected.

A lambda checked against a metavariable type still refines it at once.
Agda accepts

```agda
h : ∀ p → p ≡ (λ n → n) → p 0 ≡ 0 → Nat
```

which needs that refinement.

## Pruning inside function types

Without the eager refinement, `Data.Nat.GeneralisedArithmetic.fold-k`
stopped checking:

```agda
fold-k : ∀ (z : A) (s : A → A) {k} m →
         fold k (s ∘′_) m z ≡ fold (k z) s m
```

The section `s ∘′_` gives the equation `_T z s = _a z s k m → A`, where
`_a` is the implicit argument of `_∘′_`, created where `k` and `m` are in
scope. Agda's occurs check prunes `k` and `m` from `_a` because the
occurrence is rigid. agx pruned only below rigid datatypes, sorts, level
maxima, and lambdas (`restrict_datatype_arguments`). Function types are now
followed as well: the domain at the current scope and the codomain under
its binder. With this, `Algebra.Properties.CommutativeMonoid.Sum` checks,
and its conformance expectation is now acceptance.

## Evidence

Pinned Agda 2.8.0 and agx agree on the four repros from the proof lane, on
the variants in `metas_test.ml`, and on the `fold-k` reductions.
The three new fixtures under `owned/rejected/metas` are rejected by both.
The `ch06` feature `ex20_untyped_binder_applied`, where a later record type
determines the type of `k`, still checks: the guard is released when `k`'s
type is solved.

Open question: Agda postpones the whole application, so it does not check
the arguments until the type is known. agx checks them against the fresh
domain, so an argument whose checking itself needs the domain, such as an
instance argument or a lambda without a type, can be refused where Agda
waits.
