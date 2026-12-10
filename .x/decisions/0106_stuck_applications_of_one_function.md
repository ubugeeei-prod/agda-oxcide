# 0106: A function applied to a metavariable against the same function stuck

## Decision

When one side of an equation is a function application that waits for a
metavariable and the other is an application of the same function that is
stuck for good, the two are compared argument by argument, provided every
clause of the function gives a value whose head is known: a constructor, a
datatype, a postulate, a function type, a sort, or a literal. Otherwise the
equation is postponed as before.

## Rationale

`toWitness s` with `toWitness : {a? : Dec A} → True a? → A` and
`s : True (IsS? xRy)` has to find `a?` from `True ?a = True (IsS? xRy)`,
that is from `T (isYes ?a) = T (isYes (IsS? xRy))`. It stood before 225
modules of the standard library fixture.

A stuck application is a normal form: the left side can equal it only by
becoming that application or by reducing to it. If no clause of the
function can give a stuck term, only the first remains, and the arguments
must agree. A function such as `skip (suc n) = skip n` can reduce to an
application of itself, so `skip ?m = skip x` has `?m = suc x` as well as
`?m = x`. Upstream draws the same line and calls it comparing an
application of an injective function; its trace for the source above shows
`T` and then `isYes` being compared this way.

## Evidence

A named case in `expression_test` infers the hidden argument through `T`
and `isYes` for a variable and for an application, and leaves `skip`
unsolved. Upstream Agda 2.8.0 accepts and rejects the same sources.

`unify.agda` proves that the constructor-headed function of the example is
injective and that `skip` has two solutions.
