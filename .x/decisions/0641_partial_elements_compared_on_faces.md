# Partial elements compared on their faces

[Decision 0630](0630_interval_binders_and_partial_unions.md) left
`Agda.Builtin.Cubical.Equiv` stopped at
`inS (contr' …) : fiber … [ ψ ↦ fb ]`. agx compared the element
`λ _ → contr' … ψ fb` with `fb` at every proof of `IsOne ψ`, as functions.
Pinned Agda 2.8.0 compares two elements of `Partial φ A`, the type
`.(o : IsOne φ) → A`, only where `φ` holds (`compareTermOnFace` under
`equalFun` in `TypeChecking/Conversion.hs`, with `forallFaceMaps`). On
`ψ = i1`, `contr'` reduces to `fb 1=1`.

## Rule

- **Typed comparison.** `equate_argument`, the comparison at a known type,
  compares two values of a function type whose binder is irrelevant and
  whose domain is `IsOne φ` on each face map of `φ`. For every conjunction
  of `φ`'s normal form that assigns its variables consistently, it
  substitutes those endpoints into both sides and the codomain, applies the
  sides to the canonical proof, and compares them at the codomain. The empty
  face `i0` has no face maps, so it compares nothing. As upstream, an atom
  that is not a variable stays an assumption, and the comparison does not
  rely on it.
- **Where it applies.** When untyped conversion of two types fails,
  `equate_types` compares the arguments of a datatype at its telescope.
  Under Cubical Agda, it does the same for a postulated type former, such
  as `Sub` or `PathP`. So the partial element of `Sub A φ u`, the sides of
  an `hcomp` inside a path type's endpoints, and the elements of a postponed
  equation retried at its head's type are compared only where their face
  holds.
- **Builtins.** The core state records the `IsOne` and endpoint builtins
  when they are bound. Before that, nothing changes.

## Soundness

- Comparing on the faces is weaker only off `φ`, where a partial element
  has no value: upstream's elements of `Partial φ A` are not defined
  there. On each face, the comparison is ordinary typed conversion.
- A face that waits for a metavariable is not compared. The comparison
  fails, so it can only reject.
- Without `IsOne`, a function with an irrelevant domain is compared by
  function eta, as before. A session that never loads
  `Agda.Primitive.Cubical` pays one integer comparison when it compares at
  a type with an irrelevant binder, and the fallback of `equate_types` runs
  only after a mismatch.

## Evidence

- Oracle-checked ch45 cases, all matching pinned Agda 2.8.0
  (`./x oracle --features ch45`: 53 cases, 24 accept and 29 reject):
  - `ex47` accepts elements on the total face, on a variable, on a union,
    on the empty face, off the face, on a meet, `equivProof`'s `contr'`,
    and two compositions whose sides differ only off their formula.
  - `ex48`–`ex52` reject elements of `Sub` that differ on the face: on a
    variable, on a negated variable, on the total face, on one side of a
    union, and between two variables of `Partial φ Nat`.
  - `ex53` rejects compositions whose sides differ on their formula.
- `unify_test` covers the face maps, the empty face, a face waiting for a
  metavariable, a domain that is not `IsOne`, the comparison before the
  builtin is bound, and the `Sub` fallback. `elab_test` covers `inS`
  through elaboration.

## Corpus and cost

- On the testbox, against base `288198f0`, no module of the five fixtures
  changes outcome except agda-categories modules near the time limit: nine
  move between timeout and a verdict in both directions, and the two that
  newly reject, `Setoids.CCC` and `Monoidal.PointwiseTensor`, report the
  same error with the base binary given more time. The standard library
  stays at 1054 of 1187 and Cubical at 1 of 1091, which still stops at
  `Agda.Builtin.Cubical.Glue`.
- Release builds under cachegrind (`--cache-sim=no`) on the testbox:
  `Data/Nat/Properties` 2,626.7M to 2,627.0M instructions (+0.011%),
  `Data/List/Properties` 4,768.2M to 4,768.8M (+0.012%), and
  `Algebra/Lattice/Properties/BooleanAlgebra` 1,523.5M to 1,523.6M
  (+0.009%), all with identical output.

## Next

1. Land the Glue embedding, which reaches `Agda.Builtin.Cubical.Equiv`.
