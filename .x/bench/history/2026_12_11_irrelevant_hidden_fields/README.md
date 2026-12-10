# Implicit and instance fields marked irrelevant

[Decision 0277](../../../decisions/0277_parse_irrelevant_hidden_fields.md)
allows the irrelevance marker on both forms of hidden field in record
signatures. The colocated proof checks with Agda 2.8.0 and agx. The
previous agx reports an invalid declared name at the marker.

`Data.Nat.Divisibility.Core` checks all 12 declarations. The pinned corpus
accepts 623 of 2,919 files, with zero incomplete results and every previous
success retained. The standard library now checks 575 of 1,187 modules.
The first diagnostic for 135 standard-library files is now the instance
search in a local definition in `Data.Nat.DivMod`.

The baseline is `6a85ef2`. Release builds use OxCaml 5.4.0-ox9 and Dune
3.22.2 on an Apple M2 Max with macOS 26.6.2. Each order uses three warmups
and fifteen measured processes per lane. Median instructions differ by
less than 0.1% and median peak RSS differs by one 16 KiB page.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.72 / 26.75 | 26.54 / 26.75 |
| `Function.Bundles` | 59.55 / 59.40 | 58.53 / 59.10 |
| `Algebra.Bundles` | 78.90 / 80.07 | 79.79 / 80.04 |

[Standard-library samples](stdlib_samples.csv)
