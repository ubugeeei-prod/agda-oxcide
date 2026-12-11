# 0513 Irrelevant arguments of metavariables

0488 left the relevance of arguments out of pruning and inversion. agx
represents an irrelevant argument as an application of the erased
head, sometimes carrying its checked evidence (0253). Both pruning and
inversion looked through that head as if it were an ordinary postulate
application. The upstream code is `Agda.TypeChecking.MetaVars`
(`inverseSubst'`, `isVarOrIrrelevant`) and
`Agda.TypeChecking.MetaVars.Occurs` (`hasBadRigid`,
`rigidVarsNotContainedIn`, the `AnyRigid (Arg a)` instance), read at
the pinned `v2.8.0` fixture.

## Divergences and changes

1. Rigid variables inside irrelevant arguments. With
   `P : .(n : Nat) → Set`, the equation `?F x n (P x) = Nat` pruned the
   argument `P x`, because `x` is absent from `Nat` and occurred under
   the postulate `P`. Upstream's `rigidVarsNotContainedIn` never counts
   the variables of an irrelevant argument, since any other value may
   replace it. It keeps `P x`, prunes only `x` and `n`, and reports
   `_F (P _)` as unsolved. agx accepted the module: a wrong acceptance.
   The search for definitely rigid variables now stops at the erased
   head.
2. Inverting an irrelevant argument. Upstream `isVarOrIrrelevant` drops
   an irrelevant argument that is not a variable. It also keeps an
   irrelevant variable for irrelevant uses in the solution. agx gave up
   on the whole spine, which rejected
   `apply-irrelevant {x = suc y} q` with
   `apply-irrelevant : {F : .Nat → Set} {x : Nat} → F x → Nat`.
   `Rename.invert_spine` now gives the erased argument a parameter that
   no variable maps to. A variable bound only by such an argument is
   still out of scope for the solution. Upstream would solve such a
   case when every use is irrelevant, so agx rejects more but never
   less. Pruning still stops at a top-level erased argument. Upstream
   applies `hasBadRigid` to its contents, and agx cannot always see them
   because a value is erased when its type does not need it. Stopping
   prunes nothing upstream would keep.

Probes against pinned Agda 2.8.0 agree with agx after the change. These
include a relevant `Q x` that is pruned, an irrelevant variable that is
also a relevant argument, and an irrelevant `suc y`. They also include
an irrelevant-only variable used relevantly in the result, which both
reject. One probe still differs: an irrelevant-only variable used
irrelevantly in the result. Agda solves it and agx leaves it unsolved.

## Evidence

`rejected/metas/` gains `irrelevant_rigid_argument` (item 1) and
`irrelevant_binding` (the irrelevant-only variable). `solvable_metas`
gains the relevant pruning and both inversion cases. `unify.agda` gains
the corresponding `IrrelevantArguments` examples, checked by pinned
Agda 2.8.0. Unit tests beside the unifier pin both rules.

## Open questions

Implicit irrelevant arguments are inserted as the evidence-free erased
value, not as metavariables. Pinned Agda reports `g = f` with
`f : .{n : Nat} → Nat` as an unsolved metavariable, and agx accepts it.
That is outside unification and is reported separately.
