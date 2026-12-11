# 0514 Compare stuck calls as upstream does

Two applications of the same function that are stuck for good are equal
when their arguments are. agx compared every argument and compared
nothing while a call waited for a metavariable. Pinned Agda 2.8.0
differs in two ways. The upstream code is
`Agda.TypeChecking.Conversion` (`compareAtom`, `compareElims`,
`compareWithPol`), `Agda.TypeChecking.Polarity` (`computePolarity`,
`dependentPolarity`), and `Agda.TypeChecking.Generalize`
(`createGenValue`).

## Divergences and changes

1. Unused arguments. With `f zero m = zero` and `f (suc n) m = zero`,
   agx solved `?m := k` from `f n ?m = f n k`. Upstream polarity marks
   `f`'s second argument `Nonvariant`: no clause matches on it or
   mentions it, and no later used argument and no result type depends on
   it. `compareElims` skips such an argument, so `?m` stays unsolved and
   pinned Agda rejects the module. By the same rule, `f n x = f n y`
   holds for distinct variables `x` and `y`, which agx rejected.
   `Unify.nonvariant_arguments` derives the same set from the case tree.
   A split on a datatype other than an eta record, or on a literal, uses
   its argument. So does a variable that a body or a computed value
   mentions. Split fields inherit the argument they came from, and a
   copattern definition uses every argument. Arguments beyond a clause's
   patterns are used. The type check follows `dependentPolarity`, read
   from the right. The set is computed only when two stuck spines are
   not physically equal, and equal arguments are still compared, so
   erased evidence can still solve an irrelevant goal (0490). A
   comparison through the pure same-spine check would skip that and
   leaves `Data.Fin.Properties` 583:13 unsolved.
2. Frozen metavariables. A generalizable variable's metavariable is
   frozen while the signature is generalized. Upstream then solves it
   with a projection of the generalization record, so a constraint
   waiting on it is retried with a bound variable, on which the call is
   stuck for good. agx kept such a call blocked on the frozen
   metavariable and left `m + ?k = m + n` postponed. That rejected
   `t7 : ∀ {n} (xs : Vec A (m + n)) → take m xs ≡ take m xs`. The same
   pattern rejected about 20 standard library modules at
   `Data.Vec.Properties` 99:54. When two calls of the same function are
   both blocked, a frozen blocker now counts as stuck for good, so their
   arguments are compared. Every other equation still waits on the
   frozen metavariable. agx does not substitute it as upstream does, and
   treating it as fixed there turned a postponed comparison into a
   mismatch in an intermediate build (`Data.Fin.Relation.Unary.Top`
   46:27). Only generalization freezes metavariables.

## Evidence

`rejected/metas/nonvariant_argument` is rejected by pinned Agda 2.8.0
and agx. `solvable_metas` gains equal stuck calls that differ in an
unused argument, an implicit argument that a used argument determines,
and the generalized `take` case. Both checkers accept it. `unify.agda`
gains `NonvariantArguments` and `FrozenGeneralization`. Unit tests beside
the unifier cover the skipped argument and the frozen blocker.
`Data.Vec.Properties` now gets past 99:54 and stops at 925:22 on an
unrelated hidden argument pattern.

## Open questions

Upstream polarity also flows through the occurrence graph. A call that
passes an argument only to another function's unused position leaves it
unused upstream, but agx counts it as used and compares it. Size
polarity is not modeled.
