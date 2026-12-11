# Bound nested inversions as upstream's --inversion-max-depth

Inverting a function through its clauses
([0550](0550_injectivity_inversion_in_unify.md)) can run forever on an
unsatisfiable equation. Agda's `Fail/Issue431` is

```agda
double ?x = suc (double ?y)
  ?x := suc ?x₁   ⟶   suc (double ?x₁) = double ?y
  ?y := suc ?y₁   ⟶   double ?x₁ = suc (double ?y₁)   ⟶ …
```

agx followed this chain until the 20 000-frame depth budget ran out. It
reported `resource: checking resource budget exhausted`, although the
program is simply ill-typed.

## Upstream

`Agda.TypeChecking.Injectivity.useInjectivity` increments
`eInjectivityDepth` locally around each inversion. Once the depth exceeds
`--inversion-max-depth` (default 50), it emits the `InversionDepthReached`
warning and falls back to postponing the equation. A postponed constraint
keeps the context it was raised in, including that depth, so waking it
does not start a fresh chain. The module then fails with
`UnsolvedConstraints` and `UnsolvedMetaVariables`, which is a semantic
error.

## Decision

- The core state has `inversion_depth` and `max_inversion_depth`.
  `use_injectivity` refuses to invert, and the equation waits, when the
  depth has reached the maximum. Otherwise it increments the depth around
  the inversion and restores it on return and on an exception.
- A postponed equation records the depth at which it waited
  (`postponed.inversion`). `wake`, `retry`, and the recovery in
  `try_stuck_family` resume it at that depth. Without this, `retry`
  restarted each chain at depth 0 with fresh metavariables and counted the
  new solutions as progress. Issue431 then exhausted the step budget after
  100 s instead of the depth budget.
- `--inversion-max-depth=N` (N ≥ 0) sets the limit for a module and is
  restored around imports, like `level_universe`. A negative N is refused
  as unsupported, like `--instance-search-depth`.

The unsolved metavariable is reported as a semantic diagnostic, as
upstream reports it. The step and depth budgets stay as resource limits
for work this bound does not cover.

## Evidence

- `owned/rejected/metas/inversion_depth_limit.agda` is the chain above
  under `--inversion-max-depth=10`. Pinned Agda 2.8.0 reports
  `InversionDepthReached`, `UnsolvedConstraints`, and
  `UnsolvedMetaVariables` at 26:16, and agx now reports an unsolved
  metavariable at 26:16. Agda's `Fail/Issue3067` (default depth 50) is
  listed in `upstream_rejected.tsv`. `Fail/Issue431` and `Issue431b`
  behave the same, but their `-v warning:1` flag is outside what the
  upstream harness passes on. Checked by hand, agx rejects them at 16:25
  and 19:7. Before this change, Issue431 without the option exhausted the
  depth budget.
- `unify_test` "should stop inverting at the inversion depth and resume
  there" covers the limit, a retry that resumes at the recorded depth, a
  higher limit that solves the equation, and restoring the depth after a
  failing inversion and after a failing retried equation.

## Open questions

- Upstream also counts the active problems (`max nProblems injDepth`).
  agx has no notion of active problems, so it counts only nested
  inversions.
- The `InversionDepthReached` warning is not reported. Upstream shows it
  only alongside the unsolved constraint that makes the module fail.
