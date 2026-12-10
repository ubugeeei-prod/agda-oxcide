# 0286 Check a final dependent operand before functions

A local variable passed to a dependent eliminator can determine the
domains of the function operands written before it. For example, the
scrutinee of a sum eliminator determines whether its branches receive
functions with hidden arguments. The result type also depends on that
scrutinee, so the application planner needs its value.

When a preceding function is already waiting for its type, check the
final local variable against its domain and instantiate the result with
that value. Keep the variable in its original position in the checked
application. Then use the existing postponed-operand pass. Considering
only the final operand bounds this extra scan to once per application.

[Corpus and timing results](../bench/history/2026_12_11_final_dependent_operand/README.md)
