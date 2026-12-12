# Evaluate point branches to check path matches

Extend the direct split from 0695 to a path ending in a point
constructor from the same datatype. Compile in constructor order.
For the endpoint comparison, evaluate the earlier branch with the
constructor substituted for the scrutinee and with its actual fields.
The function under construction stays unavailable for unfolding.
Refuse an unavailable branch or a field count mismatch. Recursive
variable endpoints keep their neutral call.

Agda 2.8.0 and agx both compute the interior rule of a join recursor
and reject returning the left value at the right endpoint. Both
report a missing path clause when matching only the base of a circle.
The pinned Pointed.Base now checks 50 definitions, including the
isomorphism with Pointer. This covers direct pattern matching only.
Composition on arbitrary higher inductive types is still open.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#path-matches-at-point-constructors)
