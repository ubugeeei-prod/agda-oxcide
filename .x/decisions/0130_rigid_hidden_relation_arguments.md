# Preserve rigid parameters in relation arguments

A polymorphic operation can determine an omitted binary relation. Inserting
metavariables for the operation's hidden arguments first can obscure the
pattern that determines that relation. The standard library's Setoid
composition properties exhibit this constraint.

When a named operand is expected to take an argument of an unknown relation
applied to two distinct hidden variables, try comparing its whole type.
This retains the variables as rigid parameters. Keep ordinary implicit
insertion for other shapes and when the comparison cannot finish. In
particular, unary families may specialize an operand at an index determined
by a later argument, as in the standard library's indexed universes.

Trail only the cells written by the trial. Roll back attempted solutions,
new metavariables, and postponed equations on failure. Work spent on a
failed trial counts against the original budget. The colocated Agda model
proves reverse-order undo for cell writes. The executable cases exercise
successful inference, specialized operands, and solver rollback.

Rechecking all 2,919 pinned modules admitted five additional standard
library modules, including `Relation.Binary.Properties.Setoid`. Every
previously accepted module still checked. Several downstream modules now
reach later gaps in scope and type inference.
