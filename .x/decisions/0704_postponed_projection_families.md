# Use the required record type while a projection equation waits

An unambiguous postfix projection already imposes an equation between
the principal argument's unknown type and the required record applied
to fresh parameters. If that type is a family applied to a projection,
the equation can be blocked until a later argument determines the
family. Use the required record to instantiate the field telescope
while retaining the equation for the ordinary declaration check. Do
not choose an overloaded projection this way.

Agda 2.8.0 and agx accept projecting the first component of a dependent
second component when the later equality fixes it to a pair. Both
reject fixing the same family to Bool. The HA equivalence example now
reaches the square conversion at line 195.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#postponed-projection-families)
