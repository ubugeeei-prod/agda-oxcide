# 0243 Overload pattern synonyms with the same shape

Keep the synonym candidates that are declared locally or opened from
modules under one spelling. Check their shape when the synonym is used,
as specified in the
[Agda 2.8.0 reference](https://agda.readthedocs.io/en/v2.8.0/language/pattern-synonyms.html#overloading).
Match parameters by position and visibility, then join the constructor
choices at corresponding positions of the expanded patterns. The existing
constructor checker selects a candidate at each position from its type.

A single candidate returns its existing pattern. The shape comparison
for several candidates counts against the work and depth budgets.
Executable cases cover declarations, two opened modules, alpha-renaming,
different shapes, and ambiguity in a nested constructor.

Agda 2.8.0 accepts two identical declarations with the same name. The
executable case now checks that their shared constructor still reduces.
The colocated Agda example checks overloads in patterns and terms.

[Corpus and timing results](../bench/history/2026_12_11_overloaded_synonyms/README.md)
