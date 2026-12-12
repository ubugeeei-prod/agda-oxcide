# Generalize dependencies in a variable's own scope

In `variable v : V _ _` the open parameters of V can become implicit
arguments of a declaration that mentions v. Use the existing checks for
typed dependencies of a solved variable. Inspect the variable's type
while its obligations are separate from the surrounding signature.
Register the dependencies before v, so that an independent variable
mentioned later cannot move ahead of them. Solved parameters disappear
from the telescope as usual.

Agda 2.8.0 and agx agree on 24 probes (12 accepted, 12 rejected).
The tests exercise argument order, specialization, omitted parameters,
unrelated unresolved underscores and interaction goals. Hierarchical
names are not valid named arguments. Display names for inherited metas
still use numeric suffixes in agx.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#unnamed-variable-dependencies)
