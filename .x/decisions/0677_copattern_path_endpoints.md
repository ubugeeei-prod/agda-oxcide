# Check a record path defined by copatterns

In a clause such as `line p i .fst = p i`, the interval pattern opens
the path family before the projection selects a field. Extend the field
functions by that interval variable and check them with the existing
copattern machinery. Restrict this form to a final path into an eta
record. A field of the record may itself be a path.

Check the assembled definition after the field clauses and the missing
field checks. Apply the compiled tree directly at each endpoint. Using
the path eliminator would immediately return the declared endpoint and
make the check vacuous. Compare the fields in order, instantiating the
constructor telescope for dependent fields and comparing a path-valued
field at a fresh interval variable. This generalizes the implementation
of decision 0569. Nested paths before a projection and records without
eta remain open.

Pinned Agda 2.8.0 and agx check a pair of natural numbers with a path as
its first component and reject a wrong second component. The native tests
also vary just the final endpoint. Cubical's `Foundations.Prelude` checks
all 104 definitions, including the singleton contraction at line 493.
Downstream conformance samples reach the transport equation in `Core.Glue`.
