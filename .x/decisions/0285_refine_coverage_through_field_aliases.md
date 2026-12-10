# 0285 Refine coverage through field aliases

Coverage can use a constructor pattern from a discarded clause to refine
the types in a missing branch. Decomposing a known constructor can give
its fields aliases in the context. When such an alias names a bare bound
variable, record the original variable as the position to split.

For divisibility by a zero factor, the recovered equality field forces
the product index to zero. The erased nonzero premise then has an empty
type. A branch whose premises remain inhabited still requires a clause.
The existing bounded coverage search and index checks justify both
decisions.

[Corpus and timing results](../bench/history/2026_12_11_aliased_coverage_fields/README.md)
