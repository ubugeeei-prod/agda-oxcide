# Read size constraints in ℕ with ∞, where ∞ < ∞

The sized lane is implementing the size solver for `--sized-types`. This
record fixes the constraint language, states what the solver may accept,
and records where the semantics is known to break.

## Agda's sized types are not sound

Pinned Agda 2.8.0 rejects `{-# OPTIONS --safe --sized-types #-}` with
`SafeFlagPragma`. Sized types are not part of the safe fragment because
some combinations are known to be inconsistent. The model below shows
one root cause: Agda accepts `∞ : Size< ∞`, so `<` is not well-founded
at ∞, while termination by size decrease assumes it is. agx must not
present a sized-types check as a consistency guarantee.

## What is proved

Module `SizeConstraints` of
[`unify.agda`](../../agda-oxcide/semantics/core/unify.agda) reads sizes
as ℕ extended with ∞, with `↑ ∞ = ∞` (`ups`), and `a < b` as `↑ a ≤ b`.

- `∞<∞`: ∞ < ∞ holds, as Agda accepts.
- `∞-inaccessible`: ∞ is not accessible for `<`, so no well-founded
  induction over sizes can reach it.
- `finite-accessible`: every finite size is accessible.

A constraint `a ≼ b` relates two terms, each `↑ⁿ x` for a size variable
x or ∞. `Entails hyps c` holds when every assignment that satisfies the
hypotheses, such as the bound of `i : Size< j`, satisfies `c`. This is
the most the solver may accept.

- `i<j⇒i≤j`: from `i < j` it may accept `i ≤ j` (Size< j is a subtype
  of Size).
- `j≤i-rejected`: from `i < j` it must not accept `j ≤ i`. The
  assignment i = 0, j = 1 is a counterexample.
- `cycle-infinite`: `↑ x ≤ y` and `y ≤ x` force x = y = ∞. A cycle that
  adds a successor has no finite solution, so a solver that assigns ∞
  to the variables of such a cycle loses no solution. `cycle-solved`
  shows that ∞ does solve it.

## Evidence from pinned Agda

With `{-# OPTIONS --sized-types #-}` and `Agda.Builtin.Size`, pinned Agda
2.8.0:

- accepts `below : Size< ∞; below = ∞`;
- accepts `smaller i = i : Size< (↑ i)`;
- rejects `self i = i : Size< i` with `UnequalTerms`. A variable may be
  finite, so this is the `j≤i-rejected` case;
- solves the size in `two : Nat _; two = suc (suc zero)` for a sized
  `Nat`;
- rejects `loop x = suc (loop x) : Nat ∞` with a termination error;
- rejects `wf i = acc (λ j → wf j)` for a sized accessibility predicate
  with `EmptyTypeOfSizes`, a guard against using a possibly empty
  `Size< i`.

agx reports `module not found: Agda.Builtin.Size` for all of them at
this commit, so none is wrongly accepted.

## Conformance after sized types landed

After [`0535_sized_types`](0535_sized_types.md), agx agrees with pinned
Agda on the first five programs above. The case "should relate sizes as
the size constraint model does" in
[`sizes_test.ml`](../../agda-oxcide/semantics/elab/sizes_test.ml) checks
them.

agx wrongly accepts one program that Agda rejects:
`wf i j = acc (wf j)` at `∀ i → (j : Size< i) → Acc j`, for
`data Acc (i : Size) : Set where acc : ((j : Size< i) → Acc j) → Acc i`.
Agda reports a termination error at `wf j`. agx accepts it, and with
`stuck (acc f) = stuck (f ∞)` at `Acc ∞ → ⊥` it derives `⊥` from
`stuck (wf (↑ ∞) ∞)`. This is the `∞<∞` and `∞-inaccessible` situation
of the model. It was reported to the main lane for the sized lane.

## Scope

This is a specification proof about the model. It does not model size
metavariables and their solutions, the solver's choice among several
solutions, `Size<` as a type, the `EmptyTypeOfSizes` guard, or size
polarity and subtyping of sized datatypes. The entailment criterion is
semantic. Agda's solver decides a fragment of it, so it may reject
entailed constraints. It must not accept unentailed ones.
