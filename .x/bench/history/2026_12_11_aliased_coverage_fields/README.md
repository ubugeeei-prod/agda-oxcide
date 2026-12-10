# Coverage through aliased fields

[Decision 0285](../../../decisions/0285_refine_coverage_through_field_aliases.md)
uses the original equality field when a discarded pattern refers to its
alias. The colocated proof computes the preceding factor in Agda 2.8.0
and agx. The previous agx reports a missing clause. An executable
rejection case leaves the omitted branch inhabited.

Of 2,919 pinned corpus outcomes, six change from rejected to accepted.
These include `Data.Nat.Divisibility` (105 definitions),
`Data.List.Properties` (1,720 definitions), `Data.List.Reverse`, and the
core, non-strict, and strict vector lexicographic relation modules.
The standard library accepts 583 of 1,187 modules. The full corpus
accepts 631 with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `a6aad3f`. Each order uses three warmups
and fifteen measured processes per lane. Median instructions change by
less than 0.02%. A single upstream Agda process was also running during
these control measurements.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.57 / 26.17 | 26.42 / 26.83 |
| `Function.Bundles` | 59.34 / 59.46 | 58.82 / 59.26 |
| `Algebra.Bundles` | 79.89 / 79.26 | 78.97 / 80.55 |

[Standard-library samples](stdlib_samples.csv)

## Fresh checks of Data.List.Properties

Agda 2.8.0 and agx both accepted `Data.List.Properties` and its dependencies
from the same standard library v2.4 source tree at `2a5a0dec`. Each lane
used one warmup and three measured processes. Agda ran with
`--no-libraries --ignore-interfaces`. agx ran at `5f61472` with the same
include path. The hardware and compiler were the same as for the controls
above. The upstream samples ran while other repository verification was
also in progress. The median wall time differed by 114.5 times.

| Checker | Median wall time | Median CPU time | Median instructions | Median peak RSS |
| --- | ---: | ---: | ---: | ---: |
| agx | 0.659 s | 0.657 s | 5.79 billion | 122.8 MiB |
| Agda 2.8.0 | 75.47 s | 75.23 s | 621.76 billion | 1005.4 MiB |

[Fresh source samples](list_properties_upstream_samples.csv)
