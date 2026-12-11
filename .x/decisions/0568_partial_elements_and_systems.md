# Partial elements and systems

[Decision 0510](0510_cubical_option_and_interval_builtins.md) bound the
interval. Every cubical module still stopped at `BUILTIN ISONE`. This step
binds the rest of `Agda.Primitive.Cubical`. It checks partial elements and
systems, and it declares the Kan operations but refuses every use of them.

## Rule

The rules follow pinned Agda 2.8.0 (`Agda/TypeChecking/Rules/Builtin.hs` and
`Agda/TypeChecking/Primitive/Cubical.hs`).

- **Builtins.** Like the interval builtins, these bind only under a cubical
  mode and only in the embedded, verbatim `Agda.Primitive.Cubical`. Any other
  module gets upstream's `Duplicate binding` error.
  - `ISONE` introduces `IsOne : I → SSet₀`, a postulate.
  - `PARTIAL` and `PARTIALP` introduce functions:
    - `Partial {ℓ} φ A` computes to `.(o : IsOne φ) → A`.
    - `PartialP {ℓ} φ A` computes to `.(o : IsOne φ) → A o`.

    This is how upstream `primPartial'` and `primPartialP'` compute. The
    proof argument is explicit and irrelevant, as in upstream's `pPi'`.
  - `ITISONE`, `ISONE1` and `ISONE2` bind postulates after checking them
    against upstream's types. `ISONEEMPTY` and `PATHP` bind postulates; the
    `PathP` type is checked too.
  - `PATH` binds `_≡_` of the embedded `Agda.Builtin.Cubical.Path`.
- **`primPOr`** reduces as upstream does:
  - `primPOr i j u v` is `u` when `i` is `i1` or `j` is `i0`.
  - It is `v` when `i` is `i0` or `j` is `i1`.
  - Otherwise it is stuck, and it waits on a metavariable in a face.
- **Kan operations.** `primTransp`, `primHComp` and `primComp` are declared
  with upstream's types. Upstream compares the written type with its own,
  which fixes the sort of the unused interval binder. agx takes upstream's
  type directly; only the embedded module can declare these. Using any of
  them is `unsupported`, so nothing reduces wrongly.
- **Systems.** A pattern lambda whose clauses are only face constraints is
  checked against the expected type `.(o : IsOne φ) → B`. Function clauses
  that differ only in their trailing face constraints, such as
  `f i (i = i0) = a` and `f i (i = i1) = b`, are read as one clause
  `f i = λ { (i = i0) → a ; (i = i1) → b }`. Their common patterns must be
  spelled alike, and the clauses must have no `where`, `with`, `rewrite`
  or `using`.
  - A constraint is `(x = i0)` or `(x = i1)`, where `x` is a bound
    interval variable. Other forms, and constraints that contradict each
    other, are `unsupported`.
  - A clause's face `ψ` is the meet of its literals (`x` or `~ x`). Its
    body is checked where its variables are the endpoints. agx refines the
    context with them, as it refines a slot after a split, so that
    `(i = i0) → a` has type `A i` with `a : A i0`.
  - Coverage: `φ` must equal the join of the faces in the interval's
    conversion (decision 0496). That conversion is De Morgan, so
    `(i = i0)` and `(i = i1)` cover `i ∨ ~ i` but not `i1`.
  - Agreement: for any two clauses whose faces are consistent, both
    bodies are evaluated where the combined face holds. They must be equal.
  - The value is a chain of `primPOr` over the faces, with each body as a
    partial element that ignores its proof.
- **Empty faces.** `IsOne i0` counts as uninhabited, so `λ ()` and absurd
  clauses are accepted at `Partial i0 A`. No other `IsOne φ` counts, since
  the algebra is not Boolean.
- **Domains.** Under a cubical mode, the type of an unannotated binder such
  as `∀ i → …` stays an unsorted metavariable, as it does under
  `--level-universe`. It can then become `I`, whose sort is `IUniv`.
- **Paths.** `PathP` is bound, but path lambdas, path application, and
  interval patterns on a path type are `unsupported` until step 2.

## Soundness

- A system's value at a proof of `IsOne φ` is a clause body only where that
  clause's face reduces to `i1`. A face is a meet of literals on variables,
  so it reduces to `i1` exactly when each variable is that endpoint. The
  body was checked with those variables at their endpoints, so it has the
  expected type there. Where no face is `i1`, the system is stuck.
- Agreement is checked on every consistent overlap. So whichever clause
  `primPOr` picks, the value is the one that Agda's system gives.
- agx compares partial elements as written. Upstream compares them only on
  their faces (`compareTermOnFace`). agx's comparison never equates more,
  so this is an incompleteness.
- `IsOne` proofs are irrelevant arguments. Upstream also treats all proofs
  of `IsOne φ` as equal (`cmpDef` returns at once for `IsOne`).
- `IsOne i0` is empty in the cubical model, and upstream postulates
  `isOneEmpty : PartialP i0 A` on that basis.
- The Kan operations and path types are refused where they are used, so no
  term reaches them.

## Evidence

- Specification proofs in record
  [0534](0534_face_systems.md) (`FaceSystems` in `core/eval.agda`, commit
  `ca26d035`) model this representation:
  - `checked-coherent`: pairwise agreement on consistent conjunctions makes
    a system coherent.
  - `chain-glue`: the `primPOr` chain is the glued element.
  - The four `por` lemmas give `primPOr`'s reductions; the reduction at
    `j = i1` relies on that agreement.

  These are proofs about a model, not refinement of the OCaml.
- New `elab_test` cases cover:
  - systems in clause and lambda form, overlaps, `λ ()` and absurd
    clauses;
  - `primPOr` reductions;
  - face refinement (`a : A i0` at `A i`);
  - every refusal and error path;
  - stand-in modules for wrong builtin types and orders.
- ch45 cases now stop at the first path lambda in `ex01`, which agx
  refuses. ex08 is now rejected with upstream's `InfectiveImport`.
- The Cubical fixture is now checked with its library's flags
  (decision 0526). Its two conformance cases stop at
  `module not found: Agda.Builtin.Cubical.Sub` (`Cubical/Core/Primitives`
  line 9), after `Agda.Primitive.Cubical` and `Agda.Builtin.Cubical.Path`.
  Before this change they stopped at `BUILTIN ISONE`.

## Next

1. `PathP`: path lambdas with boundary checks, path application that
   reduces at the endpoints from the type, path eta, and interval clause
   patterns with per-clause boundary checks.
2. `transp` and `hcomp`, one type former at a time.
