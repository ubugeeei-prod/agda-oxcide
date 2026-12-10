# 0228 Delay an overloaded constructor section until its result is known

Extend the existing typed application placeholder to constructor-headed
operators, sections, and applications used as operands. A later operand or
the expected result can determine the section's datatype. Resolve names in
the operand's current scope and check the entire written operand before
returning the application. The placeholder and the resulting value must
agree. They stay within the call.

The regression verifies a congruence proof whose result chooses the
constructor. It rejects an operand whose type conflicts with that choice.
Agda 2.8.0 and `agx check` accept the colocated example.

[Corpus and timing results](../bench/history/2026_12_11_overloaded_constructor_sections/README.md)
