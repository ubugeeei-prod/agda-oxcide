# 0232 Infer a motive that returns one generalizable argument

The arguments of a metavariable can include a generalizable parameter
and a term outside the pattern fragment. If the expected result is that
same parameter, solve the fresh metavariable by projecting the parameter's
unique occurrence. Keep the older parameter free for signature
generalization and leave repeated occurrences to the existing solver.

The core test checks that the chosen argument is returned even when the
function is applied to a new value. The colocated Agda proof maps a sum
before a dependent eliminator whose two branches return the same
generalizable type. Both Agda 2.8.0 and `agx check` accept it.

[Corpus and timing results](../bench/history/2026_12_11_generalizable_argument_projection/README.md)
