# Follow the selected field of a path through termination and evaluation

A projected interval application calls one field with an extra
interval argument. In the unguarded termination graph, look through
the path primitive to the function and follow the ordinary projection
chain. Visit the level, family and endpoints separately for calls.
Guarded groups keep their existing projection accounting.

Evaluation must follow the same structure. The initial termination
change alone accepted a call from the second field to the first but
evaluating it exhausted the depth budget by eagerly building both
fields. Use the existing copattern leaf for projected paths. Expose
the constructor for whole-record conversion only when the saturated
leaf belongs to a record with eta. Coinductive records lack eta.
Without this second change two pointwise equal paths did not compare.

Agda 2.8.0 and agx compute zero through the sibling field and agree
on whole-record equality. Both reject direct and mutual field cycles
at termination checking. Category.Base now reaches the inferred
inverse of a one-field projection at line 136.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#projected-path-calls)
