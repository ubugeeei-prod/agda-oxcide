# 0291 Check alias parameters after module application

An unannotated parameter of a module alias can receive its type from an
argument passed to the target module. Apply the target in the alias's
telescope before finishing that telescope's type obligations. Check the
obligations before installing the alias in scope. An unused, untyped
parameter still fails the declaration check.

[Corpus and timing results](../bench/history/2026_12_11_inferred_alias_parameters/README.md)
