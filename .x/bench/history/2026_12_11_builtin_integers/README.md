# Builtin integers

Compare release builds of `d0b1ae9` and that revision plus
[decision 0259](../../../decisions/0259_check_builtin_integers.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

All 2,919 files retain their outcomes, with 602 accepted and zero
incomplete. `Data.Integer.Base` checks the builtin import and reaches
an unresolved instance in a with-expression at line 283.

Controls use three warmups and fifteen measured processes per lane
and order. Median instructions differ by less than 0.1% and median
peak RSS falls by 32–64 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.72 / 25.99 | 26.55 / 25.93 |
| `Function.Bundles` | 59.94 / 59.88 | 60.52 / 58.35 |
| `Algebra.Bundles` | 80.11 / 78.65 | 78.27 / 79.40 |

[Standard library samples](stdlib_samples.csv).
