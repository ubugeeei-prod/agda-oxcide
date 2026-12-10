# Retrying constraints with rigid generalized heads

[Decision 0287](../../../decisions/0287_retry_constraints_with_rigid_generalized_heads.md)
infers the indices of a constructor quantified over a generalized relation.
The colocated proof computes a fold with Agda 2.8.0 and agx. The previous
agx leaves the constructor indices unsolved. A kernel test checks that the
same equation waits while its head can still be assigned.

Of 2,919 corpus outcomes, eleven change from rejected to accepted.
These include `Data.List.Relation.Binary.Pointwise.Base` and the binary
lexicographic, heterogeneous suffix, appending, and interleaving relation
modules. The standard library accepts 601 of 1,187 modules. The full corpus
accepts 649, with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The code baseline is `eac9a8c`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions rise
by 0.31–0.32% on `Data.Nat.Base`, 0.16–0.18% on `Algebra.Bundles`, and
less than 0.03% on `Function.Bundles`.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.29 / 26.29 | 26.95 / 26.27 |
| `Function.Bundles` | 57.05 / 57.29 | 57.08 / 57.99 |
| `Algebra.Bundles` | 76.54 / 79.04 | 76.63 / 77.45 |

[Standard-library samples](stdlib_samples.csv)
