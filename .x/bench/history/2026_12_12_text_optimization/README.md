# JSON container parsing on Apple M2 Max

Compare `e3b39e6c` and the revised parser in the same process on macOS arm64.
Each call parses a fresh value from an immutable string using the public
`Json.parse` entry point and default limits. Input construction, checking
output and formatting results are outside timing. A full major collection
precedes each batch. Each pair alternates which parser runs first.
Discard two warm-up pairs and take each column's median over eleven pairs.

## Reproduce the comparison

Apply [the probe](measure.patch) at the repository root. Copy the baseline
`lib/json/json.ml` and `json.mli` to `.tools/baseline.ml` and
`.tools/baseline.mli`, then the revised versions to `.tools/candidate.ml`
and `.tools/candidate.mli`. Build the two text libraries in the Dune
release profile. Compile the two interfaces and implementations and the
probe together using the pinned OxCaml 5.4.0+ox native compiler with
`-w -40 -g -no-alias-deps -O3 -zero-alloc-check all -alert @unsafe_multidomain`.
Link `unix.cmxa`, `utf8.cmxa` and `build.cmxa` in that order. For the CPU
trial replace both calls to `Unix.gettimeofday` with `Sys.time`.

The probe checks byte-identical rendered output for every timed input.
It also compares the rendered value, malformed byte offset and message,
or resource exhaustion for every prefix of a diagnostic, a mixed array
with duplicate keys and two malformed inputs, at node budgets 0–28
and depth budgets 0–5.

## Earlier trials

* [Building lists directly](first.csv) saved allocation but took 6.0%
  longer on a document change and 6.9% longer on a singleton object.
* [Returning the next byte from the whitespace loop](next.csv) reduced
  the document change median by 5.5% against the original parser.
* [Moving whitespace off the common path](fast.csv) kept those gains.
  [Adding whitespace workloads](whitespace.csv) showed a 1.8% regression
  on a formatted object. The final version passes the first byte to the
  scanner so that it need not load it again.

## Final results

[Process CPU time](cpu.csv) and allocated bytes per parse, rounded to
the nearest byte. Allocation includes the amortized cost of reading the
counters. The two right columns compare median elapsed times from the
[first run](samples.csv) and a [repeat](replicate.csv) on a shared host.
Negative values indicate a reduction.

| Input | CPU before | CPU after | Bytes before | Bytes after | Elapsed | Repeat |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Null | 21.38 ns | 18.17 ns | 0 | 0 | −14.9% | +1.4% |
| Empty object | 18.42 ns | 16.90 ns | 48 | 0 | −13.9% | −45.2% |
| Singleton object | 107.53 ns | 97.12 ns | 184 | 112 | −6.9% | +0.9% |
| Document change | 792.39 ns | 726.85 ns | 1,288 | 832 | −9.5% | +2.1% |
| 1,000 diagnostics | 1.083 ms | 0.987 ms | 1,328,769 | 896,505 | −4.6% | −4.1% |
| 50,000 numbers | 4.438 ms | 4.297 ms | 4,000,066 | 2,800,018 | +1.9% | +5.7% |
| 8,192 spaces before null | 27.19 µs | 20.56 µs | 0 | 0 | −38.9% | −45.8% |
| Formatted object | 393.43 ns | 357.10 ns | 616 | 352 | −0.8% | +11.1% |
| 40,000 fields | 4.104 ms | 3.687 ms | 3,520,066 | 2,560,018 | −11.9% | −22.1% |

The wide numeric array took longer in both wall-clock runs. Small messages
also varied between runs. The sustained benefit is less allocation for
every container workload, including 35% less for the document change and
33% less for the diagnostic batch. Both elapsed runs improved on diagnostic
batches and wide objects. These numbers cover parsing only.
