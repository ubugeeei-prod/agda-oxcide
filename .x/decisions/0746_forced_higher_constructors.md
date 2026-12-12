# Exclude dotted higher constructors from structural descent

The pinned Agda negatives Issue4606 and Issue7346 derive a contradiction
when a constructor forced by an index counts as a structural decrease.
A path can identify the point constructor with its field. Hide such
constructors while reading forced shapes in the termination checker.
Ordinary enclosing patterns, explicit splits, and inverse construction
still have access to their own evidence.

Agda 2.8.0 and agx reject both examples for termination. All 287 pinned
negative cases passed both checks. The native regression also accepts
descent on a separate natural argument. See the [Cubical control](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#dotted-higher-constructors).
The check conservatively hides a forced higher point even when no path
directly identifies that point with a field.
