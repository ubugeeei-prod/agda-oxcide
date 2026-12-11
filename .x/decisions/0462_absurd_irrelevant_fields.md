# Absurd patterns on irrelevant constructor fields

`Data.Nat.Primality` matches `1-rough (hasNonTrivialDivisor {{()}} z<s _)`.
The instance field `.{{nontrivial}} : NonTrivial divisor` is irrelevant,
and the split on `z<s` fixes `divisor` to 0, so its type is empty. agx
defines an irrelevant constructor field as the erased value instead of
binding a variable, so the absurd pattern found no variable and reported
"cannot match on _".

An absurd pattern at such a field is now accepted when its type is empty,
by the same emptiness check as an absurd pattern on a variable, which looks
through records with eta. The clause compiles to an unreachable leaf. The
check waits for later splits in the clause, as an absurd pattern on a
variable does, because a later constructor pattern can fix the field's
type. When it never becomes empty the clause is rejected as not absurd.

A case that no clause covers is also complete when one of its irrelevant
fields has an empty type. `2-rough` relies on this for the case where the
divisor is 0. Pinned Agda 2.8.0 checks every type in the context for
emptiness before reporting a missing case, irrelevant ones included.

Probes against pinned Agda agree: the absurd field and the uncovered empty
case are accepted, and an absurd pattern at `NonZero 1` and a gap at an
inhabited field are rejected with [ShouldBeEmpty] and [CoverageIssue]. The
clause tests and two rejected fixtures pin these.
