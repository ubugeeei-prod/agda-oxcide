# 0298 Infer arguments in relatedness proofs

A clause can determine a missing universe level after matching an
unrelated constructor. Preserve the original argument positions when
renaming a maximum of bare level variables and constants. A nullary
constructor contributes a position without a variable. Every clause
still checks against the shared inferred signature.

A blocked type family can also determine its input when the input is a
finite enumeration. Try up to 16 nullary constructors of the checked
type in rollback probes. Commit a candidate when it fits and every
other candidate has a definite mismatch. Leave ambiguous and suspended
comparisons unresolved.

Within local declarations whose checks are deferred until the body,
allow the body to constrain applied module arguments through their opened
members. The enclosing declaration still requires all of the arguments
to be solved. A top-level module application retains its declaration
boundary.

[Corpus and timing results](../bench/history/2026_12_11_relatedness_arguments/README.md)
