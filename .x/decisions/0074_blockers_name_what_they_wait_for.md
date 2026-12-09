# 0074: A stuck match names the function it waits for

## Decision

A value stuck because a function has no clauses yet records that function. The
blocker of such a value is the function's own identity, encoded below the
`rigid` marker, and it is inherited unchanged by every match that gets stuck
on it. Forcing re-runs a stuck match only when the named function has been
defined, or the named metavariable solved, and each re-run consumes a step.

The division helper builtins `NATDIVSUCAUX` and `NATMODSUCAUX` are verified
against their defining equations like the other arithmetic builtins.

## Rationale

`agx check` did not terminate on

    +-identityʳ (suc n) = sym (cong suc (sym (+-identityʳ n)))

While a function is being defined its own calls are stuck. `sym` applied to
such a call was recorded as "blocked on something undefined", without saying
what. Forcing then asked whether `sym`, the stuck function, has clauses. It
does, so the match was run again, got stuck in the same way, and was forced
again. The loop made no call that consumed a step, so the step budget never
ended it. Bounded work that can be defeated by a loop the budget does not see
is not bounded.

Naming the awaited function removes the repetition instead of bounding it: a
stuck value is left alone until its named blocker changes. The step per retry
is a second, independent guarantee.

The comment on the division helpers in 0071's implementation said they have no
kernel shortcut. They have one, for four literal arguments. Binding them to an
arbitrary function was therefore the same inconsistency that 0071 closed for
addition.

## Evidence

Found by a session rewriting `lib/tree/tree.agda`, where the same shape took
over two minutes without output; upstream Agda 2.8.0 accepts it at once. Named
cases: `eval_test` checks that a match stuck on an undefined function is
returned unchanged at no cost in steps, also when nested, names that function
as its blocker, and resumes when it is defined; `definitions_test` checks the
source above and a variant with `trans`; `pragmas_test` checks that the
division helper is accepted with its standard clauses and refused with others
or with another type. All 68 specifications still check.

## Open questions

- Other loops in the evaluator and the unifier were not audited for steps.
  `force` on a solved metavariable and the level normalizer recurse without
  consuming one; both are bounded by the size of acyclic solutions, but that
  is an argument, not a check.
- The closed forms the kernel uses for the division helpers were checked
  against the defining equations by hand, not by a proof in the repository.
