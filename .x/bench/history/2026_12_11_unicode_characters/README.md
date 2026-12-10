# Unicode character builtins

Compare release builds of `0ed5b54` and that revision plus
[decision 0261](../../../decisions/0261_classify_and_display_unicode_characters.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

`Data.Char.Base` checks and reports five definitions. It is the only changed
outcome across 2,919 files. The standard library accepts 559 of 1,187, and the
combined corpus accepts 604. Both runs have zero incomplete results. The
colocated proofs also check with Agda 2.8.0. The packed tables pass an
exhaustive comparison over all 1,114,112 code points with GHC 9.10.3, and compile
with a strict zero-allocation contract.

Controls use three warmups and fifteen measured processes per lane and
order. Median instructions differ by less than 0.1% and median peak RSS by
at most 32 KiB. The second `Data.Nat.Base` order is 3% slower and the first
is 1.3% faster, with nearly identical instruction counts.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.54 / 26.20 | 26.03 / 26.80 |
| `Function.Bundles` | 59.00 / 58.27 | 59.44 / 59.01 |
| `Algebra.Bundles` | 78.69 / 78.34 | 78.48 / 78.34 |

[Standard library samples](stdlib_samples.csv).
