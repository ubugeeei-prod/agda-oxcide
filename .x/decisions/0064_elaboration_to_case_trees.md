# 0064: Elaborate clauses to case trees with slot refinement

## Decision

Add the elaborator `agda-oxcide/semantics/elab` over `parse`, `scope`, `core`,
and `library`. Clauses are compiled to case trees by solving
pattern-against-slot constraints. Splits refine a context of slots by giving
slots definitions and re-evaluating dependent values. `with` and `rewrite`
become auxiliary functions whose clauses are matched against the parent's
arguments. Positivity and size-change termination are checked before a
definition can be relied on.

## Rationale

The colocated specifications are ordinary Agda: implicit arguments, indexed
families, `with`, `rewrite`, records, `where`, generalized variables. Checking
them with agx is Phase 2 of the roadmap.

Compiling all clauses of a definition into one tree gives evaluation, coverage,
and clause checking from a single traversal. Keeping every variable in a slot,
and expressing refinement as definitions of slots, avoids telescope reordering
and term substitution during left-hand-side checking. The runtime environment
of a tree has the same layout as the elaboration context, so a leaf body needs
no translation.

Treating with-clauses as clauses of the auxiliary function reuses the same
constraint solver for repeated parent patterns and ellipses; no separate
pattern-stripping pass exists.

With-abstraction is syntactic and can produce an ill-typed type. The generated
type is therefore checked by a separate checker over kernel terms. That checker
is the beginning of the independent trust boundary the architecture asks for;
it does not yet re-check definitions.

Metavariables are untyped in the kernel. Universe levels of implicit arguments
are recovered by recording, for each inserted metavariable, the type its
position requires, and comparing it with the type of the solution.

Unreachable clauses are rejected rather than warned about, because this
algorithm never checks them.

## Evidence

All 32 colocated specifications and the owned fixtures check; `wrong_type.agda`
is rejected with `Bool !=< Nat`, the reason the oracle test expects. Thirteen
named cases hold positive and negative sources for implicit arguments, indexed
families, coverage, absurdity, termination, positivity, universes, `--without-K`,
`with`, `rewrite`, records, local definitions, modules, imports, and literals.
`elab.agda` is checked by upstream Agda 2.8.0 and by this elaborator.

## Open questions

- `--without-K` does not restrict injectivity for indexed constructors, and
  index sorts are not checked. agx may accept definitions that upstream rejects
  under that flag.
- Instance arguments, module application, pattern synonyms, coinduction, and
  the other items listed in the component documentation are explicit errors.
- Termination uses values reconstructed from the case tree without the
  equations solved by index unification, so it is conservative there.
- Diagnostics print the defining names of globals, not the names in scope.
- Elaborated definitions are not re-checked by an independent kernel.
