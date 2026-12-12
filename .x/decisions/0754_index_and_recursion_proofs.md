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

## Descent at forced higher constructors

[0746](0746_forced_higher_constructors.md) hides a higher point when
reading a forced shape. `ForcedShape.path-blocks` in `elab/termination.agda`
proves that if the point equals its field, no natural-valued measure
can make the field strictly smaller. The equality is a hypothesis.

Model a single route through a forced shape, counting each ordinary
constructor as one step and allowing an arbitrary function on sizes at
a higher point. `sound` proves strict descent on every nonempty route
the model can follow. `outer-descent` retains the ordinary steps around
a point, while `protected` prevents crossing that point. The identity
function on sizes refutes the unrestricted higher step.

Agda 2.8.0 and agx check these results. Explicit splits, conversion,
the construction of forced shapes and call graph closure are separate
questions.

## Cubical sources of occurrence labels

For [0745](0745_cubical_positivity.md), `CubicalSources` in
`elab/positivity.agda` uses the existing occurrence semiring to study
one parameter at a time. `path-bad` shows that a violation in either
boundary of an unindexed path constructor or in its fields suffices for
a violation in their combined label, and conversely. Swapping the
boundaries preserves the label under any enclosing use.

`negative-indexed` characterizes use on the left of an arrow. A parameter
occurring in the ordinary fields already makes the use bad. When index
transport contributes generated fields, any occurrence in an index
domain also makes the use bad.

Agda 2.8.0 and agx check these laws on the supplied occurrence labels.
Collecting those labels from actual constructor syntax, preserving them
through imports and computing graph closure remain separate obligations.
