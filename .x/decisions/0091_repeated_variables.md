# 0091: A variable given twice to a metavariable

## Decision

`?m x x = t` is solved when `t` does not mention `x`: the solution takes both
arguments and ignores them. When `t` mentions `x` the equation is postponed
as before.

## Rationale

A metavariable is applied to every variable in scope, so one made under a
binder and then applied to a variable that is already in scope has that
variable twice: the family `B` of `_$ a` in `¬b ∘ (_$ a)` is `?B … a … a`.
Which position a solution would mean cannot be told, and the two choices
give different functions, so a solution that needs the variable is not
unique. One that does not need it is the same either way. Upstream checks
linearity only for the variables that occur in the solution, which is this
rule.

## Evidence

A named case in `unify_test`: a solution through another argument, a constant
solution, and an equation that needs the repeated variable, which stays
postponed. A named case in `expression_test` checks `¬b ∘ (_$ a)` and a
family that must mention the variable. Upstream Agda 2.8.0 accepts and
rejects the same sources.

`unify.agda` proves that a function ignoring both arguments satisfies the
equation, and that two different functions satisfy `?m x x = x`.
