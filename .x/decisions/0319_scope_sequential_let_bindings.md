# 0319 Scope sequential let bindings

Make each completed let binding visible to the next binding in the same
declaration run. The right-hand side of a binding still sees the context
before its own names enter scope. Hide the old spellings from lookup and
keep the slots and values needed by existing references.

Process the names added by just the completed group. A group without a
following clause can leave hiding to its caller. The same continuation
rule covers record patterns and inferred local definitions.

The native regression checks both forms and rejects the former reading
of the shadowed variable. Agda 2.8.0 agrees on the positive and negative
sources. The pinned standard library's
`Data.List.Relation.Unary.Any.Properties` progresses from the congruence
proof at line 254 to an unsolved implicit argument at line 485.

The [compatibility replay and performance samples](../bench/history/2026_12_11_sequential_let_shadowing/README.md)
record which roots reach the next diagnostic and the cost on accepted controls.
