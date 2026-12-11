# Compare partial applications of a function by eta

agx compared two partial applications of the same function, such as
`Agree ?c` and `Agree c` for `Agree : Branch A → Branch A → Set`, argument
by argument and solved `?c := c`. A partial application has a function
type, and upstream's `compareTerm'` compares terms of a function type by
eta (`equalFun`): it applies both sides to a fresh variable and compares
the results, which unfold. It never compares the arguments of a
function that can still reduce.

`unify.ml` now does the same when both sides are the same function
awaiting arguments and their arguments are not already equal. Datatypes,
postulates, and the erased placeholder keep the argument comparison,
since they do not reduce.

## Evidence

The proof lane's `LookupAgree.agda` and the smaller owned fixture
`rejected/metas/partial_application_spine.agda` need the implicit `c` of
a recursive call from `Every (Agree ?c) bs = Every (Agree c) bs`. After
eta, `Agree ?c b` unfolds to `F ?c ≡ F b`, and `F` has two clauses with
unknown heads, so `F ?c = F c` waits and `c` stays unsolved. Pinned Agda
2.8.0 rejects both with `UnsolvedConstraints` for that equation and
`UnsolvedMetaVariables` at the same position as agx. agx accepted both
before this change.
