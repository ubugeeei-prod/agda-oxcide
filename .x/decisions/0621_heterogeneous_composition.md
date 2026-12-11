# Heterogeneous composition

[Decision 0607](0607_transport.md) reduces `primTransp` and
[decision 0608](0608_homogeneous_composition.md) reduces `primHComp`. This
step checks and reduces `primComp`, following pinned Agda 2.8.0
(`checkPrimComp` in `Rules/Application.hs`, `primComp` and `mkComp` in
`Primitive/Cubical.hs`). `Agda.Builtin.Cubical.HCompU` and
`Agda.Builtin.Cubical.Equiv` use it, so Glue types need it.

## Rule

- **Application.** `primComp {ℓ} A {φ} u a` must give all five arguments.
  Otherwise it is upstream's error `comp must be fully applied`.
- **Base condition.** As for `hcomp`, `u i0` must equal `λ _ → a` as an
  element of `Partial φ (A i0)`. agx checks it under each assignment of
  endpoints that makes `φ` hold and reports the base first:
  `y != x of type A`.
- **Reduction.** Where `φ` is `i1`, `comp A u a` is `u i1 1=1`. Otherwise
  it is upstream's `mkComp`, unconditionally:

      hcomp {ℓ i1} {A i1} {φ} (λ i o → forward i (u i o)) (forward i0 a)
      forward r x = transp {λ i → ℓ (i ∨ r)} (λ i → A (i ∨ r)) r x

  The `hcomp` and the transports then reduce, or stay stuck, by the rules
  of decisions 0607 and 0608.
- **Declaration order.** Agda.Primitive.Cubical declares `primComp` before
  `primTransp` and `primHComp`. agx declares it as a primitive without
  computation and gives it its reduction when `primHComp` is declared,
  naming the two operations it unfolds to. Until then its applications
  are stuck, which can only reject.
- **Construction.** The reduction builds a term with `Eval.Build`, which
  writes binders as OCaml functions as upstream's `NamesT` does, and
  evaluates it in an environment of the captured arguments.

## Soundness

- The reduction is upstream's equation, not a new one. Each forward
  transport `transp (λ j → A (j ∨ r)) r` is constant where `r` is `i1`, so
  it meets transp's side condition. At `i0` the sides are
  `transp (λ j → A j) i0 (u i0 o)`, which equal the base `transp A i0 a`
  wherever `φ` holds, because of the base condition. So the `hcomp` meets
  its own base condition.
- At `φ = i1` the side is total, and the result is the side at `i1`, which
  upstream returns too.

## Evidence

- Oracle-checked ch45 cases, all matching pinned Agda 2.8.0
  (`./x oracle --features ch45`: 42 cases, 21 accept and 21 reject):
  - `ex39` accepts the total side, path composition and its start point,
    `comp` along a constant `Nat` line as `hcomp`, pointwise composition
    of functions, and the unfolding along a variable line of types.
  - `ex40` rejects a base that disagrees with a side: `y != x of type A`.
  - `ex41` rejects the unfolding with sides transported from `i0`
    instead of `i`.
  - `ex42` rejects `comp` without its base.
- `eval_test` covers the total side, the unfolding, extra arguments and
  a partial application. `elab_test` covers the checks, a stuck `comp`
  along a variable line, and a primitive module without `primComp`.

## Next

1. `Agda.Builtin.Cubical.Glue`, `Equiv` and `HCompU`.
