# Connect datatype syntax to checked semantics

Surface declarations now distinguish function definitions and datatypes in
source order. Datatype and constructor views retain the original token owner;
comments and layout stay in the lossless tree. Empty datatypes stop at the next
top-level declaration. The initial source grammar supports aligned constructor
blocks, not parameterized/indexed families or explicit-brace blocks.

Elaboration reserves names canonically, rejects collisions, validates the sort
(including a checked universe alias), and lowers constructor annotations into
the atomic datatype declaration API. Constructor errors carry their ordinal back
to the corresponding source annotation. Forward and recursive unchecked globals
remain unavailable. No datatype declaration is silently skipped by a workflow.

LSP outlines include datatype and constructor symbols from these same views and
bound the flattened result count. The owned natural-number fixture exercises
datatype formation, constructor application, a dependent identity function, and
previously checked globals through the native CLI without a developer PATH.
The pinned upstream oracle independently checks that source. Tests also cover
negative occurrences, universe overflow, duplicate names, layout, empty types,
and exact constructor error locations.

Colocated source-origin and constructor correspondence laws are mathematical
models; native parsing/elaboration refinement remains open. Constructor pattern
compilation, imports, parameters, indices, and general termination checking are
the next compatibility layers.
