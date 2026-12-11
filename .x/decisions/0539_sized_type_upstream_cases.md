# Check upstream sized type cases

The pinned corpus adds 40 accepted and 15 rejected cases for sized
types. The cases exercise comparisons with infinity, subtyping,
inference of bounded sizes, size-based termination, and the interaction
of sized types with safe imports.

Agda checks an axiom's sort before abstracting over its enclosing
module parameters. It rejects axioms in `SizeUniv` when that context
has parameters, including bounded sizes, aliases for a size type, and
functions whose codomain is a size. Compute and check that sort when
elaborating a postulate in a nonempty sized-types context.
`PostulatedSizeInModule.agda` used to be accepted by agx. The local
regression also checks that an ordinary type family, a defined size,
and a size postulate in a parameterless module remain valid.

`Issue2774.agda` reports only an unlocated `UnsolvedConstraints` error
in Agda 2.8.0. A rejection inventory row can now require an entire
sequence of unlocated errors, while agx still has to identify the
failing constraint at the expression.

`Issue1523d.agda` still exposes a missing check: introducing a lambda
at a bounded size domain requires evidence that the domain has a size
in the enclosing context. The counterexample needs this check even
though several size bounds occur in the context.
