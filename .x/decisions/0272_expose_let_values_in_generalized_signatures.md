# 0272 Expose let values in generalized signatures

A lifted let value can refer to the metavariables for generalizable
variables. When its reference stays opaque to generalization, opening the
checked signature still refers to the expression's frozen metavariables
instead of the new implicit arguments.

Use the existing facility for captured references in applied modules to
expose local values while elaborating the signature. Register an
expression-bodied let only when generalization has captured variables.
Give record destructuring projections the same treatment. Each reference
is quoted over its use-site context before generalization abstracts the
captured metavariables.

The colocated examples cover inferred and annotated lets and record
destructuring. Clause-based local functions with unconsumed patterns
require further work to expose their captured arguments.

[Corpus and timing results](../bench/history/2026_12_11_captured_let_values/README.md)
