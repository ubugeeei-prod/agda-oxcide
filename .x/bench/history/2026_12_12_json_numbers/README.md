# JSON numbers, literals and array traversal

The [earlier container trial](../2026_12_12_text_optimization/README.md)
reduced allocation but showed slower wall times for a numeric array and,
in one repeat, a formatted object. This trial starts from that parser at
`bac19325` and measures fresh `Json.parse` calls on an Apple M2 Max, macOS
arm64, pinned OxCaml 5.4.0+ox.

## Method

Use [the comparison probe](measure.patch) with the [earlier build procedure](../2026_12_12_text_optimization/README.md#reproduce-the-comparison),
substituting the baseline above and the new parser for the two modules.
The probe measures both elapsed and process CPU time in one run. The
optional arguments select input names. Both variants use the same immutable
inputs, default limits and fresh results in one native executable.
Each batch follows a full major collection. The first parser alternates
between pairs. The CSV files contain eleven pairs after discarding two
warm-up pairs. Times are nanoseconds per parse. Allocation counts include
amortized counter overhead. The fixed ten-value table is initialized once
before timing. Input construction and rendering are also outside timing.

The probe checks equal rendered bytes before timing each input. It compares
rendered output, failure offset and message, or limit exhaustion over all
prefixes of five examples, at node budgets 0–28 and depth budgets 0–5.
It also compares all 111,111 strings of length zero through five from a
ten-byte alphabet of digits, signs, exponent letters, dot, space and NUL.
Each position in `true`, `false` and `null` is tested with truncation and
all 256 next bytes inside an array.

## Staged trials

* [Digit runs](scan.csv) reduced median elapsed time on 50,000 repeated
  integers by 22.5% and on mixed signed integers by 22.8%.
* [Sharing single digits](single.csv) reduced the simulated semantic token
  response by 62.5% against the baseline. Null alone was 7.3% slower.
* [Reusing literal dispatch](literal.csv) improved null by 16.2% against
  the baseline. The wide numeric array used 22.9% less CPU time but took
  7.0% longer in elapsed time. Wide objects took 1.9% longer.
* [Processing array elements in pairs](pairs.csv) reduced the numeric
  array median by 24.6% against the baseline. A [direct comparison with
  the preceding stage](pairs_only.csv) isolated another 3.3% reduction
  on the repeated integers and 7.7% on the token response. Mixed integers
  were effectively flat. Booleans and the formatted object took 1.0% and
  0.8% longer, respectively.

## Final measurements

[All workloads](samples.csv) and a [second run on a subset](repeat.csv)
compare the final implementation to `bac19325`. Columns show medians over
batches. The CPU and repeat percentages compare independent medians to the
corresponding baseline in each run. A negative percentage means a reduction.

| Input | Elapsed before | Elapsed after | CPU change | Allocated bytes before → after | Repeat elapsed change |
| --- | ---: | ---: | ---: | ---: | ---: |
| Null | 24.98 ns | 20.00 ns | −16.2% | 0 → 0 | −15.5% |
| 50,000 booleans | 1.694 ms | 1.237 ms | −24.8% | 1,200,018 → 1,200,018 | −20.9% |
| Empty object | 15.07 ns | 14.60 ns | −7.0% | 0 → 0 | — |
| Singleton object | 98.28 ns | 60.17 ns | −34.7% | 112 → 80 | — |
| Document change | 741.0 ns | 724.4 ns | −4.7% | 832 → 800 | −4.1% |
| 1,000 diagnostics | 1.051 ms | 0.888 ms | −20.6% | 896,505 → 736,505 | −24.2% |
| 50,000 copies of 123 | 4.854 ms | 3.612 ms | −24.7% | 2,800,018 → 2,800,018 | −24.6% |
| Integers −25,000 to 24,999 | 4.500 ms | 3.293 ms | −26.1% | 2,800,018 → 2,799,698 | −22.3% |
| 10,000 synthetic token tuples | 3.891 ms | 1.309 ms | −65.4% | 2,800,098 → 1,520,098 | −65.1% |
| 25,000 signed fractions with exponents | 2.830 ms | 1.937 ms | −30.6% | 1,600,019 → 1,600,019 | — |
| 8,192-digit integer | 27.99 µs | 14.91 µs | −42.1% | 16 → 16 | — |
| 8,192 spaces before null | 20.39 µs | 19.27 µs | +0.7% | 0 → 0 | — |
| Formatted object | 624.65 ns | 262.77 ns | −28.5% | 352 → 288 | −27.2% |
| 40,000 fields | 4.326 ms | 3.849 ms | −5.3% | 2,560,018 → 2,560,018 | −15.4% |

The shared machine was busy during the runs. In particular, the first
formatted object baseline took 625 ns elapsed but 308 ns of CPU time.
Its repeat used 288 ns of CPU time before and 223 ns after. The whitespace
control used 0.7% more CPU time. These comparisons cover parsing only.

## Comparing against the original parser

[A separate run](original.csv) used `e3b39e6c` from before the container
change as the baseline in the same executable as the final parser. It
rechecked the two earlier regressions directly.

| Input | CPU before → after | Elapsed before → after | Bytes before → after |
| --- | ---: | ---: | ---: |
| 50,000 copies of 123 | 3.886 → 2.915 ms | 4.169 → 3.118 ms | 4,000,066 → 2,800,018 |
| Formatted object | 381.46 → 246.80 ns | 754.00 → 380.80 ns | 616 → 288 |
