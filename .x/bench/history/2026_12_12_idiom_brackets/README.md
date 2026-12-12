# Parsing and checking idiom brackets

Compare `3c39f20c` with the [idiom alternative implementation](../../../decisions/0647_expand_idiom_alternatives.md)
on an Apple M5 with macOS 26.6.2. Both native executables use the same
pinned OxCaml switch and Dune profile. Discard three warmup runs and
report the medians of 19 fresh checker processes for each build,
alternating their order. Measure peak RSS with `/usr/bin/time -l`.

The generated module checks 512 equalities of the form
`⦇ suc n ⦈ ≡ n + 1` at concrete natural numbers with an identity `pure`.
Both executables return identical stdout on all three files.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Single idiom brackets | 514 | 8.95 / 8.76 | 18,160 / 18,176 |
| `Data.Nat.Base` | 77 | 22.52 / 22.95 | 22,032 / 22,032 |
| `Function.Bundles` | 1,021 | 38.63 / 38.53 | 29,328 / 29,328 |
