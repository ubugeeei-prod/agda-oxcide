# Check an absurd function argument after the result type

`composite[4] = composite-≢ 2 (λ()) (divides-refl 2)` checks `λ()` against
`2 ≢ n`, where only the expected `Composite 4` fixes `n`. agx checked the
arguments in order because `2` is a dependent argument, and the absurd
function met an undecided equation `n ≟ 2`. Pinned Agda postpones the
emptiness check of an absurd lambda while its domain is blocked on a
metavariable.

When a later argument is an absurd function, agx now checks a dependent
argument in place and keeps planning the application, and an irrelevant
instance argument is resolved after the result as it is at the end of an
application. An absurd function whose domain mentions a metavariable waits
for the comparison with the expected type. Applications without an absurd
function argument are planned as before.

The check itself is unchanged: an absurd function whose domain is still
undecided after the result fails as before, and one whose domain is
inhabited is rejected. The head tests and a rejected fixture pin the
accepted and rejected forms, which agree with pinned Agda.
