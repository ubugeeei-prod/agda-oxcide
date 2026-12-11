# 0290 Infer generalized module parameters

Elaborate a fully annotated module telescope with ordinary binders before
making its generalizable variables rigid. A parameter of type `Reflexive R`
can then unify the source and target types of `R`. Rebuild the context from
the generalized telescope so that declarations and module application see
the same parameters.

While inferring the telescope, reuse a level already mentioned directly
by an earlier parameter. A level used only in the type of a generalizable
variable stays specific to that variable. Telescopes with untyped binders,
patterns, or local declarations continue to use the existing binding path.

[Corpus and timing results](../bench/history/2026_12_11_generalized_module_parameters/README.md)
