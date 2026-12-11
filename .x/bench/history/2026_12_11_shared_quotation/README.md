# Shared quotation

Compare release builds of `agda-oxcide/bin/agx.exe` at `b9add20` and the same
checkout with quotation that reuses the term of a repeated value. Both use
the pinned OxCaml `5.4.0-ox9` on an Apple M5 Pro with macOS 26.4.1, and
`OCAMLRUNPARAM=o=320`, the setting one-shot checks now apply. The fixtures
are pinned at standard library `2a5a0dec` and agda-categories `02be9337`.

A probe of the base build timed the quotation of each module-application
copy while checking agda-categories `Categories/2-Category.agda`. Of 11,727
copies, one took 2.72 s of the 3.26 s of user CPU: the copy of
`up-to-iso-invˡ` from `Categories.Object.Terminal`, whose 145-node signature
normalizes to 10,211,890 nodes. Term lookups in evaluation environments,
the most frequent leaf in CPU samples, came mostly from that normalization.

Each observation runs `agx check --jobs 1 --diagnostics compact --color
never` with the standard library include, and the agda-categories include
for that workload, in a fresh process. Pairs alternate build order and
every pair produced identical stdout, diagnostics, and exit status. macOS
`/usr/bin/time -lp` supplies user CPU time, retired instructions, and
maximum RSS. Other agents' builds kept the host load average between 40 and
110.

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 6 | 2,664.1 / 2,695.0 | 0.405 / 0.410 | 84.9 / 84.5 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 4 | 3,556.5 / 3,589.1 | 0.550 / 0.565 | 101.4 / 99.6 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 4 | 1,534.4 / 1,546.5 | 0.225 / 0.230 | 52.0 / 51.8 |
| agda-categories `Categories/2-Category.agda` | 3 | 24,273.3 / 5,462.9 | 2.97 / 0.71 | 255.7 / 115.9 |

The table reports medians. The agda-categories check retired 77.5% fewer
instructions, used 76.1% less user CPU, and peaked 54.7% lower; it still
exits 1 with the same diagnostic. The standard-library workloads retired
0.8% to 1.2% more instructions, with no instruction ranges overlapping, and
their user CPU and RSS ranges overlap. No quotation in the
`Data/Nat/Properties` check reaches the 4,096-node threshold, so its
difference is the cost of the extra call and counter on every compound node.

Every one of the 1,187 standard-library modules was then checked once with
each build, base first, with up to ten checks running at once. All 1,187
produced identical stdout, diagnostics, and exit status. Their instructions
summed to 2,747.9 G before and 2,744.3 G after, 0.13% fewer. The median
module retired 0.64% more. `Data/Bool/Solver` retired 28% fewer, 72.5 G
instead of 101.3 G, and peaked at 279 MiB instead of 645 MiB. Small
modules vary by several percent between runs of the same build, so the
per-module numbers in the [corpus samples](corpus.csv) are indicative only.

[Samples](samples.csv)
