# Prune a projection of a neutral interval application

The head of a path variable remains rigid when it is applied to a
generic interval point and projected. Skip the trailing projections
when finding this head for the variable test in 0696. Preserve the
existing rule for a blocked path without projections. A constructor
or a blocked projection does not qualify for this shortcut.

Agda 2.8.0 and agx infer the constant motive of empty elimination
when its argument is a projection from a path in a record without
eta. The negative squash constructor control stays unsolved.
Foundations.HLevels now checks all 195 definitions.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#projected-neutral-paths)
