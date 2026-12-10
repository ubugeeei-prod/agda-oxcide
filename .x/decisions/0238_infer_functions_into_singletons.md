# 0238 Infer functions into singleton records

A function into an eta singleton is itself unique. When solving an
implicit argument with a function type, use the singleton test before
synthesizing its lambda. Introduce the unique record constructor for each
singleton field and carry irrelevant fields with the existing erased term.
Open dependent codomains and field types under fresh variables, just as
in the singleton test.

Keep generalizable arguments intact. A non-singleton result leaves the
metavariable available to ordinary unification, and an explicit editor
goal keeps its existing handling.

The colocated Agda file and executable tests check that an omitted
function can be used in a reduction proof. The executable tests also
exercise a non-singleton result and an explicit unresolved goal.

[Corpus and timing results](../bench/history/2026_12_11_singleton_functions/README.md)
