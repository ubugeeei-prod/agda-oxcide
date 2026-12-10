# Repeated string splits

[Decision 0265](../../../decisions/0265_share_string_suffixes.md) reduces
`primStringUncons` by decoding one scalar and sharing the remaining bytes.
Compare it with an implementation of the same primitive that copies the tail
on every call. A recursive Agda function strips 1,024, 4,096, or 8,192 ASCII
characters before returning the suffix. The short suffix is `猫`. The long
suffix is `猫` followed by 65,536 `x` bytes. Each file proves the exact suffix
by reflexivity and both implementations accept it.
The pinned corpus preserves all 2,919 outcomes, with 604 accepted files and
zero incomplete results.

The two agx release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2, with
`agx check --max-steps 1000000000 FILE`. Agda 2.8.0 also checks the long
case from source with `--no-libraries --ignore-interfaces -i DIR`. All runs
use an Apple M2 Max with macOS 26.6.2 and three warmups before fifteen
samples per lane and order.

| Splits | Suffix | Forward median ms, copying / shared | Reverse median ms, copying / shared | Peak MiB, copying / shared |
| ---: | --- | ---: | ---: | ---: |
| 1,024 | Short | 5.90 / 5.82 | 5.93 / 5.72 | 8.55 / 8.08–8.09 |
| 4,096 | Short | 9.41 / 6.95 | 9.00 / 7.12 | 20.11 / 13.03 |
| 8,192 | Short | 19.66 / 8.14 | 20.96 / 8.67 | 31.61 / 19.56–19.58 |
| 8,192 | Long | 255.91 / 8.36 | 256.97 / 8.30 | 15.97 / 19.86 |

The long-suffix proof executes 3,380M versus 59.7–59.8M median instructions.
The shared representation completes that proof 30.6–30.9 times faster than
the copying implementation and 23.1–23.4 times faster than Agda 2.8.0.
Agda's medians are 192.03–195.88 ms and 84.92 MiB peak RSS.

[Split samples](samples.csv)

Standard library controls compare `d0bc442` with the same revision plus the
shared representation. Their median instruction counts differ by less than
0.1%, and median peak RSS grows by at most 96 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.58 / 26.38 | 26.28 / 26.11 |
| `Function.Bundles` | 60.66 / 59.15 | 59.28 / 58.32 |
| `Algebra.Bundles` | 80.23 / 79.81 | 79.37 / 79.02 |

[Standard library samples](stdlib_samples.csv)
