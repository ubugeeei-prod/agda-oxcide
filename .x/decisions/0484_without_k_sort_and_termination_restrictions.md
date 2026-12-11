# Apply Agda's without-K sort and termination restrictions

## Decision

Under `--without-K` or `--cubical-compatible`, agx now enforces two Agda
2.8.0 restrictions that it had skipped:

1. **Index sorts.** The type of every index of a datatype must fit in the
   datatype's sort. A datatype in `Prop ℓ` is compared as `Set ℓ`.
   `Datatypes.index_sorts` runs in `data_header`, after the header's
   metavariables are solved. A signature declared ahead of its
   constructors, a mutual block header, and a generalized index all pass
   through it. `Kernel.core_sort` infers each index type's sort in the
   telescope that binds the earlier indices. `Core.sort_leq` compares it
   with the datatype's sort, which cannot depend on the indices. An index
   whose sort is unknown is an error. A level inequality that `sort_leq`
   cannot establish is a rejection.
2. **Structural descent.** A parameter of a function counts in the
   termination order only when its type, under its own arguments, is a
   datatype or a record. `Termination.structural_parameters` reads this
   from the function's declared type. `Termination.check` leaves the
   columns of every other parameter unknown in each call matrix. A
   parameter bound beyond the declared telescope, such as one bound by a
   lambda in the body, never counts.

With K, neither restriction applies.

## Rationale

Agda enforces both rules for the same reason. Without K, the equations that
a match introduces cannot be trusted to make a large type small or a value
structurally smaller.

- Index sorts: `checkIndexSorts` in
  `Agda.TypeChecking.Rules.Data` (issue #3420). A small family indexed by
  a large type, such as
  `data _≡₀_ {ℓ} {A : Set ℓ} (x : A) : A → Set`, lets matching decide
  equations between large values in a small universe. The user manual
  lists `--without-K` together with `--large-indices` as known to be
  inconsistent.
- Structural descent: `setMasks` and `maskNonDataArgs` in
  `Agda.Termination.TermCheck` (issue #1023). In `noo .WOne refl (wrap f)
  = noo FOne iso f`, the third argument has type `X`. `f` is smaller than
  `wrap f` only because matching `refl` identified `X` with `WOne`, and
  with the postulated `WOne ≡ FOne` the function proves `⊥`. Agda masks
  every pattern at a type that is not a datatype or record. It compares a
  masked variable with itself as unknown, not as equal, which is what an
  unknown column in agx expresses. It also marks a function whose result
  type is not a datatype or record as unguarded. agx has no guardedness
  check yet, so that half has no counterpart.

Details of the pinned Agda behavior:

- `--large-indices` does not disable `checkIndexSorts`. It only skips the
  universe check for constructor arguments that the indices force, and it
  is off by default with and without K. agx still refuses the option. A
  lane that admits it must skip only the forced arguments.
- `NO_UNIVERSE_CHECK` disables both universe checks. agx refuses the
  pragma.
- `SizeUniv` indices and `Size` patterns are exempt from the rules above.
  agx has no sized types.
- A constructor argument or record field that does not fit is the error
  warning `ConstructorDoesNotFitInData`. agx already rejected both before
  this change.

## Evidence

- `ch32_without_k/ex16_small_equality_rejected` is now rejected with
  "without K, the index A of sort Set ℓ does not fit in the datatype's sort
  Set". `ch32_without_k/ex13_structural_descent` is now rejected with
  "termination checking failed for noo". Both entries were removed from
  `feature_known_wrong_acceptances.txt`. The other ch32 cases keep their
  outcomes.
- Index-sort probes matched Agda 2.8.0 on rejections and acceptances. They
  covered `Set → Set` under `--cubical-compatible`, `Set a` indices in
  `Set b`, generalized index variables, signatures declared ahead of their
  constructors, mutual block headers, record- and `Setω`-typed indices, and
  `Level`, joined-level, and commuted-join indices.
- No other ch28–ch32 reject case concerning sorts or universes was
  wrongly accepted before this change. The same holds for ch29 and ch30.
  The ch31 Prop cases are rejected because `--prop` is refused, not
  because agx checks Prop sorts.
- `datatypes_test.ml` and `termination_test.ml` cover each rule with K
  and without it.
- Corpus regression: the pinned fixture corpus ran once with both rules
  and once at the parent commit `0431f26e`, each in the dev profile with
  30 jobs and a 30-second deadline on Linux x86_64. Both runs accepted 935
  of 2,919 modules. Every module's outcome, stdout, and stderr were
  byte-identical. No module was newly rejected, including in the standard
  library and agda-categories, which use universe levels and
  `--cubical-compatible` throughout.

## Open questions

- With `--prop` supported, a datatype in `Prop` must compare its
  constructor arguments as `Set ℓ` (Agda's `propToType`), and record
  fields must stay in `Prop`.
- When coinduction or a guardedness check is added, a function whose
  result type is not a datatype or record must count as unguarded without
  K.
- `--large-indices`, `NO_UNIVERSE_CHECK`, `--type-in-type`,
  `--omega-in-omega`, and `--cumulativity` are still refused.
