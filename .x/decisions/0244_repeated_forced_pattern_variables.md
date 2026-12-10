# 0244 Allow the same variable at two forced pattern slots

Two occurrences of a pattern name can designate different slots that
constructor indices have both refined to the same plain variable. Accept
that case after refinement, when both slots already contain the same
rigid level with no eliminations. The comparison does not solve an
equation or compare unrelated terms. Repeated names for independent
arguments remain errors.

The lookup of the rigid level borrows the environment and has a checked
zero-allocation contract. Unrelated variables still use the existing
allocation-free name pass.

The executable cases check the refined reduction and rejection of
independent repeated arguments. The colocated witness checks against Agda
2.8.0 and agx with `--without-K`.

[Corpus and timing results](../bench/history/2026_12_11_repeated_forced_patterns/README.md)
