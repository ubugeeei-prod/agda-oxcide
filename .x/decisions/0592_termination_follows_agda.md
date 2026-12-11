# Termination follows Agda 2.8.0's checker

The termination differential of decision 0573 found 66 disagreements with
pinned Agda 2.8.0 among 1,500 generated call graphs from seed 1. This
record follows `Agda.Termination.TermCheck` and its neighbours in the
Agda 2.8.0 source and records what agx now does the same way.

## Reduce away calls that select a non-recursive clause

Agda's `tryReduceNonRecursiveClause` runs before a call to a function of
the component is compared. It matches the arguments against the callee's
clauses and, when the first clause that matches mentions no function of the
component (its `clauseRecursive` flag from `Agda.Termination.RecCheck`),
replaces the call by that clause's right side. The call disappears. A
call inside an argument remains only where the right side uses the
argument, and arguments beyond the clause's patterns stay applied. Running
pinned Agda with `-v term.reduce:30` shows that 61 of the 64 wrong
rejections of seed 1 are such reductions, for example
`f0 x zero = f0 zero (suc x); f0 x (suc y) = y`, where `f0 zero (suc x)`
reduces to `x`.

agx now does the same at each call site. It walks the callee's case tree
with the arguments; a leaf whose right side, and the local definitions on
its path, mention no function of the component is a non-recursive clause.
A split on a stuck argument, a missing argument, an absurd leaf, or a
copattern stops the reduction, as Agda's `DontKnow` and `MissingClauses`
do. A local definition on the leaf's path uses an argument only where the
right side uses the definition.

To match an argument, Agda reduces it with the clauses of confirmed
functions only (`UnconfirmedReductions` is removed): none of the
component, and those of the components it calls once they have passed.
In `f0 zero = f1 (f1 zero zero) zero` the inner call reduces away, but
the outer call's argument still mentions the unconfirmed `f1`, so it
selects no clause, and Agda rejects the group. agx therefore computes
the components of a group (Tarjan's algorithm over the group functions
that a function's type and clauses mention), checks them in Agda's order,
each after those it calls, and evaluates an argument with the case trees of
confirmed components only. A component without a call inside is confirmed
at once.

Pinned Agda accepts each of these, and agx now does too:
`f (suc (suc n)) = f 0`, `f (suc (suc n)) = f (suc zero)`,
`g true = g false`, `g (x ∷ xs) = g []`, and `f 3 = f 5` with `f _ = 0`.
Both reject `f (suc (suc (suc n))) = f 3` and `g (x ∷ xs) = g (0 ∷ [])`,
whose arguments select the recursive clause. The stdlib module
`Data.Rational.Unnormalised.Properties` line 1157,
`*-inverseˡ (mkℚᵘ -[1+ n ] d) = *-inverseˡ (mkℚᵘ +[1+ n ] d)`, now
checks: the call selects the non-recursive `+[1+ n ]` clause.

`termination.agda` gains a specification example: the function defined
by well-founded recursion without the reduced call satisfies the clause
that contains it. It is not a proof that `termination.ml` reduces only
such calls.

A clause mentions a function when its right side does, reading solved
metavariables and the terms that instance search found, with the group's
own case trees removed so that reading them never unfolds a recursive
definition.

## Evidence

Seed 1 after this change: agx accepts T189 and T715, which Agda rejects,
and rejects T555, T1053, and T1422, which Agda accepts (down from 64).

Corpus at `a2088b30`, before and after: 1,420 and 1,422 of 2,919 modules
accepted, none lost; `Categories.Theory.Lawvere` and its
`Instance.Identity` were gained.
