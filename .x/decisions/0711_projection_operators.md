# Read a projection operator as a copattern

The operator token in `select n ∙ m` names only a part of `_∙_`.
Use the resolved operator name to look up fields, respecting local
shadowing. When the name denotes fields, parse its first operand as
the record being defined, then apply the remaining arguments to the
projection. Keep the candidates until the usual record check can
choose among overloaded projections.

Agda 2.8.0 and agx both choose the natural number field when a
Boolean field shares its name. Both reject a Boolean body. The
pinned Graph.Base check covers projected path clauses as well.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#projection-operators)
