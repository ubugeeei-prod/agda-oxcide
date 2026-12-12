# Rendering quoted JSON strings

The baseline is `dd052f76`. Both implementations return a fresh string and
use [the same two-pass traversal](../2026_12_12_json_render/README.md).
Compare them in one native process on Apple M2 Max, macOS arm64, pinned
OxCaml 5.4.0+ox.

## Method

Apply [the probe](measure.patch) and use the [paired build procedure](../2026_12_12_text_optimization/README.md#reproduce-the-comparison)
with this baseline and the revised `lib/json` source, omitting `build.cmxa`.
Run from the repository root to read `lib/json/json.agda` as a source
payload. The default measures all renders. Pass `--parse` followed by
input names for the parser controls.

The probe checks byte equality for every timed output and 10,000 seeded
strings including escapes and multibyte scalars. It compares outputs,
UTF-8 errors, capacity errors and resource exhaustion on all 256 byte
values after 0–16 ASCII bytes, both as strings and as nested keys and
values. The timed batches exclude input construction and verification.
A full major collection precedes each batch. Alternate the first variant
and discard two warm-up pairs. The CSV files contain eleven measured pairs
per input in nanoseconds and allocated bytes per call.

## Trials

* [Forcing the traversal to inline](specialized.csv) reduced diagnostic
  rendering time by 7% but increased the singleton object time by 9.1%.
* [Charging plain strings together with their quotes](quoted.csv) improved
  the singleton by 6.6% against the baseline. [Scanning validated Unicode
  bytes in words](validated.csv) improved dense Unicode by 25.9% but
  increased the path workload by 7.6%.
* [Writing escape pairs directly](pairs.csv) helped short escapes. Null
  took 7.6% longer. [Sharing the traversal](shared.csv) restored the null
  result but paths still took 6.4% longer.
* [Short copies](short.csv) cover one and two bytes. [Adding four and
  eight bytes](words.csv) also improved token output. The [shared
  traversal](shared_words.csv) retained the short copies with a smaller
  compiled object than the forced inline version.

## Final renderer

[Final paired samples](samples.csv) give column medians. Allocations were
unchanged in every case. The long plain ASCII control took 0.4% longer.
These are rendering times, excluding editor transport.

| Output | Elapsed before | Elapsed after | CPU change | Allocated bytes |
| --- | ---: | ---: | ---: | ---: |
| Null | 43.08 ns | 41.14 ns | −4.4% | 16 |
| Short word | 58.48 ns | 50.68 ns | −13.2% | 16 |
| Singleton object | 96.93 ns | 78.15 ns | −19.3% | 24 |
| Document change | 807.32 ns | 738.88 ns | −8.4% | 184 |
| 1,000 diagnostics | 670.08 µs | 596.00 µs | −11.1% | 122,122 |
| Hover | 841.94 ns | 691.54 ns | −17.9% | 184 |
| 1,000 completions | 326.83 µs | 286.02 µs | −12.5% | 75,049 |
| Agda source | 68.23 µs | 46.45 µs | −31.9% | 20,904 |
| Paths with backslashes | 635.13 µs | 585.52 µs | −7.8% | 90,129 |
| 10,000 token tuples | 952.46 µs | 846.37 µs | −11.1% | 110,026 |
| 10,000 objects | 763.80 µs | 614.00 µs | −20.1% | 100,020 |
| 128 KiB ASCII | 102.45 µs | 102.84 µs | +0.4% | 131,089 |
| Mixed text | 216.41 µs | 208.93 µs | −3.5% | 133,137 |
| Dense Unicode | 231.19 µs | 175.04 µs | −24.3% | 98,321 |
| Short escapes | 205.35 µs | 154.93 µs | −24.7% | 32,785 |
| Control bytes | 273.55 µs | 270.26 µs | −1.1% | 98,321 |

## Parser controls

The [first](parse.csv) and [second](parse_guard.csv) shared-scanner trials
showed a 5.3% and 4.4% elapsed increase on mixed input. The final version
leaves the parser source unchanged. Its [comparison](parse_final.csv)
showed a 10.6% increase on mixed input and 6.1% on diagnostics. A
[repeat](parse_repeat.csv) measured 3.9% and 0.05%. The [negative control](parse_control.csv),
compiling two copies of the baseline with the same module names, measured
4.4% and 0.55%, and a 14.6% reduction on Agda source. These results do
not isolate a change in parser speed.
