# Resuming ASCII runs during UTF-8 validation

Compare `df483268` to the revised `Utf8.valid` in one native process on an
Apple M2 Max, macOS arm64, pinned OxCaml 5.4.0+ox. The earlier [ASCII
prefix trial](../2026_12_10_utf8_ascii/README.md) explains the original
word scanner.

## Method

Apply [the probe](measure.patch) from the repository root. Copy the
baseline and revised `lib/text_utf8/utf8.ml` and `utf8.mli` into
`.tools/` as `baseline` and `candidate` with their respective extensions.
Copy `lib/json/json.ml` and `json.mli` from `df483268` as `before_json` and
`after_json`, changing only the `Utf8.` references in the copies to
`Baseline.` and `Candidate.` respectively. Compile interfaces and
implementations in dependency order with `ocamlopt.opt -w -40 -g
-no-alias-deps -O3 -zero-alloc-check all -alert @unsafe_multidomain
-I +unix -I .tools`. Link `unix.cmxa`, `baseline.cmx`, `before_json.cmx`,
`candidate.cmx`, `after_json.cmx` and `measure.ml` in that order. Run at
the repository root so the probe reads the same `lib/json/json.agda`.

Direct validation rotates eight immutable inputs and checks every result
against `String.is_valid_utf_8`. Most cases vary the ASCII prefix by
zero through seven bytes. The JSON tests render a fresh owned protocol
object string. Each variant's bytes must match the other's before timing,
and parsing those bytes must recover the input. Construction and validation
of the workload are outside timing. Each batch follows a major collection.
Two warm-up pairs precede eleven recorded pairs in alternating order.
Each CSV row includes elapsed and CPU nanoseconds per call, allocated
bytes per call and a shared checksum.

## Candidates

* [Restarting after each scalar](restart.csv) improved mixed text but
  increased dense Unicode elapsed time by 8.3% and dense JSON by 14.9%.
* [Grouping consecutive non-ASCII scalars](dense.csv) reduced dense
  validation time by 9.9% against the baseline. Dense JSON still took
  6.1% longer.
* [Tail recursion](recursive.csv) tests the next byte before choosing the
  scanner. Dense validation took 22.4% less time than the baseline.
* [Checking the non-ASCII width](width.csv) let the inlined decoder
  discard its payload. Dense validation took 35.8% less time.
* [Scanning four words together](four_words.csv) improved 4 KiB ASCII
  inputs by 44.6%. Short alternating runs improved less than in the
  preceding trial, 15.4% against the baseline compared with 23.7%.

## Final measurements

[Final samples](samples.csv) give the following column medians. The
direct batches allocated only 80 bytes of measurement overhead each.
The public strict zero-allocation check passes. The four JSON cases
allocated 1,088, 4,208, 4,656 and 4,144 bytes per call, respectively, in
both builds before counter overhead. The ASCII JSON control bypasses
`Utf8.valid` and remained effectively unchanged.

| Workload | CPU before | CPU after | Elapsed before | Elapsed after |
| --- | ---: | ---: | ---: | ---: |
| ASCII, 0–7 bytes | 11.21 ns | 8.94 ns | 11.23 ns | 8.94 ns |
| ASCII URI | 19.32 ns | 15.35 ns | 19.34 ns | 15.41 ns |
| ASCII, 4 KiB | 464.72 ns | 257.24 ns | 464.76 ns | 257.48 ns |
| Lambda followed by 4 KiB ASCII | 8.575 µs | 0.261 µs | 8.575 µs | 0.262 µs |
| Dense Unicode | 7.560 µs | 4.752 µs | 7.568 µs | 4.755 µs |
| Mixed text | 9.075 µs | 1.071 µs | 9.079 µs | 1.071 µs |
| JSON Agda source | 46.833 µs | 7.821 µs | 47.049 µs | 7.826 µs |
| Short alternating runs | 9.301 µs | 7.845 µs | 9.316 µs | 7.850 µs |
| Invalid first word | 15.95 ns | 11.38 ns | 15.95 ns | 11.39 ns |
| Truncated tail after mixed text | 9.079 µs | 1.084 µs | 9.082 µs | 1.085 µs |
| JSON diagnostic message | 4.595 µs | 2.758 µs | 4.607 µs | 2.760 µs |
| JSON mixed text | 15.036 µs | 6.999 µs | 15.053 µs | 7.010 µs |
| JSON dense Unicode | 14.535 µs | 11.892 µs | 14.552 µs | 11.905 µs |
| JSON ASCII control | 3.552 µs | 3.552 µs | 3.553 µs | 3.554 µs |
