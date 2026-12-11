# Inferring let types from the body

[Decision 0292](../../../decisions/0292_infer_let_types_from_the_body.md)
checks an inferred list of identity functions using its application in
the `let` body. The example computes the same natural in Agda 2.8.0 and
agx. The previous agx reports an unsolved implicit argument. An
executable rejection case leaves the local list unused.

Of 2,919 pinned corpus outcomes, nine change from rejected to accepted.
All 118 definitions of `Data.List.Effectful` now check, along with eight
graph, list, and nonempty-list modules. The standard library accepts
622 of 1,187 modules. The full corpus accepts 721 with zero incomplete
results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `d4af945`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by less than 0.06%.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 28.80 / 26.68 | 27.09 / 26.60 |
| `Function.Bundles` | 58.66 / 58.83 | 60.66 / 59.33 |
| `Algebra.Bundles` | 78.96 / 79.14 | 78.94 / 78.99 |

[Standard-library samples](stdlib_samples.csv)
