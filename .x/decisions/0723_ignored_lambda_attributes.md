# Report ignored quantities on lambdas

The parser can tell which attributes were ignored. Keep their source
tokens in declaration order so that elaboration can apply the module's
warning policy. For a lambda with clauses, keep the first quantity and
warn once at the first redundant attribute. On an explicit absurd
lambda, warn for each attribute and retain the ordinary absurdity check.
All written quantities still require the erasure option.

These cases agree with Agda 2.8.0, including a repeated quantity in a
run-time context that must still fail. A quantity before empty hidden
braces remains refused. Agda rejected that probe after hidden argument
insertion. Warning promotion for attributes elsewhere is still partial.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#ignored-lambda-attributes)
