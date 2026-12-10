# Checking rewrites before an unrelated pattern split

[Decision 0276](../../../decisions/0276_check_rewrites_in_source_clause_context.md)
checks the source clause before earlier case splits specialize its variables.
The colocated examples check with Agda 2.8.0 and agx. The previous agx
reports the mismatch `Holds (k + 0) k !=< Holds k k` in the with-clause.
Executable cases also check that nondecreasing recursion and unselected
source clauses remain errors.

`Data.Nat.DivMod.Core` checks all 53 declarations. The pinned corpus
accepts 622 of 2,919 inputs with zero incomplete results. This adds one
standard-library module, for 574 of 1,187, and retains every existing
passing result. The first diagnostic for 134 standard-library files moves
to the irrelevant instance field in `Data.Nat.Divisibility.Core`.

Release controls use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `5f46fa1`. Each order uses three warmups
and fifteen measured processes per lane. Keeping auxiliary state on the
pattern problem initially increased median instructions by 4.7% on
`Function.Bundles`. Storing that state once in the elaborator leaves the
problem layout unchanged. Median instructions differ by less than 0.1%
on all three controls, with median peak RSS differences of at most 32 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.98 / 26.07 | 26.07 / 26.83 |
| `Function.Bundles` | 58.46 / 58.41 | 59.28 / 59.56 |
| `Algebra.Bundles` | 79.06 / 78.81 | 78.35 / 78.73 |

[Standard-library samples](stdlib_samples.csv)
