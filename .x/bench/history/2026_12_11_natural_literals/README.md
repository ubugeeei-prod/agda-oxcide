# Natural literal spelling and decoding

[Decision 0273](../../../decisions/0273_read_natural_literals_from_source.md)
checks a proof over decimal, hexadecimal, and binary spellings, including
a binary argument matched by a hexadecimal pattern. Both Agda 2.8.0 and
agx check the source proof. The previous agx reports an unknown name.
The pinned corpus retains all 2,919 outcomes, with 615 accepted and zero
incomplete. An unsigned magnitude above the machine range produces a
resource diagnostic through the CLI.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `ba4c1b1`. Each order uses three warmups
and fifteen measured processes per lane. Median instruction counts differ
by less than 0.3% on the standard-library controls. The scalar name
scanner trial was up to 0.6% higher before word-at-a-time underscore
search.

| Source | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.19 / 26.69 | 26.32 / 26.46 |
| `Function.Bundles` | 59.39 / 58.89 | 58.52 / 61.20 |
| `Algebra.Bundles` | 78.90 / 79.66 | 79.11 / 79.14 |
| 12,000 decimal definitions | 55.65 / 56.02 | 56.28 / 56.00 |

The last source imports `Agda.Builtin.Nat` and defines `value-i : Nat`
as an eight-digit decimal, 40,000,000 plus its one-based position.
Both builds report exactly 12,000 declarations on the same 469,859-byte
file. The candidate uses 0.26–0.27% fewer median instructions and the same
median RSS, 30.66 MiB. The short wall samples vary in both directions.

[Standard-library samples](stdlib_samples.csv) and
[decimal workload samples](decimal_samples.csv)

## Fresh comparison with Agda 2.8.0

Both tools read the same decimal workload described above, with SHA-256
`0666a402a1133d2ae68f1bf3f680e2c2a8716ec30dba9a374689d71272751621`.
The agx build is `34b1763`. Agda runs with
`--no-libraries --ignore-interfaces -i .tools` so that each process rechecks
the source. Each lane runs three fresh processes in each order; every
process successfully checks the complete source.

| Order | Median wall ms, agx / Agda | Median peak RSS MiB, agx / Agda |
| --- | ---: | ---: |
| Agda first | 53.73 / 6,339.83 | 30.67 / 715.02 |
| agx first | 53.95 / 6,344.18 | 30.67 / 715.02 |

The wall-time ratio is 117.6–118.0×. The source uses ordinary decimal
literals that both agx builds support.

[Agda and agx samples](upstream_samples.csv)
