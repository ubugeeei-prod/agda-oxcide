# Checked HIR dump

`Hir_dump.render` takes a successful `Check.t` and emits `agx-ir hir v1`.
The renderer reads the checked arena without evaluating terms or changing
its step budget. The output is a versioned inspection format.

Definitions appear in elaboration order. This includes dependencies as the
checker first loads them, private and generated definitions, datatype
constructors, and record projections. The five intrinsic prelude entries
appear by name in references. The source header reports the input byte
length and the checker’s source-owned declaration count. The current arena
stores no per-definition source span or access modifier.

References use qualified names. A suffix such as `#2` distinguishes
definitions with the same name by occurrence in declaration order. Variables
use de Bruijn indices, case splits use the checker’s slot and branch order,
and metavariables receive ordinals on their first encounter. The meta section
shows recorded solutions and their token indices in the elaborator input.
Closure environments and elimination spines appear in their stored order.
Printable Unicode is preserved, and controls and invalid bytes are escaped.

The dump is bounded by output bytes, visited nodes, and nesting depth. A
limit failure returns a reason without a partial dump. The colocated Agda
model covers ordered, bounded emission. The native snapshot covers the
concrete textual representation of a checked module.
