# Force nullary constructors at readback

A nullary constructor is a normal form when the active signature has no
constructor rules. Keep the direct readback in that case. With constructor
rules active, use the ordinary readback path so that it forces the value
before emitting a term. This applies inside neutral applications and to
values captured before a rule became visible.

The native evaluator test covers a stable leaf, an active rule, a nested
argument, and a cyclic rule that exhausts the evaluator's depth budget.
An end-to-end reflection test calls `normalise` on the old constructor and
quotes the result with `quoteTC`. The previous checker returned the old
constructor name, and its equality witness failed. Agda 2.8.0 and the fixed
checker both accept the witness for the new constructor name.

`ConstructorReadback` models a bounded chain of nullary rewrites. It proves
that a missing rule returns the constructor and that a self-rewrite
exhausts any finite budget.
