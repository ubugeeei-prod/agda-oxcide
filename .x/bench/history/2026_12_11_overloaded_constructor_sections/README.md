# Inference for overloaded constructor sections

Compare release builds of `219125d` and that revision plus
[decision 0228](../../../decisions/0228_overloaded_constructor_sections.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus now accepts 505 of 2,919 files and 467 of 1,187 standard library
files. It keeps all previous acceptances and completes every check. The 28
newly accepted modules include `Data.Nat.Properties`,
`Data.Vec.Relation.Unary.All`, and `Algebra.Operations.Semiring`. Agda 2.8.0
also checks the pinned source of `Data.Nat.Properties` independently.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.04% and median peak RSS differences stay below 0.07 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.24 / 26.55 | 26.38 / 27.00 |
| `Function.Bundles` | 58.80 / 59.43 | 58.75 / 59.49 |
| `Algebra.Bundles` | 75.78 / 75.57 | 75.95 / 76.89 |

[All 180 samples](samples.csv)

## Fresh checks of Data.Nat.Properties

Both tools accept `Data.Nat.Properties` from standard library v2.4 at
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`. The native checker is the
release build of `7f90176`. Run each command from the repository root with a
warm filesystem cache. Agda 2.8.0 checks the standard library from source
with `--ignore-interfaces`. Each order records three fresh processes per
checker.

```sh
src=.x/fixtures/git/standard_library/src
agx check --include "$src" "$src/Data/Nat/Properties.agda"
agda -v0 --no-libraries --ignore-interfaces -i "$src" "$src/Data/Nat/Properties.agda"
```

| Order | agx wall | Agda wall | agx CPU | Agda CPU | agx peak RSS | Agda peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| agx first | 412.14 ms | 43.013 s | 410.32 ms | 43.007 s | 91.14 MiB | 1,021.36 MiB |
| Agda first | 424.38 ms | 43.014 s | 421.71 ms | 42.934 s | 91.13 MiB | 1,021.64 MiB |

The agx median is 101–104× faster on this module and its imports. Retired
instructions are 3.74–3.75 billion for agx and 366.36–366.46 billion for
Agda. Peak RSS is around one eleventh of Agda's in both orders.

[All 12 source-check samples](nat_properties_samples.csv)
