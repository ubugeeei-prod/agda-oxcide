# Expose the interval point of a recursive path to pruning

When comparing the families in the result type of congruence, the
proof argument can be a call to the very definition being checked.
The path application and the call both wait for that definition's
clauses. In this case use the bare interval variable to decide whether
the family can depend on the application. Ignore the call's own
arguments, which may disappear when the definition becomes available.
Leave blockers on metas and other definitions untouched.

This lets the ordinary delayed constructor check see the codomain
of the function passed to congruence. Nothing chooses a constructor
from the spelling or the argument type. Agda 2.8.0 and agx accept
the recursive Nat proof with an overloaded successor. Both reject
using the proof at the successor in place of the predecessor. The
failure reports differ, with agx finding the endpoint mismatch.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#recursive-path-congruence)
