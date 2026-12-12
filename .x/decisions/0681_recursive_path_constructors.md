# Admit recursive paths with checked parameter spines

The pinned Cubical propositional truncation declares a path between two
fields of its own type. In full cubical mode, allow this shape for
unindexed datatypes. Open the family at a fresh point and check the
same datatype head and parameters as for a point constructor. Retain
the path as the result type, so the usual path application computes
its endpoints. Kernel rechecking recovers the omitted parameters from
the expected path family. Field types remain subject to positivity
and universe checks.

Ordinary case splitting cannot verify the extra boundary equations.
Remember these datatypes across import snapshots and exclude them from
both split and emptiness reasoning. Chapter 45 example 20 now stops at
the eliminator. Earlier constructors in endpoints, higher paths,
indexed families and erased mode remain open.

A consumer of Data.Sigma.Base also exercises projected neutral paths.
After the six path arguments, eliminations may include projections and
applications of projected functions. Preserve their order on unfolding
and keep neutral projections stuck under application. A projected type
does not inherit the universe of the unprojected line.

Agda 2.8.0 and agx agree on the recursive constructor, its left endpoint,
a negative occurrence in its telescope, and a projected Boolean that
cannot equal true for every path. Native tests also cover mismatched
parameters, missing branches and an attempted absurd clause.
[Corpus and control timings](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#recursive-path-constructors-and-projected-paths)
