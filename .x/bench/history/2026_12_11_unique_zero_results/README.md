# Inferring the unique constructor returning zero

[Decision 0293](../../../decisions/0293_infer_the_unique_constructor_returning_zero.md)
recovers the omitted finite index from its natural number representation.
Agda 2.8.0 and agx both check the colocated proof. The previous agx leaves
the index unresolved. An executable rejection case keeps two zero results
and verifies that no candidate is assigned.

Of 2,919 pinned corpus outcomes, eight change from rejected to accepted.
All 78 definitions of `Data.List.Relation.Binary.Pointwise` now check,
along with seven prefix, infix, lexicographic, and appending relation
modules. The standard library accepts 630 of 1,187 modules. The full
corpus accepts 729 with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `0b26e99`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by less than 0.03% on these controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.85 / 26.99 | 27.06 / 26.39 |
| `Function.Bundles` | 58.71 / 58.87 | 59.58 / 58.43 |
| `Algebra.Bundles` | 79.19 / 80.58 | 79.47 / 79.26 |

[Standard-library samples](stdlib_samples.csv)
