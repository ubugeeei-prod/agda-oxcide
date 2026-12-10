# 0257 Solve constant result families for constructor arguments

`uncurry` can leave an unknown type family applied to a pair
constructor. Ordinary pattern unification requires a variable or a
supported projection in that position. A result such as `Nat` can be
described by a family constant in the pair.

After declaration settlement reaches a fixed point, try a constant
family for a fully applied constructor and a datatype result. Rename
the result using the preceding arguments and require every free
variable to stay in scope. Retry the pending equations and check the
solution against its type through the existing declaration obligations.
Leave generalizable variables and declarations still waiting for
their bodies to ordinary settlement.

The colocated witness checks `uncurry _+_` on a pair and its reduction
to the sum in Agda 2.8.0 and agx.

[Corpus and timing results](../bench/history/2026_12_11_constant_result_families/README.md)
