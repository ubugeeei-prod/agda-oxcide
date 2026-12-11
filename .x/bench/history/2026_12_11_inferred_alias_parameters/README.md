# Inferring module alias parameters

[Decision 0291](../../../decisions/0291_check_alias_parameters_after_module_application.md)
infers the omitted annotation in a module alias from its application
argument. The colocated example checks in Agda 2.8.0 and agx. The old
agx reports an unsolved metavariable before checking the argument.
An executable rejection case keeps the unannotated parameter unused.

Of 2,919 pinned corpus outcomes, 38 change from rejected to accepted.
The standard library gains `Relation.Nullary.Universe` and accepts 613
of 1,187 modules. agda-categories gains 37 modules and accepts 98 of
502. The full corpus accepts 712, with zero incomplete results. For 43
standard-library roots the first diagnostic in `Data.List.Effectful`
moves from line 124 to line 242.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `875eaa3`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by -0.12% to +0.11%. An upstream Agda benchmark was running during
these control measurements.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.07 / 26.93 | 26.54 / 26.75 |
| `Function.Bundles` | 59.24 / 59.13 | 59.54 / 58.17 |
| `Algebra.Bundles` | 79.23 / 80.20 | 79.95 / 79.97 |

[Standard-library samples](stdlib_samples.csv)
