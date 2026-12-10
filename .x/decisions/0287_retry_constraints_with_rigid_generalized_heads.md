# 0287 Retry constraints with rigid generalized heads

During signature elaboration a generalizable relation is a metavariable.
Two applications of that relation may be equal after assigning the head
a constant function. Its argument equations therefore have to wait
while the head can still be assigned.

Once generalization chooses the relation as a universally quantified
argument, freeze it and compare the spines of its applications as for a
rigid variable. Retry postponed constraints at this point, before moving
any remaining metavariables into the generalized telescope. This can
recover constructor indices without guessing a solution for the relation.

[Corpus and timing results](../bench/history/2026_12_11_rigid_generalized_heads/README.md)
