# Signed and overloaded literals

[Decision 0274](../../../decisions/0274_elaborate_literal_converters.md)
checks negative numbers, renamed converters, qualified-only imports, and
instance arguments in the colocated expression proof. The proof checks
with both Agda 2.8.0 and agx. `Data.Nat.Literals` and
`Data.Integer.Literals` now check against the embedded converter modules.

The pinned corpus accepts 621 of 2,919 inputs with zero incomplete results.
The standard library adds six modules, for 573 of 1,187. The six are the
literal modules for `Fin`, `Integer`, `Nat`, `String`, `Word8`, and `Level`.
Every previously accepted file still passes.

Release controls use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `43e5a1f`, with the executable built
from the implementation at `34b1763`. Each order uses three warmups and
fifteen measured processes per lane. Median instructions differ by less
than 0.1%; the short wall samples vary in both directions.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.99 / 26.42 | 26.62 / 26.12 |
| `Function.Bundles` | 59.63 / 59.46 | 58.45 / 58.91 |
| `Algebra.Bundles` | 78.42 / 78.49 | 82.83 / 78.96 |

[Standard-library samples](stdlib_samples.csv)

## Fresh comparison with Agda 2.8.0

Each build reads the same 174,076-byte module, with SHA-256
`ea98d0db6f91fba88f55170850d9459ed9659c93fe2f2d4c3967ba37b503f153`.
The module wraps natural numbers in a datatype, binds the wrapper function
to `FROMNAT`, and opens it under a new name. It then defines 4,000 wrapped
values with hexadecimal spellings of 40,000,000 plus their positions.
agx reports 4,003 checked declarations, including the support declarations.
Agda receives `--no-libraries --ignore-interfaces -i .tools`. Each lane
checks the complete source in three fresh processes in each order.

| Order | Median wall ms, agx / Agda | Median peak RSS MiB, agx / Agda |
| --- | ---: | ---: |
| Agda first | 22.64 / 7,716.40 | 19.56 / 2,080.22 |
| agx first | 22.32 / 7,743.41 | 19.56 / 2,090.19 |

The wall-time ratio is 341–347×.

[Agda and agx samples](upstream_samples.csv)
