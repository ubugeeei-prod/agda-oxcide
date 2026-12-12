# Index equations and recursion under explicit evidence

## Fieldless indexed constructors

[0743](0743_indexed_injectivity.md) and [0748](0748_empty_linear_index_patterns.md)
distinguish a constructor certified at a closed index from one with
an unresolved index equation. A zero field count alone tells us neither.

`FixedEndpoint` in `elab/indices.agda` fixes an arbitrary parameter
`x : A`. Its only constructor `mark` has no fields and returns `Mark x`.
Encoding and decoding establish that `Mark y` carries exactly the
information of a path from `x` to `y`. The two round trips on paths
prove an equivalence between the following obligations.

* Every proof of `mark ≡ mark` is reflexivity.
* Every proof of `refl ≡ refl` at `x ≡ x` is reflexivity.

The second is the [0742](0742_health_index_injectivity.md) counterexample's
goal. Neither implication assumes K. `ClosedEndpoint` checks that matching
does discharge the first obligation at natural zero and derives the
second there. Agda 2.8.0 and agx check both directions and the closed
example. This identifies the remaining obligation for this family. A
general proof of the index solver's reconstruction remains open.

## Bounded emptiness search

Model the left-to-right field search in [0749](0749_health_record_emptiness.md)
with an empty datatype, a fieldless record and records of two independent
fields. `RecordSearch.sound` supplies a refutation for an empty type, a
value for an inhabited type or a path beyond the budget for exhaustion.
An empty first field can end a search before a deep second field.
`monotone` shows that a larger depth budget preserves every conclusive
result. `boundary` derives all three outcomes at an arbitrary depth
including the implementation's limit of 32.

Agda 2.8.0 and agx check these statements. Dependent fields and index
refinement remain outside this search model.
