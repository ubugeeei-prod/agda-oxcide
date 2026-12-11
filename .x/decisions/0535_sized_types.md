# Sized types

## Decision

Check `--sized-types` the way Agda 2.8.0 does, porting its size
comparisons, its size constraint solver, and the size cases of its
termination checker. Where agx cannot reproduce a decision, it rejects.

- `Agda.Builtin.Size` is embedded with the other builtin modules. The six
  size pragmas declare their names, as upstream's `bindBuiltinNoDef` does,
  and need `--sized-types`. `Size`, `Size<_`, `↑_`, `∞`, and `_⊔ˢ_` are
  postulates, so evaluation never computes with sizes. `SizeUniv` is a new
  kernel sort, `Size_universe`: its sort is Setω, a function type from sizes
  has the sort of its codomain (`funSort SizeUniv b = b`), it is related to
  no other sort by `leqSort`, it admits no data or record declaration, and a
  size index or field fits in any datatype or record.
- Checking a term against its expected type is `coerce`: a comparison
  `inferred ≤ expected` that is contravariant in function domains, compares
  type formers argument by argument by polarity, puts `Size< u` below `Size`,
  forces `u = ∞` for `Size ≤ Size< u`, and compares a size `v` with a bounded
  size type `Size< u` by `↑ v ≤ u` (`coerceSize`). Sizes are compared as
  upstream's `compareSizes` does, by their maximum views; equal sizes are
  sizes below each other, so `↑ ∞ = ∞` and `i ⊔ˢ j = j ⊔ˢ i` there. A
  comparison that needs a metavariable waits as a size constraint.
- A metavariable of type `Size< u` carries the constraint `↑ X ≤ u`
  (`boundedSizeMetaHook`).
- When a declaration is finished, the waiting size constraints are solved by
  `lib/size_solver`, a port of upstream's `WarshallSolver`: constraints and
  the hypotheses `j < u` of the context become a transitively closed graph,
  each metavariable gets the least upper bound of its lower bounds, or else
  the greatest lower bound of its upper bounds, and solving repeats until
  nothing changes. Outside a local block, size metavariables left unsolved
  become `∞` (`DefaultToInfty`). The constraints are then checked again.
- Index unification strips size successors (`StripSizeSuc`): `↑ u = ↑ v` is
  `u = v`, and `↑ u = ∞` is `u = ∞`.
- Termination checking treats `↑_` as a constructor in dot patterns and
  arguments, registers `↑ t` against a non-successor pattern as an increase,
  and counts a variable of type `Size< u` as smaller than `u`
  (`compareVarVar`). Size arguments count as structural parameters under
  `--without-K` (`setMasks`).

## Rationale

Upstream relates sizes only through comparisons and the solver, never
through evaluation, so the size builtins can stay postulates. Agda's
conversion is untyped; agx's is too, so the size comparisons happen where
the elaborator knows the types: at the places that compare an inferred type
with an expected one, and in the arguments of type formers, whose argument
types the former's signature gives.

Upstream computes polarities for every argument from the positivity
checker's occurrences. agx gives a polarity other than `Invariant` only to
arguments of type `Size`: a parameter by its occurrences in the constructor
or field types, an unused one being `Nonvariant`, and the first index of a
datatype by `sizePolarity`. Other arguments, such as the element type of a
sized list, are compared for equality. This is a deliberate deviation that
can reject a program Agda accepts, never the other way.

Constraints from contexts that are not extensions of one another are not
cast to a common context, as upstream's `castConstraintToCurrentContext`
does by matching variable names; agx refuses them. A solution that is a
bare constant is refused, where upstream would fail an internal assertion.

## Known inconsistency

Agda's sized types are inconsistent: `∞ < ∞` holds (`Size< ∞` contains `∞`,
and `Size` and `Size< ∞` are interchangeable), which with size-indexed
induction proves `⊥`. This is why `--safe`
refuses `--sized-types`, which agx already enforces. agx accepts what Agda
accepts here and does not add restrictions that would reject programs that
rely on `∞ < ∞`.

## Evidence

- `ch43_sized_types`: all 16 owned cases agree with Agda 2.8.0, 9 of which
  were wrongly rejected before. `ch19_built_ins/ex35` and
  `ch29_sort_system/ex14` now agree as well.
- Probes compared with pinned Agda 2.8.0 for downward subtyping, the
  contravariance of coinductive size indices, phantom size parameters,
  bounded sizes, `⊔ˢ`, unsolvable constraints, and non-terminating calls at
  the same size; agx rejected none that Agda accepted wrongly and accepted
  none that Agda rejected.
- Unit cases in `sizes_test.ml` and `lib/size_solver/size_solver_test.ml`.
- In the standard library, `Size`, `Codata.Sized.Thunk`, and
  `Codata.Sized.M` check.

## Open questions

- Polarities of arguments that are not sizes, as above.
- `Codata.Sized.Stream` needs constraints from sibling clause contexts to be
  solved together; `Codata.Sized.Conat` projects a field of a term whose
  type is still a metavariable.
