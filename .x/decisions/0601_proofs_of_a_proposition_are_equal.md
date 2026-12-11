# Compare proofs of a proposition as equal

The instances lane found that agx rejected

```agda
record Box (A : Prop) (x : A) : Set where
postulate P : Prop; p1 : P
foo : {c : P} → Box P c → Set₁
bar : Box P p1 → Set₁
bar b = foo b
```

with `Box P p1 !=< Box P _`. Pinned Agda 2.8.0 accepts it, and also
accepts `Box P p1 ≡ Box P p2` by `refl`. Upstream compares an argument
whose type is in `Prop` with `compareIrrelevant`: any two proofs are equal,
and a metavariable among them is assigned when it can be.

## Decision

The typed argument comparison of
[0586](0586_compare_neutral_spines_at_their_types.md) checks whether the
argument's type is a proposition. That holds when the type is neutral and its
head's type, applied to the arguments, ends in `Prop ℓ` or `Propω`. If so,
`equate_argument` tries to unify the two proofs and keeps the result
when it fits, looking through the evidence wrapper `erased`. It does not
fail either way. Arguments in other types are compared as before.

## Evidence

- `expression_test` "should compare proofs of a proposition as equal"
  covers the solved implicit, an explicit different proof, and
  `Box P p1 ≡ Box P p2`, all of which Agda accepts. It also checks that
  `Box Bool true ≡ Box Bool false` is still rejected.
- `unify_test` "should take proofs of a proposition as equal" covers a
  definition head, a variable head, a non-proposition, an over-applied head,
  and a metavariable inside the evidence wrapper.

On the testbox, the standard library (972), agda-categories (426),
agda2hs, agda, and cubical accept the same modules before and after this
change.
