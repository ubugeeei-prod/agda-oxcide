# Level equality needs both inclusions, and generated levels agree

This record has two parts. A differential test of level constraints
against pinned Agda 2.8.0 found no wrong acceptance. A review of the level
code beside it found one that gives `Set : Set`, and a specification proof
states the cause and a sound replacement.

## The wrong acceptance

`Unify.level_equal` accepts two level views when the constants agree, the
atom counts agree, and every left atom is convertible (`same`) to some
right atom with the same offset. `Eval.level_maximum` merges atoms by
`same_atom`, which compares quoted terms syntactically. Conversion is
coarser than that comparison: `f x` and `f tt` with `x : ⊤` are equal by
record eta, `f (λ y → g y)` and `f g` by function eta, and `f 0` and `f 1`
for `f : .ℕ → Level` by irrelevance. These pairs stay two atoms in a
maximum, and `level_equal` maps both onto one atom of the other side.
agx therefore checks the following module, and pinned Agda 2.8.0 rejects it
with `UnequalSorts`:

```agda
module M (f : ⊤ → Level) (x : ⊤) (c : Level) where
  idA : Set (f x ⊔ f tt) → Set (f x ⊔ f tt)
  idA X = X
  down : Set (f tt ⊔ c) → Set (f x ⊔ f tt)
  down = idA

open M (λ _ → lzero) tt (lsuc lzero)

U : Set
U = down Set
```

This was reported to the main lane with the reproductions; the fix belongs
to the lane that owns `unify.ml`.

## What is proved

Module `LevelOrder` of
[`unify.agda`](../../agda-oxcide/semantics/core/unify.agda) gains:

- Evaluated examples: `equal` accepts `a ⊔ a` against `a ⊔ b`, where `a`
  appears twice as the eta-equal atoms do, and the two levels take the
  values 0 and 1 when `b` is 1.
- `one-sided-unsound`: no proof can show that `equal a b` implies
  `sem b ≤ sem a` for all lists. One-sided inclusion with equal counts is
  sound only on lists whose atoms are pairwise distinct under the
  comparison that `equal` uses. `LevelNormalCompleteness` states that
  invariant as `Distinct`.
- `mutual-equal-sound`: comparing constants and checking inclusion in both
  directions gives equal values under every environment, for any lists.
  `mutual-equal` refuses the pair above.

The model compares atoms as numbered variables. It does not model
conversion, `same_atom`, or metavariables. It is a specification proof
about the comparison, not a proof about `unify.ml`.

## What is tested

The "level differential" cases in
[`metas_test.ml`](../../agda-oxcide/semantics/elab/metas_test.ml)
generate 1,500 declarations from seed 1. Each sits under module parameters
`a b c : Level`, and its levels are built from `lzero`, `lsuc`, `⊔`, and
the parameters. Some pairs are made equal by commuting, reassociating,
distributing `lsuc`, and adding `lzero` or absorbed parts; others are then
perturbed. The declarations are:

- a conversion `Set e₁ → Set e₂`;
- a data type or record whose field `Set e₁` must fit its sort;
- a parameter `A : Set e₁` used in a data type of sort `Set e₂`;
- an application that solves one or two level metavariables from a pattern
  such as `lsuc m ⊔ a` against an instance of it.

The test pins Agda's verdicts, the digest of the sources, and the indices
where agx disagrees. 1,144 are accepted and 350 rejected by both. agx
rejects 6 that Agda accepts. In each of them Agda solves `?m + k ⊔ l = r`
with `l ≤ r` by `?m := r - k`, which is not the only solution. agx accepts
nothing that Agda rejects. An unpinned run of 4,000 cases from seed 2 also
found no wrong acceptance (11 wrong rejections of the same kind).

The generator has no atoms other than variables, so it cannot reach the
wrong acceptance above. A conformance case for it belongs with the fix.
