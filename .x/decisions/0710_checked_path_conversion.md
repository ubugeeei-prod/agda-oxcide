# Compare checked paths in their family

At a known PathP type, compare two neutral or lambda paths by opening
a fresh interval variable. Compare the results at the family applied
to that variable, so ordinary record eta can see the type of each
point. Keep path constructors on the existing route, since applying
their bare constructor would lose its boundary. This comparison does
not establish that either path has the required endpoints. Their
introduction rules still have to check those.

Agda 2.8.0 and agx both accept reflexivity between arbitrary paths
in a record wrapping unit. Both reject the same proof when eta is
disabled or the record wraps a natural number. Together with local
generated signatures this checks Cubical.Data.Unit.Properties.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#checked-path-conversion)
