# Preserve the scope of a delayed operator section

`Data.List.Relation.Unary.All.Properties` uses `cong (_∷ _)` as a function
from one equality to another. With a dependent result, application planning
compares the expected function type using a typed placeholder for the
section. Comparing the endpoints can narrow that placeholder before the
checker sees the section. The wildcard in the checked section still carries
its original context, so it can no longer be linked to the narrowed
placeholder.

Preserve the scope of a section placeholder for the remaining planning and
checking of its application. Ordinary assignments and postponed equations
still use the same conversion rules. Once the section is checked, link its
actual term by conversion and let the existing retry pass solve its
wildcard. The scope guard belongs to the current checker and unwinds on
return or failure. Its membership scan shares the conversion work budget.
It adds no fields to individual metavariables.

The safe Agda example proves that the partially applied congruence agrees
with the corresponding explicit function. The executable tests also check
scope restoration after a failed conversion and retain the rejection of a
section whose unspecified tail is constrained only at two literal inputs.
Pinned Agda 2.8.0 leaves those literal constraints unsolved as well.

[Fixture replay and accepted controls](../bench/history/2026_12_11_operator_section_scope/README.md)
