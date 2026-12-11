# Transport

[Decision 0568](0568_partial_elements_and_systems.md) declared the Kan
operations and refused every use of them. This step checks `primTransp` with
its side condition. It reduces `primTransp` for some type formers, following
pinned Agda 2.8.0 (`checkPrimTrans` in `Rules/Application.hs`,
`primTransHComp` and `doPiKanOp` in `Primitive/Cubical.hs`). `primHComp` and
`primComp` stay refused.

## Rule

- **Application.** Every application of `primTransp` that the elaborator
  builds from source must give the level, the line `A` and the formula `φ`.
  Otherwise it is upstream's error `transp must be fully applied`. agx checks
  the whole application after its arguments, at both the inferring and
  checking entry points. A reflected term that names a Kan operation is
  refused, since that path does not reach the check.
- **Side condition.** `A` must be constant where `φ` holds. As in upstream's
  `forallFaceMaps`, each conjunction of `φ`'s normal form gives endpoints for
  its variables. Contradictory conjunctions are dropped. Under each
  remaining assignment, `A r` must equal `A i0` for a fresh `r`. Atoms that
  are not variables are ignored, as upstream does when they are not blocked.
  Ignoring an atom only strengthens the check. A formula that waits for a
  metavariable is `unsupported`; upstream postpones it.
- **Reduction.** `primTransp {ℓ} A φ a` is `a` where `φ` is `i1`.
  Otherwise, a line that is a lambda is opened at a fresh variable, and the
  result's type former decides:
  - a universe `Set ℓ` gives `a`;
  - a datatype without parameters or indices gives `a`;
  - a record without parameters or fields gives `a`;
  - the builtin postulates with constant transport give `a`: `Level` (unless
    `--level-universe` is on), `Char`, `String` and `Word64`;
  - a function type `(x : A i) → B i x` applied to `u` gives
    `transp (λ i → B i (v i)) φ (f (v i0))`, where
    `v i = transp (λ j → A (i ∨ ~ j)) (φ ∨ i) u`. When the domain is the
    interval, `v i` is `u`.

  Everything else stays stuck, and it waits on a metavariable in `φ` or in
  the line. That includes records with fields, datatypes with parameters or
  indices, path types, `Float`, abstract types, and lines that are not
  lambdas.
- **Fresh variable.** Evaluation has no context size. agx scans the line's
  value for its largest rigid level and opens the line one level above it.
  Quotation at that level re-abstracts the domain and codomain into
  closures. The scan costs a step per node, so the fuel bounds it.

## Differences from upstream

These differences never equate more terms than upstream does.

- **Domains.** Upstream transports a function's argument backwards only
  when the domain's sort is `Set ℓ` or the domain is `I`. Evaluation cannot
  see the sort of a variable. So agx transports only along domains whose
  sort it can read: a universe, a datatype, record or postulate whose type
  ends in `Set`, a function type of such types, or a path application at a
  universe. A domain whose head is a variable stays stuck, so
  `transp (λ i → A → B) φ f u` stays stuck in agx for a variable `A`. This is
  an incompleteness.
- **Levels.** The transports in the function rule take `ℓ`, the level of the
  whole function type. Upstream takes each part's own level. Conversion
  compares levels, so two such reducts can differ in agx where upstream
  equates them. This is an incompleteness.
- **Eta.** Upstream leaves `transp` at a function type unreduced until it is
  applied. Its type-directed conversion applies it to a fresh variable.
  agx's conversion is untyped, so `transp` at a function line with a readable
  domain is the lambda `λ x → transp A φ f x`. Both compare the same
  applications.

## Soundness

- The reduction at `φ = i1` is the identity. It agrees with the typing
  `A i0 → A i1` because the side condition makes `A` constant there.
  Without the check, `transp (λ i → p i) i1 a` would coerce along any path.
  ch45 `ex10` is rejected with upstream's message.
- The constant-line rules return `a` only where the line's value at a fresh
  variable is a closed type. So every point of the line is that type.
- The function rule is upstream's equation. `v i1` is `u`, because `φ ∨ i1`
  is `i1`, and `v i0 : A i0`. So `f (v i0) : B i0 (v i0)`, and the outer
  transport ends in `B i1 u`.
- A rule that agx does not implement leaves the application stuck. Stuck
  applications are equal only to the same application, so a missing rule
  can only reject.

## Evidence

- Oracle-checked ch45 cases, all matching pinned Agda 2.8.0
  (`./x oracle --features ch45`: 32 cases, 16 accept and 16 reject):
  - `ex09` is now accepted. `ex10` is rejected with `p i != A of type Set`.
  - `ex29` accepts the reductions for `Nat`, `Set`, `String`, a function
    line with `i` as the formula, backward and forward transport along a
    path of types, and a dependent function.
  - `ex30` rejects `transp (λ _ → A) i0 a ≡ a` for a variable `A`.
  - `ex31` rejects the forward direction for a function's argument.
  - `ex32` rejects `transp` that is not fully applied.
- New `elab_test` cases cover every rule and stuck case. They include
  records with and without fields, abstract types, a formula with a
  non-variable atom, a contradictory formula, a formula that waits for a
  metavariable, and the side condition with `φ = i1` and `φ = i`. Probes of
  the same programs matched Agda 2.8.0. A `metaprograms_test` case covers
  the refusal of reflected Kan operations.
- Record [0590](0590_transport_rules_model.md) (`TransportSide` and
  `TransportFunction` in `core/eval.agda`) proves in a model that the
  per-conjunction check makes the line constant wherever `φ` holds, and
  that the function rule agrees with the identity on that face. These are
  specification proofs about a model, not refinement of the OCaml.

## Next

1. `hcomp` by type former, with upstream's check `u i0 = λ _ → a`.
2. Transport for paths (needs `hcomp`), for records with fields, and for
   datatypes with parameters through their constructors.
3. `Agda.Builtin.Cubical.Glue`.
