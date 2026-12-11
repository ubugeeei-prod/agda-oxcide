# Interval binders and partial unions

[Decision 0621](0621_heterogeneous_composition.md) reduces `primComp`. The
next step toward Glue types is to check the embedded
`Agda.Builtin.Cubical.HCompU`. Two gaps stopped it before its primitives:
its `hfill` and `fill` take `u : ∀ i → Partial φ A`, whose binder has no
type, and `transpProof`'s composition compares systems that differ only in
the proof of `IsOne` they are applied to.

## Rule

- **Unannotated binders.** Upstream gives the type of an unannotated
  binder a sort metavariable, so under Cubical Agda the type can be the
  interval `I : IUniv`. agx gives it `Set ℓ` for a fresh `ℓ`. When such a
  type is solved to `I` under `--cubical` or `--erased-cubical`, agx solves
  `ℓ` to `lzero` and drops the check that the type is in `Set ℓ`.
- **Partial unions.** A `primPOr` that stays stuck and is applied to a
  proof of `IsOne` keeps the canonical proof `1=1` in its place.

## Soundness

- Only the sort of the function type reads that `ℓ`. A function type out
  of `I` has the sort of its codomain, and so does one out of `Set lzero`
  for every codomain sort agx computes: `Set ℓ′`, `SSet ℓ′`, `Prop ℓ′` and
  the `ω` sorts. The binder's type itself is `I`, so the interval is never
  used as an element of `Set`. ch45 `ex44` keeps `∀ i → Partial i Nat` out
  of `Set`, as Agda does.
- Proofs of `IsOne φ` are definitionally irrelevant in upstream, which
  types partial elements as `.(IsOne φ) → A`. Replacing one proof by
  another changes no value. Only the proof is replaced: ch45 `ex46` still
  tells apart unions with different sides.

## Evidence

- Oracle-checked ch45 cases, all matching pinned Agda 2.8.0
  (`./x oracle --features ch45`: 46 cases, 23 accept and 23 reject):
  `ex43` (interval binders found from a clause and from the type), `ex44`
  (the sort), `ex45` (two proofs) and `ex46` (different sides).
- `elab_test` and `eval_test` cover both rules.
- With these rules and the primitives of the Glue lane's work in
  progress, agx checks `Agda.Builtin.Cubical.HCompU` and stops in
  `Agda.Builtin.Cubical.Equiv`, at `inS (contr' …) : fiber … [ ψ ↦ fb ]`.

## Next

1. Compare elements of `Partial φ A` and `Sub A φ u` only where `φ` holds,
   as upstream's type-directed conversion does. `Equiv` needs it for the
   type of `inS`.
2. Embed `Glue`, `Equiv` and `HCompU` with their primitives, `glue`'s
   boundary check, and the Kan operations at Glue types.
