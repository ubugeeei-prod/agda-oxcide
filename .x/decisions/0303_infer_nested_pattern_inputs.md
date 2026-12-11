# 0303 Infer nested pattern inputs

An expected result can identify the input to a finite family through a map.
Follow nested applications blocked on the same metavariable and substitute
for equivalent occurrences when testing each nullary constructor. Keep the
existing limit of sixteen inhabitants and use the checker's step and depth
budgets. Assign an input only when a single outcome fits and the others are
ruled out.

When a rigid datatype must be independent of a variable, traverse its rigid
datatype arguments and lambdas. Include variables bound by those lambdas in
the permitted scope. Leave unrecognized applications alone because reduction
may discard their arguments.

Allow the result of a let expression to constrain the implicit parameters
of a pattern binding. The enclosing declaration still checks every pending
obligation, including bindings its body never uses.

[Source checks, corpus and timing results](../bench/history/2026_12_11_nested_pattern_inputs/README.md)
