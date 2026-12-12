# JSON rendering on Apple M2 Max

Compare `a32491f9` with the revised `Json.render` on macOS arm64, pinned
OxCaml 5.4.0+ox. Each call returns a fresh owned string from an immutable
value. The fixed control escape table is initialized once at module load.
Input parsing and output comparison happen outside the timed batches.

## Method

Apply [the probe](measure.patch) at the repository root. Follow the
[paired build procedure](../2026_12_12_text_optimization/README.md#reproduce-the-comparison)
with the baseline above and the revised source. The baseline still needs
the text builder. The probe measures CPU and elapsed time together. Run
without arguments for all inputs, or pass input names to select a subset.

The probe compares each result byte for byte to its expected JSON.
For prefixes of 0–16 ASCII bytes followed by each of 256 byte values
and a supplementary character, it also compares rendering as a string
and as an object with the string as both key and nested value. It compares
successful outputs, UTF-8 offsets and messages, exhausted limits, and
invalid arguments. The checks vary output budgets from 0 to 40 bytes,
node budgets from 0 to 6, depth budgets from 0 to 2, and include an
impossible capacity.

Each batch follows a full major collection. Pair order alternates, with
two warm-up pairs discarded. The CSV files contain eleven measured pairs
per input, in nanoseconds and allocated bytes per render. The table gives
the median of each column, including amortized counter overhead.

## Trials

* [Reusing the ASCII scanner and walking sibling lists directly](prefix.csv)
  reduced allocations for a batch of diagnostics from 1,649,378 to
  384,218 bytes. Rendering null took 17.0% longer, the singleton object
  took 12.3% longer and the token array took 2.1% longer.
* [Counting before writing](exact.csv) reduced the diagnostics allocation
  to 122,122 bytes and eliminated those slowdowns. Text with sparse Unicode
  and escapes still took 11.5% longer than the baseline.
* [Resuming the ASCII scan](spans.csv) after each escape or validated
  non-ASCII scalar reduced mixed-text time by 31.4% from the baseline.

## Final results

[Raw final samples](samples.csv) include the complete render operation
with both traversals and publication of the result. These times exclude
JSON-RPC framing and transport.

| Output | Elapsed before | Elapsed after | CPU change | Allocated bytes before → after |
| --- | ---: | ---: | ---: | ---: |
| Null | 50.48 ns | 42.87 ns | −15.1% | 600 → 16 |
| Short word | 92.50 ns | 57.50 ns | −38.1% | 688 → 16 |
| Singleton object | 126.15 ns | 89.46 ns | −29.1% | 792 → 24 |
| Document change | 1,091.98 ns | 818.84 ns | −25.0% | 2,208 → 184 |
| 1,000 diagnostics | 908.76 µs | 676.78 µs | −25.5% | 1,649,378 → 122,122 |
| 10,000 token tuples | 1,232.26 µs | 949.14 µs | −22.9% | 372,570 → 110,026 |
| 10,000 objects | 1,038.21 µs | 753.45 µs | −27.4% | 3,082,380 → 100,020 |
| 128 KiB ASCII | 394.12 µs | 100.33 µs | −74.6% | 525,009 → 131,089 |
| Mixed Unicode, ASCII and line feeds | 690.05 µs | 475.59 µs | −31.2% | 657,745 → 133,137 |
| Dense Unicode | 431.74 µs | 276.77 µs | −36.0% | 393,937 → 98,321 |
| Short escapes | 384.78 µs | 218.14 µs | −43.3% | 164,145 → 32,785 |
| Control bytes | 453.38 µs | 281.05 µs | −38.0% | 360,769 → 98,321 |
