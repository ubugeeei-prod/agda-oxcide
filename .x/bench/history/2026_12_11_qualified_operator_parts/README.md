# Multi-part qualified operators

Compare the release build of `f50f91d` with that revision plus
[decision 0218](../../../decisions/0218_qualified_operator_delimiters.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All previous acceptances remain. The corpus adds 31 standard library
modules, with 439 of 1,187 standard-library files and 477 of 2,919 files
overall. Every check finishes. New passes include
`Data.List.Relation.Unary.Any` with 17 definitions and
`Data.Vec.Membership.Setoid` with 21.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in forward and reverse order. Each pair
shows baseline and candidate median wall time in ms.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.59 / 26.75 | 27.40 / 27.67 |
| `Function.Bundles` | 59.03 / 59.98 | 58.93 / 59.66 |
| `Algebra.Bundles` | 76.62 / 76.39 | 77.20 / 76.66 |

Median instructions differ by at most 0.06% on `Data.Nat.Base`
and `Function.Bundles` and fall by 0.59–0.60% on `Algebra.Bundles`.
The median peak RSS for `Algebra.Bundles` falls from 29.55 to
29.03 MiB in both orders.

[All 180 samples](samples.csv)
