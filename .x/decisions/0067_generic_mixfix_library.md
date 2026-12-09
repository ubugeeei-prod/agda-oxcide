# 0067: Move mixfix resolution to `lib/mixfix`

## Decision

The operator-name splitter and the precedence-climbing resolver move from
`agda-oxcide/semantics/scope` to `lib/mixfix` (`agx-mixfix`). `scope` keeps
namespaces and the index from name parts to the operators in scope.

While an operator waits for its next name part, a token with that spelling ends
the current hole; continuing the hole with it is the fallback. Backtracking has
a step budget.

## Rationale

The resolver is generic in its atoms and has no dependency on Agda syntax or
types. Language-independent libraries belong under `lib/` (owner request,
2026-12-10).

The earlier resolver parsed an inner hole greedily. With `_,_↦_` and `_↦_`
both in scope, `Γ , k ↦ v` failed: the hole consumed `k ↦ v`. Upstream Agda
accepts it. Preferring the awaited part fixes this without a general
backtracking grammar, and the fallback keeps inputs such as `Γ , [ k ↦ w ] ↦ v`
working.

Unbounded backtracking over candidate notations is work driven by input, so it
is bounded like other externally driven work.

## Evidence

Nine named cases in `lib/mixfix` cover splitting, precedence, associativity,
prefix, postfix, closed and general mixfix operators, the shared-part case,
error positions, and the step budget. `mixfix.agda` proves the hole count and
the admission laws; `scope.agda` proves lookup, shadowing, framing, and removal
for a list model. Both are checked by upstream Agda 2.8.0 and by agx.

## Open questions

- Non-associative chains and mixed associativity are still grouped left.
- The elaborator does not pass a step budget tied to its own; the default of
  one million steps per application applies.
