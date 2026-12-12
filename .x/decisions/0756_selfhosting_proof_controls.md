# Exercise both outcomes of self-checking

Checking every specification establishes that agx accepts those inputs.
Add negative controls to catch a checker that would also accept a broken
derivation. Use the actual neighboring `kernel.agda`, `datatypes.agda`
and `applied_modules.agda` files as explicit Dune dependencies. First
check each original, then replace a single unique source line in memory.
Require a typing error in the source at the affected clause with the
expected diagnostic fragment. A missing or ambiguous edit must fail the
test, as must a parser failure, resource limit or import failure.

The four evaluators accepted the three originals and rejected all seven
variants under safe checking. Agda 2.8.0 with `--safe --without-K` also
rejected each variant. The first errors were `UnequalTerms` for replacing
lookup evidence with reflexivity, reversing a function type, omitting a
rewrite and changing an applied argument, `UnsolvedInteractionMetas` for
a hole, `TerminationIssue` for a repeated call on the same value and
`NotStrictlyPositive` for a negative recursive field.

These tests check the checker on selected proof obligations. They do not
prove that the implementation refines the specifications.
