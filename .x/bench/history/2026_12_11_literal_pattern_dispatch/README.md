# String and character literal patterns

[Decision 0289](../../../decisions/0289_match_string_and_character_literals.md)
compares literal patterns in an ordered case tree. The colocated proofs
use empty strings, Unicode characters, and a borrowed string suffix.
Agda 2.8.0 and agx agree on the results. Tests reject ill-typed patterns,
missing clauses, and nonterminating recursion.

Of 2,919 pinned corpus outcomes, six change from rejected to accepted.
These include `Data.String.Base` (39 definitions), `Data.List.Literals`,
and four `Show` modules. The standard library accepts 612 of 1,187
modules. The full corpus accepts 660, with zero incomplete results.

## Long shared prefixes

The generated input has 512 string cases. Each key consists of `prefix`
repeated 340 times, then a four-digit case number. Five proofs check 2,000
lookups each at keys 0, 127, 281, 511, and the missing key 512. The proofs
require the sum of the selected branch values. All lanes check the same
seven definitions.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. Each lane uses one warmup and five measured processes.
Agda 2.8.0 runs with `--no-libraries --ignore-interfaces`. The byte-scan
trial uses the same case tree and compares the shared prefix byte by
byte. Comparing machine words is 5.2 times faster than that trial and
17.5 times faster than Agda by median wall time.

| Checker | Median wall time | Median CPU time | Median instructions | Median peak RSS |
| --- | ---: | ---: | ---: | ---: |
| agx, byte scan | 227.94 ms | 226.52 ms | 3.31 billion | 15.4 MiB |
| agx, machine words | 43.62 ms | 42.56 ms | 0.54 billion | 15.2 MiB |
| Agda 2.8.0 | 765.26 ms | 754.26 ms | 8.20 billion | 221.2 MiB |

[Long-prefix samples](literal_search_samples.csv)

## Existing standard-library checks

The baseline is `4a91394`. Each order uses three warmups and fifteen
measured processes per lane. An initial implementation raised the median
instruction count for `Function.Bundles` by 4.5%. Moving literal selection
out of constructor normalization reduced the increase to 0.08%. All
three final control measurements are within 0.1% of baseline instructions.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.04 / 26.39 | 27.01 / 26.67 |
| `Function.Bundles` | 59.39 / 58.57 | 58.94 / 58.78 |
| `Algebra.Bundles` | 78.74 / 80.18 | 79.42 / 79.19 |

[Standard-library samples](stdlib_samples.csv)
