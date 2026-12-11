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

## Orders, call matrices, and the closure

`Agda.Termination.Order` counts how many constructors an argument is below a
parameter, `Decr u k`, where a negative k is an increase and u says whether
the decrease may serve as evidence. Composition adds the depths and cuts
them to the cutoff, `--termination-depth` less one (default 0): below `-c`
is unknown and above `c + 1` is `c + 1`. The library `lib/size_change` now
keeps these orders in sixteen-bit cells and follows Agda's `.*.`, `maxO`,
`minO`, `notWorse`, and partial order on matrices. With a cutoff,
composition is not associative and `maxO` keeps the first of two orders
that tie, so the closure composes in Agda's order: each round of `complete`
composes every original call with every call found so far, the original
first, and a pair found for the first time is filled in the round after.

Agda keeps, for each pair of functions, only the least informative calls
(`Favorites`), and a call is idempotent when composing it with itself is not
worse. This is the wrong acceptance of seed 1. In
`f (suc zero) y = f y zero`, Agda does count `zero` below `suc zero`
(`-v term:30` reports `-1`); the call's square decreases, but it is more
informative than the call, so Agda drops it and the call itself, which is
idempotent in that sense, repeats without a decrease. The record of
decision 0573 guessed that Agda does not count the closed `zero` as
smaller; the trace shows that it does.

`compareTerm'`, `compareVar`, `compareConArgs`, and `subTerm` are followed
as written. A variable applied to arguments, or projected by an inductive
record's field, is the variable. A nullary constructor is not larger than
any pattern. A constructor above a pattern increases by its offset, zero for
a record with eta or one not declared inductive. A constructor matching the
pattern's constructor composes its arguments' orders. A literal of `ℕ` is
its constructor form. A variable is below a constructor pattern by the
supremum of its fields, usably. Every call matrix has Agda's guardedness
corner, unknown in an argument of a function or a variable, and a row for
each argument the call gives. Only calls inside the caller's component are
recorded.

Agda eta-expands every clause over the rest of its type before
extracting calls (`etaExpandClause`), so `f x = g x` at `ℕ → ℕ → ℕ` has a
second parameter that a call back from `g` can decrease. agx did this only
under sized types; it now does it for every clause that may make a call.
This accepts the standard library's `⊞-hom` in
`Tactic.RingSolver.Core.Polynomial.Homomorphism.Addition`, whose call to
`⊞-match-hom` passes the environment that the clause leaves implicit.

Corpus at `4565142d` with this change, against the run for the orders
above: 1,421 and 1,437 of 2,919 accepted. Twenty modules were gained,
among them `⊞-hom`'s module. Four agda-categories modules near the
corpus's 30-second bound timed out: `Category.Cocartesian`, its `Bundle`,
`Cocomplete.Finitely`, and `Theory.Lawvere`. Locally both builds accept
`Category.Cocartesian`, with 1.2% more retired instructions after, so
the extra columns cost a little time on wide records.

`--termination-depth=N` is accepted for N ≥ 1; feature case ch26 ex18 now
checks at depth 2, and ex19 still fails at depth 1.

`size_change.agda` now models these orders: composition is commutative with
unknown as zero, `le` is the identity within the cutoff, strict loops stay
strict and non-strict ones never become strict, counterexamples show that
composition is not associative and `best` not commutative, and the cell and
sparse-entry encodings read back what they store. The bit-level model of the
old two-bit packing is gone; the sixteen-bit packing is modelled with
multiplication, division, and remainder.

The sparse-entry proofs work with a symbolic radix and specialise the
round trips to 16 bits. This keeps the addition after a column split
neutral during elaboration. A concrete left operand of 65,536
otherwise expands into successors and exhausts agx's depth limit.
Both pinned Agda and agx check the parameterised proof.

## Evidence

Seed 1 after this change: agx accepts T189 and T715, which Agda rejects,
and rejects T555, T1053, and T1422, which Agda accepts (down from 64).

Corpus at `a2088b30` and at `bf894e39`, which adds the reduction and the
commits between them: 1,420 and 1,422 of 2,919 modules accepted, none
lost; `Categories.Theory.Lawvere` and its `Instance.Identity` were gained.
An earlier run reported for the reduction alone had not applied it, so it
is not evidence.

After the orders and the closure: seed 1 agrees with Agda on all 1,500
cases, and so do seeds 2, 3, and 4 (4,500 more cases, 1,354 accepted by
both). The owned cases ch26 ex29–ex38 record the rules above, each checked
against pinned Agda.

Corpus at `bf894e39`, before and after the orders and the closure: 1,422 and
1,421 of 2,919 modules accepted. The one not accepted after,
`Categories.Theory.Lawvere.Instance.Identity`, hit the corpus's 30-second
bound; both builds accept it locally in 33.6 and 33.5 seconds of CPU, with
0.4% more retired instructions after. Its parent `Categories.Theory.Lawvere`
stays accepted. A six-root standard-library batch is in
[the benchmark history](../bench/history/2026_12_12_termination_follows_agda/README.md).

Mutation testing at `4565142d` (`./x mutate` with the tests beside each
file): `size_change.ml` had 52 of 334 mutants surviving, 42 after a test
that checks every order operation against a restatement of Agda's
`Order`. The tests that follow target the rest that change a result:
sparse rows that need sorting or meet narrower middles, the cells of two
sparse matrices, a saturated depth at a larger cutoff, the dense-row
thresholds, and the composition budget, which `create` now takes. The
others are equivalent: saturation and search comparisons at values that
cannot differ, the capacity growth, and the default limits.
`termination.ml` had 293 of 710 surviving, 30 of them skipped ticks.
Those in the comparison that change a verdict now have tests (a successor
that is not a part of a deeper pattern, swapped record fields, the sparse
matrices of a wide telescope); `isSubTerm` is a Boolean, as Agda only asks
whether `subTerm` is not an increase. Most of the rest are in code this
record does not change: guardedness, INLINE unfolding, canonical
projections, and sized types.
