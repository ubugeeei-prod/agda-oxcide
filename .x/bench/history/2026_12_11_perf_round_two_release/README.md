# Release-profile effect of the second checker performance round

This comparison uses release builds of `agda-oxcide/bin/agx.exe` at
`d25efd6` and of the same checkout with the source changes of four commits
reversed: `85af41e` (the `space_overhead` that one-shot checks set),
`59902d7` (shared quotation), `cb2468b` (identity-keyed session tables), and
`d25efd6` (quotation leaves). Both use the pinned OxCaml `5.4.0-ox9` on an
Apple M5 Pro with macOS 26.4.1. No `OCAMLRUNPARAM` is set, so the reversed
build runs with the runtime default `space_overhead` of 80 and the current
build sets 320 itself. The fixtures are pinned at standard library
`2a5a0dec` and agda-categories `02be9337`.

Each observation runs `agx check --diagnostics compact --color never` with
the standard library include, and the agda-categories include for that
workload, in a fresh process, with `--jobs 1` unless stated. Pairs
alternate build order, and every pair produced identical stdout,
diagnostics, and exit status. macOS `/usr/bin/time -lp` supplies user CPU
time, retired instructions, and maximum RSS. Other agents' builds kept the
host load average between 40 and 110.

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 5 | 3,159.2 / 2,642.2 | 0.480 / 0.400 | 81.0 / 84.6 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 4 | 4,140.6 / 3,518.0 | 0.645 / 0.540 | 91.9 / 105.2 |
| The same three modules, `--jobs 4` | 4 | 5,207.4 / 4,318.1 | 0.725 / 0.610 | 102.2 / 118.5 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 4 | 1,792.0 / 1,517.8 | 0.270 / 0.220 | 50.1 / 52.2 |
| agda-categories `Categories/2-Category.agda` | 3 | 26,076.0 / 5,378.9 | 3.30 / 0.70 | 289.7 / 118.4 |

The table reports medians. Retired instructions fell by 16.4%, 15.0%,
17.1%, 15.3%, and 79.4%, and user CPU by 16.7%, 16.3%, 15.9%, 18.5%, and
78.8%. No instruction ranges overlap, although scheduling moves the
parallel batch by up to 15% between runs. Peak RSS rose by 4.4% and 4.2% on the two
single standard-library modules and by 14.5% and 15.9% on the three-module
batch, serial and parallel, which is the memory the larger major heap
trades for time. The agda-categories check peaked 59.1% lower; it still
exits 1 with the same diagnostic.

After these changes, a CPU sample of the agda-categories check put major
marking at 18% of main-thread samples, `Term.lookup` at 15%, `Eval.eval`
at 12%, and the structural hash of shared quotation at 7.5%. A
standard-library sample put the minor and major collectors at about 30%,
evaluation and environment lookup at about 12%, and string comparison in
scope maps at about 5%.

A shorter hash prefix for shared quotation, `Hashtbl.hash_param 6 24`,
was tried and not kept: the agda-categories check retired 0.4% to 0.5%
fewer instructions over two pairs, within the run-to-run spread of that
workload, and peaked 1 to 4 MiB higher.

[Samples](samples.csv)
