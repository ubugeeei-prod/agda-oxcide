# Carry domain and quantity information through indexed splitting

## Domains

When sizes admit subtyping, a variable may inhabit a wider type than
its own. Orient the solution toward a variable whose type converts to
the equation domain. If neither endpoint qualifies, the split is stuck.
UnificationAndSubtyping exercises both valid orientations and a refusal.

Under `--without-K`, decompose a record index in its constructor
telescope. If equality of an earlier type field is blocked, a later
field at that type cannot establish a conflict. Issue2721 exercises
this for a dependent pair. A third, independent field of a known
datatype can still prove emptiness. Both reduced controls agree with
Agda 2.8.0.

## Quantity

The [first quantity check](0793_index_erasure.md) exposed two regressions
in [CI](https://github.com/ubugeeei-prod/agda-oxide/actions/runs/48970100105).
Issue6744 recovers a fresh erased field through a run-time constructor
pattern after unfolding a successor alias. Preserve that binding's
quantity when exposing the field in a clause. Limit this to the new
constructor fields reachable through relevant, non-erased positions of
saturated ordinary constructors. A postulated function and an erased
outer variable must still block the solution.

A rewrite in Haskell.Law.List also uses unresolved arguments. For a
run-time metavariable with an existing quantity obligation, check its
actual arguments now and retain the obligation for its solution.
Forcing all deferred declaration work before the rewrite accepted
Haskell.Law.List and Haskell.Law.Applicative. Agda 2.8.0 rejects both
with the manifest flags and `--double-check`. The previous
Haskell.Law.Applicative rejection snapshot matches byte for byte.
Agda fails earlier in Haskell.Law.Functor.Def, where agx currently
accepts the definition. [Fresh, separate runs](0795_settle_rewrite_arguments.md)
later established that the manifest flags alone accept both modules.

## Checks

All 216 selected successes and 388 selected failures passed locally.
The Agda 2.8.0 rejection oracle also passed all 388. For the final
seven cases of [the survey](0773_proof_rejection_oracle.md), reference,
cached, native and projection evaluation gave exit 1 and byte-identical
compact diagnostics per file. See the [CLI controls](../bench/README.md#index-domains-and-forcing).
