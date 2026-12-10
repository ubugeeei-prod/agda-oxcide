# Inferring divisors in blocked remainders

[Decision 0283](../../../decisions/0283_infer_divisors_in_blocked_remainders.md)
infers the divisor of a remainder in a congruence lemma. The colocated
example checks in Agda 2.8.0 and agx. The previous agx leaves the instance
index unresolved. Core tests cover variable accumulators and partial
applications.

All 2,919 pinned corpus outcomes remain the same, with 624 accepted and
zero incomplete. The first diagnostic for 135 standard-library roots
moves from `Data.Nat.DivMod:303` to `Data.Nat.DivMod:320`.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `b9587a7`. Each order uses three warmups
and fifteen measured processes per lane. Median instructions change by
less than 0.02%. The short wall measurements vary in both directions.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.88 / 26.56 | 26.09 / 26.80 |
| `Function.Bundles` | 59.52 / 59.09 | 59.62 / 58.67 |
| `Algebra.Bundles` | 79.46 / 78.59 | 82.88 / 79.71 |

[Standard-library samples](stdlib_samples.csv)
