# Nested pattern inputs

[Decision 0303](../../../decisions/0303_infer_nested_pattern_inputs.md)
extends inference through blocked enumerations, rigid nested datatypes,
and let patterns. Native source tests check reduction through the new
cases and reject ambiguous enumerations and unused unsolved let bindings.
The nested datatype and let examples also check with Agda 2.8.0.

All 2,919 fixture outcomes match `b66a52a`, with 769 accepted and zero
incomplete. `Data.List.Relation.Unary.Any.Properties` now proceeds past its
blocked constructor inference at line 92 and its local pattern bindings.
Its next error is the congruence proof at line 254.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. Each order uses three warmups and fifteen fresh-process
samples per lane. The executable baseline has the code at `a29bd95`.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.27 / 26.40 | 26.67 / 26.93 |
| `Function.Bundles` | 58.43 / 59.79 | 59.10 / 58.43 |
| `Algebra.Bundles` | 79.15 / 79.82 | 80.97 / 79.77 |

Median instructions differ by less than 0.03% in both orders for each
control. Median peak RSS differs by at most 16 KiB.

[Standard-library samples](stdlib_samples.csv)
