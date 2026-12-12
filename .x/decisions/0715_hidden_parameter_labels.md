# Separate hidden parameter labels from local names

In `{A = X : Set}`, callers and clause patterns select A while the
rest of the telescope can refer to X. Reuse the existing named lambda
binder syntax. Bind X in the context and keep A on the core binder.
When reopening a datatype or record signature, skip omitted hidden
parameters until both label and visibility match. Preserve the
signature's binder for constructor applications, even when the local
parameter has another name.

Agda 2.8.0 and agx agree on labelled function types, modules,
constructors, selecting a second hidden parameter and omitting the
first. Both reject using the local name as an argument label, using
the label as a local variable or selecting an unknown parameter.
Chapters 5 and 11 each gain a positive case.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#hidden-parameter-labels)
