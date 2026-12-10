# 0101: An equation with a repeated variable restricts the metavariable

## Decision

`?m x … x … = t` where `t` mentions the repeated `x` is still postponed, but
first the metavariable is restricted: if some argument is a variable that
`t` does not mention, `?m` is replaced by a metavariable that takes only the
arguments whose variables `t` mentions. This is done only when every
argument is a variable and one is repeated.

## Rationale

`icong = cong _` in `Relation.Binary.PropositionalEquality.Core`, where
`icong : ∀ {f : A → B} {x y} → x ≡ y → f x ≡ f y`, gives the two equations
`?g f x y x = f x` and `?g f x y y = f y`. Decision 0091 solves neither: each
repeats a variable its right side mentions. Upstream prunes in exactly this
case: the first equation drops `y`, and the second is then
`?n f x y = f y`, a pattern, whose solution satisfies both.

Restricting loses solutions that use a dropped argument off the diagonal,
as upstream's pruning does. It never adds one: every solution of the
restricted metavariable is a solution of the original. Upstream keeps an
argument that a kept argument's type depends on; the kernel's metavariables
carry no types, so more may be dropped here than there. That can only make
a later equation fail here that succeeds there.

## Evidence

A named case in `unify_test`: the two equations above, the restricted
metavariable in between, and a repetition with nothing to drop. A named
case in `expression_test` checks `icong` with and without the variables
bound on the left, and one equation alone, which stays unsolved. Upstream
Agda 2.8.0 agrees on the three sources, and reports the last as an unsolved
constraint.

`unify.agda` proves that the solution found satisfies both equations, and
that the first alone does not determine it.
