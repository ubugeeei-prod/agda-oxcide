# 0301 Check nested pattern lambdas after family inference

A pattern lambda can be inside the operand of a dependent composition.
The lambda needs the family at its argument type to be known before its
patterns can be split. Leave that operand pending while checking the
other operands and comparing the expected result.

Check a known final variable before trying to defer its dependent
function type. The variable can determine inputs for earlier operands.
When a delayed pattern lambda remains, retry any equations newly made
solvable by the result comparison before attempting its patterns.

[Corpus and timing results](../bench/history/2026_12_11_nested_pattern_lambdas/README.md)
