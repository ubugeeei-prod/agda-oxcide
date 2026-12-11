# Scope rebuilds without reinsertion

Compare `51ce37c` with the same checkout after module application and
`open` without `using` derive their scopes with `Names.mapi` and
`Names.filter` instead of inserting every binding into an empty map. The
operator index is rebuilt from the resulting names in increasing order,
as successive [`Scope.add`](../../../../agda-oxcide/semantics/scope/scope.ml)
calls built it, so notation candidates keep their order. Module
application still visits names in increasing order and then modules, so
copies receive the same global identifiers. Both builds use the pinned
OxCaml `5.4.0-ox9` development build of `agda-oxcide/bin/agx.exe` on an
Apple M5 Pro with macOS 26.4.1.

A CPU sample of four standard-library roots put 4% of main-thread
samples in string comparison under `Scope.find`, `Scope.add`, and
`Scope.notations`. This change removes only the comparisons made while
rebuilding; lookups and merges into the current scope are unchanged.

Each observation runs `agx check --jobs 1 --diagnostics compact --color
never` with the standard library include, and the agda-categories
include for that workload, in a fresh process. Pairs alternate build
order and every pair produced identical stdout, diagnostics, and exit
status. Before timing, both builds checked each of the 1,187
standard-library modules as a root with identical output and exit
status. The host load average was between 60 and 80; retired
instructions are the primary metric.

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 8 | 3,774.1 / 3,762.9 | 0.515 / 0.540 | 94.8 / 94.8 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 6 | 5,112.1 / 5,069.7 | 0.730 / 0.730 | 110.7 / 110.5 |
| agda-categories `Categories/2-Category.agda` | 4 | 39,790.6 / 39,817.0 | 4.475 / 4.475 | 376.2 / 376.8 |

The table reports medians. The three-module check retired 0.8% fewer
instructions with non-overlapping ranges. The single-module change of
0.3% and the agda-categories change of +0.07% are within their sample
ranges, and user CPU did not change measurably. This is a small
reduction of work, not a measured speedup on its own.
[Samples](samples.csv)
