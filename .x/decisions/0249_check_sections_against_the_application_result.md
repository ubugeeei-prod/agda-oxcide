# 0249 Check sections against the application result

An operator section may need the result type of the enclosing application
to determine the fixed operand's type. In a call such as
`inverse snd (tt ,_) left right`, checking the section early leaves a
type-family metavariable applied to the unit constructor. The same
family is known once the result determines both types of the inverse.

Use the existing operand planner to give dependent function arguments
with unknown result types typed placeholders when they precede or
contain a section. Compare the application's result with the expected
type, then check each waiting operand and equate its value with the
placeholder. This preserves the dependent proof operands' types and
keeps invalid section operands a type error. The planner only looks for
sections when ordinary planning reaches a dependent function with an
unknown result.

The colocated witness uses a universe-polymorphic unit paired with an
arbitrary type, checks both inverse laws, and reduces the backward
map at a concrete input. The regression test also supplies a Boolean
where the pair expects a natural number.

[Corpus and timing results](../bench/history/2026_12_11_deferred_sections/README.md)
