# Check path endpoints that use earlier point constructors

Extend 0681 to a path between points of the unindexed datatype under
definition. In full cubical mode put each checked constructor in the
local overload set for the signatures that follow it. Publish the
ordinary bindings after positivity, as before. Require an endpoint
to be a field variable or a saturated constructor of this datatype.
Check the family at a fresh interval variable and check the parameter
spine, including for a point that takes arguments. The new constructor
does not enter its own scope.

Agda 2.8.0 and agx accept the circle and both endpoints of an edge
from a parameterized point to a constant point. Both reject swapping
the points in the left endpoint proof. Three pinned HIT base modules
now pass. Chapter 45 reaches the square of the torus. Higher paths
and elimination with boundary checking remain open. Ordinary splits
and absurdity still refuse these datatypes.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#earlier-points-in-path-endpoints)
