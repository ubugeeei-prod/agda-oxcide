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

## Leaves read back directly

The shared quotation first sent every value through the same call that
enters the depth budget and forces the value. Leaves need neither: a bare
variable, constructor, or global, a literal, and a constant sort contain no
values and cannot be blocked. A follow-up reads them back directly. The
terms are the same, and leaves no longer count against the depth budget,
so a check can only exhaust it less often. Release builds at `cb2468b` and
with this change, measured as above:

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 4 | 2,666.0 / 2,636.2 | 0.410 / 0.395 | 84.2 / 84.9 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3 | 3,549.1 / 3,513.6 | 0.560 / 0.530 | 105.2 / 105.5 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 3 | 1,533.7 / 1,521.6 | 0.220 / 0.230 | 52.1 / 51.9 |
| agda-categories `Categories/2-Category.agda` | 2 | 5,421.2 / 5,380.6 | 0.710 / 0.715 | 118.2 / 118.3 |

Instructions fell by 0.7% to 1.1%, recovering the cost the shared
quotation added to the standard-library workloads. User CPU and RSS ranges
overlap. The same 395 standard-library modules as in the [identity table
comparison](../2026_12_11_identity_tables/README.md) gave identical output
and summed to 929.2 G instructions before and 923.3 G after, 0.63% fewer.

[Leaf samples](leaves.csv)

## Variants not kept

These ran before the change above, with release builds of single checks of
`Categories/2-Category` unless stated otherwise.

- A hash written in OCaml that read two levels of the value's shape gave
  too many collisions within the eight probes: 12,996 M instructions at
  `0ec6b5e` with the default `space_overhead`, against 6,954 M with
  `Hashtbl.hash` and 25,903 M without sharing.
- With the default `space_overhead` of 80, the three-module batch retired
  2.5% more instructions with quotation inside the evaluator's recursive
  group and a 256-node threshold (4,152.9 M to 4,254.5 M over two pairs),
  and 3.3% more with the kept placement after the group and a 4,096-node
  threshold (4,147.1 M to 4,285.4 M over three pairs). With that threshold
  no quotation in the batch built a table, so the cost came from the extra
  call on every value; at `o=320` it was the 0.9% reported above.
- Hashing a value once for lookup and again for insertion retired
  5,790 M instructions at `b9add20` with `o=320`; hashing once, 5,437 M.
