# Monomorphic equality in mixfix resolution

Compare `948e5f7` with the same checkout after replacing two polymorphic
equality tests in [`Mixfix.resolve_plain`](../../../../lib/mixfix/mixfix.ml).
Both use the pinned OxCaml `5.4.0-ox9` development build of
`agda-oxcide/bin/agx.exe` on an Apple M5 Pro with macOS 26.4.1. The
standard library is pinned at `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

A CPU sample of four repeated standard-library checks attributed 107
samples (1.5%) to `compare_val` through `caml_equal` and `caml_compare`.
The largest callers were `stops` and the opening-side test in the mixfix
resolver. A compiled probe confirmed that the compiler calls `caml_equal`
for equality on `string option` and on the `side` variant, which has a
non-constant constructor, while `= None` and `= []` become immediate
comparisons. `stops` also allocated an option for every token it tested.
The change compares the awaited spelling with `String.equal` and matches
the sides directly.

Each observation runs `agx check --jobs 1 --diagnostics compact --color
never --include <stdlib/src>` in a fresh process. Pairs alternate build
order, and every pair produced identical stdout, diagnostics, and exit
status. macOS `/usr/bin/time -lp` supplies user CPU time, retired
instructions, and maximum RSS. The host load average was above 50 from
other builds, so wall time is not comparable and is retained only in the
samples. Retired instructions are the primary metric.

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 8 | 4,026.9 / 3,964.9 | 0.515 / 0.505 | 95.0 / 94.7 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 6 | 5,347.1 / 5,298.5 | 0.750 / 0.735 | 110.6 / 110.7 |

The table reports medians. The single-module check retired 1.5% fewer
instructions, and its sample ranges do not overlap (4,013.9–4,045.6 M
before, 3,956.8–3,982.3 M after). The three-module check retired 0.9%
fewer. The user CPU ranges overlap. Peak RSS is unchanged.
[Samples](samples.csv)
