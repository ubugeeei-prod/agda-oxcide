# Release-profile effect of the checker allocation changes

The earlier comparisons in this series used development builds, which
Dune compiles with `-opaque` and therefore without cross-module inlining.
This comparison uses release builds of `agda-oxcide/bin/agx.exe` at
`74aecc5` and of the same checkout with the source changes of six commits
reversed: `3911207` and `51ce37c` (mixfix resolution), `f5b5071`
(environment lookup), `6b262ce` (scope rebuilds), `3ec5fe5` (curried
application), and `e561e58` (shared term nodes). Both use the pinned
OxCaml `5.4.0-ox9` on an Apple M5 Pro with macOS 26.4.1.

Each observation runs `agx check --jobs 1 --diagnostics compact --color
never` with the standard library include, and the agda-categories
include for that workload, in a fresh process. Pairs alternate build
order, and every pair produced identical stdout, diagnostics, and exit
status. macOS `/usr/bin/time -lp` supplies user CPU time, retired
instructions, and maximum RSS. Other agents' builds kept the host load
average between 40 and 110.

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 8 | 3,702.1 / 3,125.2 | 0.460 / 0.410 | 89.4 / 81.4 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 6 | 4,922.1 / 4,220.0 | 0.635 / 0.560 | 114.9 / 89.6 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 6 | 2,304.2 / 1,795.9 | 0.300 / 0.260 | 55.4 / 50.2 |
| agda-categories `Categories/2-Category.agda` | 3 | 36,013.7 / 25,953.2 | 3.77 / 3.04 | 361.5 / 294.8 |

The table reports medians. Retired instructions fell by 15.6%, 14.3%,
22.1%, and 27.9%. User CPU fell by 10.9%, 11.8%, 13.3%, and 19.4%, and
peak RSS by 8.9%, 22.0%, 9.4%, and 18.5%. No instruction or RSS ranges
overlap, and only the three-module user CPU ranges touch.

The agda-categories module still exits 1 with the same diagnostic in
both builds; it measures the work done before that diagnostic.
[Samples](samples.csv)
