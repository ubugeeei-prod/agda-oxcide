# Specialize constructor splits that return a variable

Offer `agx check --eval-mode projection` for an applied definition whose
checked case tree binds arguments, splits once, and returns a variable in
the selected arm. A plan resolves the split slot and the result variable to
positions in the original call arguments or in the constructor's stored
fields. It follows variable aliases on either side of the split. Each arm
records its own arity and result. Direct selection avoids constructing the
branch environment and walking it again for the leaf.

The evaluator admits a saturated arm with a concrete constructor of the
expected datatype, ordinal and field count. The builtin Nat literal view can
supply a predecessor. Opaque calls, active constructor rewrites, open heads,
computed bindings and unsupported arms follow the ordinary reducer. The
specialized path preserves eager operand evaluation, the call-depth check and
the body fuel charge. A single evaluator owns 256 cache slots keyed by
definition id and checked tree identity. Slots also remember failed matches.
Each plan examines at most 32 arms with at most 32 environment entries per
path. Forks and serialized import snapshots start with empty caches.

The safe Agda model proves that a symbolic variable lookup agrees with a
lookup in the materialized environment. Implementation tests compare results,
successful and rejected checks, remaining fuel, resource exhaustion, rewrite
registration and deferred reduction against the reference evaluator.
Refinement of the complete evaluator remains open.

The checker's default remains `reference`. Direct selection saved 120 bytes
per application in the alternating two-field example. In the standard
library's `Data.Nat.Properties`, 1,086 completed projections saved only
82,312 bytes across the full check and did not reduce elapsed time. Keep the
experiment available for measuring broader case-tree shapes and their share
of checking work. [Measurements](../bench/history/2026_12_12_case_projection/README.md)
