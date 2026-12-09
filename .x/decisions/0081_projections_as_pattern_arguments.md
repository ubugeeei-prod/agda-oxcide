# 0081: A projection of a variable is a pattern argument

## Decision

When a metavariable is applied to `π p`, the projection of a variable, that
argument is accepted in a pattern as if it were a variable of its own. The
solution abstracts over it, and the right-hand side may mention `π p` but not
`p` itself. The same projection twice, or `p` beside one of its projections,
is still no pattern.

## Rationale

`dmap′ f g = dmap f g` in `Data.Product.Base` asks for families `B` and `Q`
with `Σ (B (fst p)) (Q (snd p)) = X (fst p) × Y (snd p)`. For a record with
eta every pair of values is the pair of projections of some `p`, so the
equation determines the families as functions of two arguments, exactly as if
`p` had been written `(a , b)`. Upstream Agda reaches the same solution by
expanding `p` into a pair of fresh variables; treating the projections as the
variables avoids rewriting the context.

Any solution found this way satisfies its equation. It is the only solution
when the record has eta and every field is among the arguments. Otherwise
another solution may exist that differs outside the image of the projections,
and committing to this one can make a later constraint fail that the other
would satisfy. That rejects programs; it does not accept ill-typed ones.

## Evidence

A named case in `unify_test` covers the solution for `?m (fst p) (snd p)`, a
projection or the variable that is not an argument, a repeated projection, and
a variable beside its projection. A named case in `metas_test` checks
`dmap′ f g = dmap f g`. `Data.Product.Base` of the standard library fixture
now checks completely, and the number of modules of that fixture that check
went from 12 to 20.

## Open questions

- The record is not required to have eta, and not every field needs to be an
  argument, so the solution is not always the most general one.
- A right-hand side that mentions `p` whole is not rewritten to the
  constructor applied to the arguments, even when every field is there.
