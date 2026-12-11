# Instance search does not depend on the order of the table

Agda solves an instance goal with the one candidate that fits. When several
fit, it drops each candidate that an overlap rule lets a more specific
candidate beat, such as an `OVERLAPPING` instance with a more specific
type. It also treats candidates that are the same instance as one. Any
other remainder is an ambiguity error. The answer must not depend on the
order of the instance table, which follows declarations and imports. At
this commit `instances.ml` reports "ambiguous instances" as soon as a
second candidate fits, and a lane is adding the overlap rules.

Module `InstanceChoice` of
[`instances.agda`](../../agda-oxcide/semantics/elab/instances.agda) takes
three parameters: whether a candidate fits the goal, whether one candidate
beats another, and whether two candidates are the same. Sameness must be an
equivalence. A candidate survives when it fits and no fitting candidate
beats it. `search` answers none, the unique survivor up to sameness, or
ambiguous. The module proves:

- `search-unique`: a unique answer fits, is not beaten, and is the same as
  every other survivor.
- `search-none`: when the answer is none, no candidate survives.
- `search-ambiguous`: two survivors that are not the same give an
  ambiguity.
- `order-independent`: two tables with the same candidates, in any order
  and with any repetition, give agreeing answers: both none, both
  ambiguous, or the same candidate up to sameness.

`InstanceExamples` evaluates the rule. Two fitting candidates are
ambiguous. An overlapping candidate wins in either order, but does not
settle a third candidate it does not beat. One candidate reached twice is
unique, and a candidate that does not fit is ignored.

The model omits how fitting is decided, including unification,
postponement on unsolved metavariables, and nested instance goals. It also
omits the `INCOHERENT` pragma and the exact specificity test behind
`beats`. This is a specification proof about the model, not a proof about
`instances.ml`. A conformance test belongs with the overlap change.

agx rejected one form that pinned Agda 2.8.0 accepts. In a parameterized
module it could not infer the type of `none ≡ ambiguous` from the
constructors of a datatype declared in that module. The proof writes
`_≡_ {A = Result}`.
