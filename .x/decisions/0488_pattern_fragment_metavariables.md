# 0488 Solve metavariables only inside upstream's pattern fragment

agx accepted declarations that pinned Agda 2.8.0 rejects with
UnsolvedConstraints and UnsolvedMetaVariables. Each acceptance came from
a solver shortcut that chose one solution of an equation that has
several. Agda solves `?α args = v` only when the arguments, after
reduction and eta, are distinct variables or eta record constructors of
variables. Otherwise it prunes arguments that cannot be matched on, or
postpones the equation. The relevant upstream code is
`Agda.TypeChecking.MetaVars` (`assign`, `inverseSubst'`,
`checkLinearity`) and `Agda.TypeChecking.MetaVars.Occurs` (`prune`,
`hasBadRigid`, `isNeutral`), read at the pinned `v2.8.0` fixture.

## Divergences and changes

1. Pruning neutral arguments. `subst (λ x → Q x _) e q` with
   `e : n + d ≡ d + n` leaves `?m (n + d) = t`. agx pruned the argument
   because `n + d` was stuck on rigid variables, then solved `?m := t`.
   Agda binds `_+_` and the other natural number builtins as
   primitives, and `isNeutral` treats a stuck primitive as matchable, so
   `prune` does nothing. Only a stuck call to a function without a
   builtin binding counts as finally stuck now. The same motive over a
   clause-defined addition still prunes and solves, as upstream does.
   Tightening this exposed that agx's pruning was otherwise narrower
   than upstream's: it looked only at direct variable arguments of a
   stuck call, gave up at a projection, and treated postulate and
   datatype applications, function types, and sorts as matchable. Agda
   prunes an argument of any of those neutral forms when a variable
   absent from the right-hand side occurs definitely rigidly anywhere
   inside it (`rigidVarsNotContainedIn`), skipping calls blocked on a
   metavariable. agx now does the same, so
   `[ contradiction′ ¬∀P , lemma ] $ search-least⟨¬ P? ⟩` in
   `Data.Fin.Properties` solves its motive by pruning instead of by the
   constructor shortcut below, and `cong _ e` over a projection of a
   stuck call checks as it does upstream.
2. A family over a constructor argument. `try_stuck_family` solved
   `?F (suc x) = Nat` by dropping the constructor argument. Agda inverts
   only constructors of eta records with relevant fields whose fields
   are variables, through the record's projections. Any other
   constructor is matchable and the equation stays open. The candidate
   now requires such a record constructor of variables, and a field
   variable that is also a later argument is not available to the
   solution. `uncurry _+_` still checks.
3. A level applied to a constructor argument. `assign_level_over_constructor`
   solved `?ℓ true ℓ = lsuc ℓ` by dropping the nullary constructor. It
   compensated for the variable of a non-dependent arrow entering the
   scope of metavariables in its codomain. Agda checks the codomain of
   `A → B` outside that binder (`NoAbs`), and `844a306c` already binds
   an explicit arrow's variable as inaccessible, so in
   `Set a → Kind → Set b → Set _` the level never takes the `Kind`
   argument and is solved as a pattern. The shortcut and
   `Rename.rename_specialized_level` are removed. With named binders,
   `(b : Bool) (ℓ : Level) → Set _`, both agx and Agda now reject.

Probes that agreed already: a non-linear `?F x x = x` stays unsolved and
`?F x x = zero` is solved; a solution that would mention a variable out
of the metavariable's scope is rejected; a literal argument blocks
solving; a pair of variables is inverted.

## Evidence

Owned fixtures check against pinned Agda through `./x oracle`.
`rejected/metas/` gains `stuck_sum_motive`, `successor_family`,
`pair_component_family`, and `named_binder_level`, which both
checkers reject with unsolved metavariables. `solvable_metas` is
accepted by both and covers implicit arguments, a plain pattern motive, pruning a stuck clause call, a
repeated variable the solution does not mention, a pair inversion, and a
level under anonymous arrows. `unify.agda` and `context.agda` gain the
corresponding specification examples. Unit tests beside the unifier pin
the primitive and constructor cases.

`./x corpus --fixture standard_library --jobs 4` ran on the change
over `9107343` while the machine's load average was about 100. Every
completed check matched or improved on the recorded `9ba0e4b` outcomes:
749 modules accepted against 733, and no module turned from accepted
to rejected. Nine previously accepted modules hit the 30-second
deadline. Each of the nine was then rerun alone with both the baseline
build and the candidate build. All nine are accepted by both, with
comparable CPU time (2.55–2.97 s for the candidate, 2.65–3.11 s for the
baseline; Data.Bool.Solver takes 16.1 s for each). The baseline build
also accepts 24 of the 25 new acceptances. The other one,
Data.List.Zipper.Properties, is accepted because of the wider pruning;
the baseline rejected it with an unsolved metavariable at 128:24.
Pinned Agda accepts every module in the fixture. An intermediate build
with the restriction from item 2 but without the wider pruning from
item 1 rejected 71 standard library modules at Data.Fin.Properties
1074:29. That regression is why pruning now follows `hasBadRigid`.

The agda-categories run (`--fixture agda_categories --jobs 4`) accepted
150 modules against 146. No module that was previously accepted is
rejected, and 57 checks hit the deadline under the same load. The
baseline build also accepts two of the four new acceptances. The other
two, Data.Quiver.Morphism and Categories.Category.Instance.Quivers, are
accepted because of the wider pruning. After rebasing onto main, the
pinned conformance expectations change only in two metavariable
numbers, and the owned feature gate is unchanged.

## Open questions

Arguments of a stuck call are not classified by relevance, so an
irrelevant argument can count as rigid where upstream ignores it.
Singleton types that heal non-linear arguments upstream
(`isSingletonTypeModuloRelevance`) are not modeled, which rejects more,
never less. Eta record constructor arguments are inverted only for the
constant family that `try_stuck_family` builds after settlement.
