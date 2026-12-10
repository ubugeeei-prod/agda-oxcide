# Parse each CLI source once

Apple M5, macOS arm64, pinned OxCaml 5.4.0-ox9, Dune 3.22.2+ox, hyperfine
2.0.0. Both native executables were built with the repository's normal
`agx.exe` target and its `-O3` flags. The baseline was `5dbe03a`. Each
hyperfine run used a direct process, five warmups, and 28 samples per binary.
The HIR repeat used 40 samples in reverse order. The expanded HIR case
used 32 samples. All benchmark cases returned zero and matched both streams
byte for byte.

The identity case checks the owned identity fixture. The standard library
case checks the pinned `Data/Nat/Base.agda` with the standard library source
directory on its include path. The generated files contain `U0` through
`U599` or `U5999` in order, each with two lines of the form `U0 : Set₁` and
`U0 = Set`. Parallel checking passes the 600-definition file twice with
`--jobs 2`. The proof case appends `myId : (A : Set) -> A -> A` and
`myId = ?` to the 600-definition file. The formatting control runs
`fmt --check` on the 600-definition file.

| Workload | Before, ms | After, ms | Wall change | Instructions | Peak RSS, MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Identity | 1.95 ± 0.04 | 1.95 ± 0.04 | −0.3% | −0.4% | 4.98 → 4.91 |
| Standard library | 14.71 ± 0.34 | 14.47 ± 0.25 | −1.6% | −1.7% | 19.21 → 18.98 |
| Check, 600 definitions | 3.37 ± 0.14 | 3.03 ± 0.06 | −10.1% | −14.1% | 9.42 → 8.69 |
| Parallel check | 3.73 ± 0.21 | 3.62 ± 0.20 | −3.1% | −17.4% | 12.04 → 11.20 |
| HIR, 600 definitions | 3.76 ± 0.09 | 3.78 ± 0.73 | +0.4% | −12.0% | 9.78 → 9.09 |
| HIR, 600 definitions, reverse order | 3.52 ± 0.09 | 3.67 ± 0.46 | +4.3% | −13.0% | 9.78 → 9.09 |
| HIR, 6,000 definitions | 20.67 ± 0.30 | 18.25 ± 0.39 | −11.7% | −17.3% | 23.80 → 23.25 |
| Prove | 3.34 ± 0.08 | 2.98 ± 0.05 | −10.6% | −14.2% | 9.44 → 8.69 |
| Formatting control | 2.05 ± 0.06 | 2.03 ± 0.03 | −1.3% | 0.0% | 5.17 → 5.16 |

Times are means with sample standard deviations. The two short HIR batches
had large wall-time outliers. In a follow-up with 96 fresh-process pairs and
a balanced shuffled execution order, the median after-minus-before time was
−0.294 ms (95% percentile bootstrap interval −0.360 to −0.270 ms). That
measurement includes the Python subprocess launch and waits, and is only
compared within each pair.

[Hyperfine samples](samples.csv) · [Paired HIR samples](hir_pairs.csv)
