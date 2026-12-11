# Homogeneous composition

[Decision 0607](0607_transport.md) checks and reduces `primTransp`. This step
does the same for `primHComp`, following pinned Agda 2.8.0
(`checkPrimHComp` in `Rules/Application.hs`, `primTransHComp` and
`doPiKanOp` in `Primitive/Cubical.hs`). It also reads the pattern lambdas
that write the sides of a composition. `primComp` stays refused.

## Rule

- **Application.** `primHComp {ℓ} {A} {φ} u a` must give all five
  arguments. Otherwise it is upstream's error `… must be fully applied`.
- **Base condition.** `u i0` must equal `λ _ → a` as an element of
  `Partial φ A`. Upstream compares partial elements only where `φ` holds.
  So agx compares `u i0 1=1` with `a` under each assignment of endpoints that
  makes `φ` hold, as decision 0607 computes them for `transp`. On a mismatch
  it reports the base first, as upstream does: `y != x of type A`.
- **Reduction.**
  - `hcomp u a` is `u i1 1=1` where `φ` is `i1`.
  - At a function type whose domain is the interval or a type known to be
    in a universe, applied to `x`, it is
    `hcomp {B x} {φ} (λ i o → u i o x) (a x)`. Without an argument it is
    the lambda that applies it, as for `transp`.
  - Every other type keeps the application stuck, and it waits on a
    metavariable in `φ` or in the type. That includes `Set`, where upstream
    keeps `hcomp` as a normal form.
- **Sides.** A pattern lambda whose clauses all bind the same leading
  variable before their face constraints, such as
  `λ { j (i = i0) → x ; j (i = i1) → q j }`, binds that variable and then
  checks the rest as a system. The variable must be an identifier that does
  not name a constructor, or `_`, spelled alike in every clause. Other
  forms stay `unsupported`.

## Differences from upstream

These differences never equate more terms than upstream does.

- **Data types.** Upstream composes in a datatype without indices or path
  constructors when every side and the base have the same constructor. agx
  keeps these stuck.
- **Paths, records and Glue.** Upstream composes in path types, records
  and Glue types. agx keeps these stuck.
- **Domains and levels.** These are as for `transp` in decision 0607.
- **Leading variables.** Upstream accepts clauses that name their leading
  variables differently. agx refuses them.

## Soundness

- At `φ = i1` the side is total, and the base condition makes it agree
  with the base at `i0`. The lid is the side at `i1`, which upstream
  returns too.
- The function rule is upstream's equation. The sides `λ i o → u i o x`
  agree with `a x` at `i0` because `u` agrees with `a` there. The base
  condition is checked once, at the written application.
- The leading variable is bound before the system is checked, exactly as a
  lambda binds it. The system is then checked with coverage and agreement
  (decision 0568).
- A missing rule leaves the application stuck, so it can only reject.

## Evidence

- Oracle-checked ch45 cases, all matching pinned Agda 2.8.0
  (`./x oracle --features ch45`: 34 cases, 17 accept and 17 reject):
  - `ex16` is now rejected with upstream's message `y != x of type A`.
  - `ex33` accepts path composition and its start point, the total lid,
    and pointwise composition of functions.
  - `ex34` rejects `hcomp` without its base.
- New `elab_test` cases cover each rule and stuck case, the eta lambda, a
  domain of unknown sort, the base error, and the accepted and refused
  forms of leading variables. Probes of the same programs matched Agda
  2.8.0, except one refusal: Agda accepts clauses with differently named
  leading variables.
- ch45 `ex15` still stops at `SSet` in `ex14`.

## Next

1. `SSet`, which `ex14` and `ex15` need.
2. Composition in datatypes, paths and records.
3. `Agda.Builtin.Cubical.Glue`.
