# Hidden arguments in lambda clauses

Compare release builds of `bf7d2e7` and that revision plus
[decision 0255](../../../decisions/0255_preserve_hidden_patterns_in_lambda_clauses.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

Across the 2,919 pinned files, the candidate accepts 600, up from 597.
The new successes are `Categories.Category.Construction.StrictDiscrete`,
`Categories.Category.Instance.Simplex`, and
`Categories.Functor.Construction.FromDiscrete`. All three are in
agda-categories, which rises from 41 to 44 of 502. Both runs have zero
incomplete results and every previous success still checks.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions differ by less than 0.1% and median peak RSS by
at most 48 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.14 / 26.71 | 26.10 / 26.77 |
| `Function.Bundles` | 59.17 / 59.49 | 58.33 / 59.06 |
| `Algebra.Bundles` | 78.71 / 78.52 | 78.47 / 78.08 |

[Standard library samples](stdlib_samples.csv).
