# Bind instance arguments in definitions between fields

The record checker restricts helpers before a later field to simple
definitions. Its binder check handled ordinary and hidden variables.
Apply the same recursive check inside instance braces. The declaration
checker already preserves the argument visibility. Keep rejecting
constructor patterns in all three positions.

At `e25c8958` the two private helpers of Haskell.Prim.Enum stopped the
checker at 60:5. The native checker now accepts its 149 definitions.
Agda 2.8.0 also accepted the module with the pinned base library flags
and double checking. The reduced test uses both a named binder and
a wildcard, then calls both helpers in the type of a later proof field.
The [control workload](../bench/README.md#instance-binders-between-fields)
keeps the existing implicit visibility.

Haskell.Data.Ord now reaches a blocked split in Haskell.Prim.Traversable
at 68:7. Keep its rejection separate from the successful Enum check.
