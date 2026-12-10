# Waiting for erased instance indices

[Decision 0282](../../../decisions/0282_wait_for_erased_instance_indices.md)
checks evidence once the enclosing application has determined the index.
The colocated proof reduces the application to `3` with Agda 2.8.0 and
agx. The baseline fails during instance search. Executable cases also
exercise lexical `where` scope and require evidence after inference.

All 2,919 pinned corpus outcomes remain the same, with 624 accepted and
zero incomplete. The first diagnostic for 135 standard-library roots
moves from `Data.Nat.DivMod:264` to `Data.Nat.DivMod:303`.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `c645d3c`. Each order uses three warmups
and fifteen measured processes per lane. Median instructions increase by
0.025% to 0.11% across the controls. Wall-clock measurements vary by up to
2.2% between lanes.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.19 / 26.09 | 26.48 / 26.61 |
| `Function.Bundles` | 59.19 / 59.06 | 58.51 / 59.81 |
| `Algebra.Bundles` | 78.85 / 79.25 | 79.24 / 79.32 |

[Standard-library samples](stdlib_samples.csv)
