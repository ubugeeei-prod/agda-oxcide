# Builtins bound once per session

[Decision 0493](../../../decisions/0493_builtins_once_per_session.md)
refuses a second binding of a builtin in a session. The kernel's literal
folding and the evaluator are unchanged. The only new work is one
builtin-table lookup for each `BUILTIN` pragma.

OxCaml release builds from baseline `4f8ffab5` and the candidate on the
same base checked three literal-heavy pinned standard-library modules. Each
workload ran five alternating pairs of fresh CLI processes on Apple AArch64,
with the same include directory and compact diagnostics. Every run
succeeded, and stdout was byte-identical between the builds for each pair.

| Workload | Definitions | Median instructions, base → new | Median peak RSS bytes, base → new |
| --- | ---: | ---: | ---: |
| `Data.Nat.Properties` | 2099 | 2,851,638,367 → 2,855,649,998 (+0.14%) | 88,834,048 → 88,752,128 |
| `Data.Nat.DivMod` | 121 | 3,910,894,384 → 3,914,856,115 (+0.10%) | 107,642,880 → 107,462,656 |
| `Data.String.Properties` | 27 | 5,382,058,034 → 5,384,268,777 (+0.04%) | 135,069,696 → 135,069,696 |

The differences are within the spread between pairs. For
`Data.Nat.Properties`, the baseline ranged over 2,847,816,503–2,872,753,199
and the candidate over 2,846,773,138–2,865,653,516. The machine was shared
with other builds.

[Process counters](counters.csv)
