# The pattern fragment has exactly one solution

A metavariable may be solved from `?m x₀ … xₙ = t` only when the spine
consists of distinct variables and t mentions no variable outside it.
Committing to a solution outside that fragment proves more than the
equation says. [`rename.agda`](../../agda-oxcide/semantics/core/rename.agda)
specifies how spine positions are found, and
[`unify.agda`](../../agda-oxcide/semantics/core/unify.agda) gave examples
for repeated variables. Neither stated why the fragment is the boundary.

`unify.agda`, module `PatternFragment`, is a semantic model. Variables
take values in an arbitrary set V, and a term is any function of the
environment. "t mentions only xs" means that t's value depends only on
theirs. A solution is a function of the spine's values. It proves:

- `exists`: when t depends only on the spine variables, renaming t (here,
  evaluating t in the environment that gives each spine variable its
  argument) solves the equation under every environment.
- `unique`: when the spine is distinct, any two solutions agree on every
  argument list of the spine's length, because `map-assign` realizes each
  such list as the spine's values.

On ℕ, the file also gives the two ways to leave the fragment:

- A constructor in the spine: `pred₁` and `pred₂` both solve
  `?m (suc x) = x` and differ at 0 (`preds-differ`).
- A variable outside the spine: `outside` shows that `?m x = y` has no
  solution.

The earlier `first` and `second` examples cover repeated variables. The
model omits syntax, the metavariable's own context and type, the occurs
check, pruning, and postponement. It also omits definitional equality, so
it says nothing about eta or about reductions that make an argument a
variable. This is a specification of the rule, not a proof about
`unify.ml` or `metas.ml`. The lane fixing meta solutions outside the
fragment owns the executable conformance cases.
