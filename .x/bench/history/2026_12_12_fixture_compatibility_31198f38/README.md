# Pinned fixture compatibility on macOS at 31198f38

The Apple M2 Max run checked the same five fixture revisions as the
[Linux run at `fd308c15`](../2026_12_12_fixture_compatibility_fd308c15/README.md).
It used the release checker built with pinned OxCaml 5.4.0+ox, ten
concurrent checks, a 30-second deadline per file, and a 64 KiB capture
limit per stream. The compiler revision was
`31198f38a2f060ce7b9dd73619bb4106f36e542b`. The checker digest was
`f7178798cc5ea4596df4562169899d3094078ff321ce6c578d49d4b16c9acf6e`.

| Fixture | Accepted | Rejected | Deadline | Resource | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| Agda standard library | 1,074 | 113 | 0 | 0 | 1,187 |
| Cubical | 1 | 1,090 | 0 | 0 | 1,091 |
| agda-categories | 430 | 14 | 58 | 0 | 502 |
| agda2hs libraries | 14 | 15 | 0 | 74 | 103 |
| Agda primitive modules | 8 | 28 | 0 | 0 | 36 |
| Total | 1,527 | 1,260 | 58 | 74 | 2,919 |

The collector reported 132 incomplete checks and exited 1. It recorded
zero internal, I/O, process, or output-limit failures. All 74 incomplete
agda2hs checks reached the supported integer literal limit.

Every per-file outcome matched the Linux run outside agda-categories.
In agda-categories, 13 files moved from acceptance to the deadline, four
from ordinary rejection to the deadline, four from the work limit to the
deadline, and three from the deadline to acceptance. These observations
were taken on hosts with different architectures, build profiles, and
numbers of simultaneous checks.

[Changed outcomes by file](changed_outcomes.csv)

## Same-host deadline check

Retry the 13 previous acceptances that reached the macOS deadline. Use
release builds of `db9214fa` and `e6fd8599` on the same Apple M2 Max and
fixture checkout. Alternate which build receives each file first, run up
to four checks at a time, use `agx check --jobs 1`, and allow 60 seconds
per check.

Both builds accepted all 13 files with identical stdout, stderr, and exit
status. The same file, `Categories.Category.Construction.EnrichedFunctors`,
exceeded 30 seconds on both builds. The median across the 13 files was
26.187 seconds before and 26.473 seconds after.

[Paired samples](category_recheck.csv)
