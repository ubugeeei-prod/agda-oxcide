# Validate rewrite pragmas on builtin naturals

Agda 2.8.0’s default fast reducer handles builtin zero and successor
before the general constructor rewrite path. A symbolic successor can
be the head of a checked rule. The rule is registered but the fast
reducer still compares that successor by the normal natural rules.
Closed constructor chains such as `suc zero` compact to numerals before
head classification, so their pragmas warn that the left side has no
definition or constructor head. The slow reducer behaves differently
and agx already refuses `--no-fast-reduce`.

Apply the normal head, reduction, pattern, duplicate, and variable
checks to symbolic natural successor rules. Keep builtin natural
values on the fast reduction path. The safe model shows that the
closed-literal classifier agrees with compacting numeral and
constructor syntax in its fragment.

The seeded suite now compares the earlier 90 constructor refusals
directly with the pinned Agda outcomes, including warning categories.
Two further seeds produced 158 agreements in 160 cases, zero wrong
acceptances, and zero refusals. Two comparisons stayed undecided when
Agda timed out and agx exhausted its checking budget.

[Pinned Agda fast reducer](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Reduce/Fast.hs)

The [rule-free comparison](../bench/history/2026_12_12_constructor_rewrite_dispatch/README.md)
records the timing increase observed for this follow-up.
