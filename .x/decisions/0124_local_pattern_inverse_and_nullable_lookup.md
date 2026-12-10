# Local pattern inverse and nullable lookup

Pattern inversion previously built a GC-managed association list and boxed
optional results. The inverse is temporary: only the renamed solution persists.
Use OxCaml's caller-region allocation for the inverse, local parameters for
every consumer, and explicit local binder extensions. Rename before installing
the resulting term, eliminating installation callbacks altogether. Keep
persistent terms global. The new interface publishes these
lifetime and portability contracts instead of relying on missing-interface
defaults.

Use `int or_null` for position lookup. The integer payload is non-null, so a
found position, including the repeated-argument marker, needs no wrapper.
Lookup, membership, and full-context recognition have compiler-checked strict
zero-allocation contracts. Constructor fields and level atoms use direct
recursive traversals because bundled global-callback list combinators cannot
capture the borrowed inverse. Preserve their original traversal order.

The colocated Agda development adds signed association-table semantics and
proves nullable/boxed result equivalence, first-match behavior, origin of
returned positions, and a linear visit bound per lookup. Existing full-context
recognition and projection-key theorems remain. Native tests cover signed
machine boundaries, repeated keys, constructors, levels, binders, frozen metas,
scope escape, occurs rejection, and 100,000 raw-pattern inversions without
per-operation GC allocation. These laws do not establish whole-solver
soundness, compiler/runtime correctness, or a source-to-proof refinement bridge.

Retain [all measurements](../bench/history/2026_12_10_local_inverse/README.md),
including exploratory samples distorted by host load and paired alternating
samples. Local scratch allocation is not zero total memory, and a lower GC
allocation count is not a measured peak-RSS reduction. General inversion remains
quadratic; its search algorithm is a separate optimization target.
