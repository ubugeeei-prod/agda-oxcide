# Quote what unquote built in the form it was written

The proof lane found a wrong acceptance (record
[`0538_reflection_round_trip`](0538_reflection_round_trip.md)).
`quoteTerm (unquote (give (quoteTerm (suc (suc zero)))))` was
`lit (nat 2)` in agx, but pinned Agda 2.8.0 keeps
`con (quote suc) [… con (quote zero) []]`. So agx accepted
`… ≡ lit (nat 2)` by `refl`, which Agda rejects, and it rejected the round
trip that Agda accepts.

## Cause

`unquote` elaborates the reflected term to `suc (suc zero)` and solves the
hole with it. The core keeps a metavariable's solution as a value. In a
value the constructor `zero` is the literal `0`, and `suc` of a literal is
a literal, so `quoteTerm` read the solution back as `2`.

## Decision

- When `unify` solves the hole of the running tactic, the interpreter
  records the elaborated term against the hole's metavariable, together
  with the hole and the size of its context. `catchTC` undoes the record of
  a failed computation along with its solutions.
- `quoteTerm` that meets that hole, in the same context, quotes the recorded
  term. This is Agda's behaviour: its metavariable's solution is the
  elaborated term. The record is used only while it is convertible with the
  metavariable's actual solution.
- Any other solved metavariable is still read back from its value. When
  that value holds a natural number, its written form cannot be known, so
  `quoteTerm` is refused. For example, Agda reflects the hidden argument of
  `idN (refl {x = suc zero})` as `con (quote suc) […]`.

## Evidence

The owned cases `ch49/ex21_round_trip_keeps_constructors` (accepted) and
`ch49/ex22_constructors_are_not_literals` (rejected) match pinned Agda
under `./x oracle --features ch49`, and agx now gives the same verdicts.
`quotation_test.ml` covers a hole solved from either side of `unify`, a
`catchTC` whose failed branch solved the hole first, the rejected
equation, and the refused hidden argument.
