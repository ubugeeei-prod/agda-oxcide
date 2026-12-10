# 0245 Resolve clause-local instance definitions

Accept an inline `where instance` header whose declarations begin on the
following line. The inner declarations set their own indentation, even
when the header places the instance keyword farther to the right.

Register checked instances with direct datatype or record results in the
local scope. The reference applies the context slots that the definition
captured. Instance search compares the resulting type with the goal and
the lexical name with the active binding. Local registration expires with
the block and does not enter the import interface.

The executable cases check a witness that captures a clause argument,
an inapplicable local candidate, scope exit, and the following declaration's
layout. Agda 2.8.0 and agx both check the colocated example.

[Corpus and timing results](../bench/history/2026_12_11_scoped_instances/README.md)
