# Consecutive inline instance declarations

[Decision 0280](../../../decisions/0280_group_consecutive_local_instances.md)
handles a let containing two semicolon-separated instance declarations.
The colocated proof uses both instances and computes the sum of their
fields. It checks in Agda 2.8.0 and agx. The previous agx rejects the second
`instance` keyword.

All 2,919 pinned corpus outcomes are unchanged, with 623 accepted and
zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `3fe9040`. Each order uses three warmups
and fifteen measured processes per lane. Median instructions differ by
less than 0.1%. The short wall samples vary in both directions.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.22 / 26.16 | 26.79 / 27.07 |
| `Function.Bundles` | 59.22 / 58.57 | 59.29 / 58.64 |
| `Algebra.Bundles` | 78.38 / 82.21 | 78.56 / 79.33 |

[Standard-library samples](stdlib_samples.csv)
