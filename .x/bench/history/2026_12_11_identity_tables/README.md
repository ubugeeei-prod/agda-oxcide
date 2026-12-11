# Identity-keyed session tables

Compare release builds of `agda-oxcide/bin/agx.exe` at `f926ed6` and the
same checkout with the session's identity-keyed tables specialized. Both use
the pinned OxCaml `5.4.0-ox9` on an Apple M5 Pro with macOS 26.4.1 and the
`space_overhead` of 320 that one-shot checks apply. The fixtures are pinned
at standard library `2a5a0dec` and agda-categories `02be9337`.

CPU samples of a four-module standard-library check put `compare_val` and
`caml_compare` at about 2% of the samples, mostly under module-application
copies and interface events. The session kept facts about globals,
metavariables, and interfaces in polymorphic `Hashtbl` tables keyed by
integer identities, so each lookup hashed the key in C and compared keys
polymorphically. The tables now come from `Hashtbl.MakePortable` with
integer equality and the identity itself as the hash. Identities are dense,
so they spread over the buckets, and the table still doubles its buckets as
it grows, which bounds the chains. No code iterates these tables, so their
order cannot reach the output.

Each observation runs `agx check --jobs 1 --diagnostics compact --color
never` with the standard library include, and the agda-categories include
for that workload, in a fresh process. Pairs alternate build order and
every pair produced identical stdout, diagnostics, and exit status. macOS
`/usr/bin/time -lp` supplies user CPU time, retired instructions, and
maximum RSS. Other agents' builds kept the host load average between 40 and
110.

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 6 | 2,698.4 / 2,649.8 | 0.415 / 0.410 | 83.3 / 84.2 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 4 | 3,583.9 / 3,518.0 | 0.560 / 0.535 | 105.1 / 105.2 |
| agda-categories `Categories/2-Category.agda` | 2 | 24,220.1 / 24,125.2 | 2.975 / 2.970 | 300.9 / 310.9 |

The table reports medians. The standard-library checks retired 1.8% fewer
instructions, and their instruction ranges do not overlap. The
agda-categories check, dominated by quotation at this base, retired 0.4%
fewer. User CPU and RSS ranges overlap.

Every third of the 1,187 standard-library modules, 395 in all, was then
checked once with each build, base first, with up to ten checks running at
once. All 395 produced identical stdout, diagnostics, and exit status, and
their instructions summed to 962.8 G before and 951.5 G after, 1.18% fewer.

[Samples](samples.csv)
