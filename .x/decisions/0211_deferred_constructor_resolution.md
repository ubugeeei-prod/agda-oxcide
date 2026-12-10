# 0211 Resolve bare constructors when their type becomes known

A later operand can determine the datatype of a constructor in an earlier
operand. For example, `second (zero , true) one` learns the type of `zero`
from `one`. A constructor passed as a function can depend on the later
operand in the same way.

For a bare overloaded constructor with a flexible expected type or an
unknown result datatype, record its lexical candidates, expected type, and
a typed placeholder. Resolve it alongside delayed equations. Check the
selected constructor against the expected type and equate it with the
placeholder, including when the placeholder already has a solution.
Report ambiguity at the constructor if its declaration finishes without a
choice. The checks use the kernel work budget, and an outstanding choice
cannot escape as a successful check.

Only a bare constructor that needs no instance lookup can be delayed.
Instance search would need the declaration's original scope. Constructor
applications with written operands keep the existing inference rules.

Checking the saved type of a generalizable variable uses its own source.
Start a fresh list of constructor choices and settle it while that source
is still available. Otherwise the caller could lose the choice after
unification solved its placeholder to a different constructor.

[Corpus and timing results](../bench/history/2026_12_11_deferred_constructors/README.md)
