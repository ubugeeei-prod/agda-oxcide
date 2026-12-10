# 0212 Generalize variables in datatype index domains

Elaborate the part of a datatype signature after its written parameters
through signature generalization. Hidden arguments introduced there are
indices. A variable already bound in the parameter telescope remains a
parameter. For example, `data Witness (A : Set) : Vec A n → Set` has
parameter `A` and hidden index `n` before the vector index.

Keep the sort dependency check. Agda 2.8.0 rejects a declaration such as
`data Bad : Nat → Set ℓ` when the free `ℓ` becomes an index. The independent
Agda example uses the named hidden index and checks a recursive consumer.
Record sort generalization uses separate placement rules and remains open.

[Agda variable generalization](https://agda.readthedocs.io/en/v2.8.0/language/generalization-of-declared-variables.html#indexed-datatypes) · [Corpus and timing results](../bench/history/2026_12_11_generalized_datatype_indices/README.md)
