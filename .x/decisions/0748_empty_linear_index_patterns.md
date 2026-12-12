# Distinguish a closed constructor pattern from missing evidence

[CI for e26523fd](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48956912102)
caught a regression at Disjoint-irrefl′ in the standard library. Its
sublist witness occurs twice. The first equation determines the witness
to be the empty sublist. The second needs injectivity at two empty lists.
Reconstructing the original telescope alone misses the shared solution.

Record the linear field mask as an option. A present empty mask certifies
a constructor with no fields and closed constructor indices. Natural
literals stand for constructor trees. An indexed constructor nested in a
pattern needs its own certificate, and a higher constructor cannot supply
one. A fixed parameter such as the endpoint of refl still needs the
[dependent check](0743_indexed_injectivity.md).

The reduced shared-witness case passes. Data.List.Relation.Binary.Sublist.DecPropositional
checks all 60 definitions again. The earlier indexed-equality counterexamples
remain rejected. The [control](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#empty-linear-index-patterns)
checks the same 2,099 definitions. General proof-relevant unification remains open.
