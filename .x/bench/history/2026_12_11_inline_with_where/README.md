# Local where blocks in inline with clauses

Compare release builds of `28bad56` and that revision plus
[decision 0254](../../../decisions/0254_scope_where_blocks_inside_inline_with.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

All 2,919 files retain their outcomes. Both builds accept 597 files
with zero incomplete. Agda 2.8.0 and the candidate both check the
colocated reduction witness.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions differ by less than 0.1% and median peak RSS by
at most 64 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.83 / 26.09 | 26.62 / 26.31 |
| `Function.Bundles` | 58.93 / 58.67 | 57.75 / 58.88 |
| `Algebra.Bundles` | 79.33 / 77.98 | 78.76 / 78.83 |

[Standard library samples](stdlib_samples.csv).
