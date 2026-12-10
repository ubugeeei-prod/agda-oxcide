# UTF-8 validation by ASCII words

The same native harness links the baseline and candidate workspace libraries
from release builds. On an Apple M5 Pro, nine process pairs per workload
alternate order. Each process warms up three times and measures one batch with
process CPU time, wall time, and OCaml heap allocation. The host also ran other
development work. The [environment](environment.json) records iteration counts,
compiler version, and executable hashes. The [raw samples](samples.csv) retain
the process order and matching checksums.

Direct validation rotates eight prebuilt inputs per workload. ASCII bytes cycle
through the printable range. The URI inputs have an ASCII prefix and lengths
from 32 to 109 bytes. Dense Unicode repeats `λ例🦀`, while mixed text places
`∀ → λ 🦀` between ASCII spans. Early rejection puts an invalid byte in each
lane of the first word. Late rejection appends a truncated four-byte sequence
after a 256–263-byte ASCII prefix. The harness checks every input against
`String.is_valid_utf_8` before timing it.

The JSON workload renders an LSP publish-diagnostics object with an ASCII URI
and one ASCII diagnostic message. The harness checks each rendered object by
parsing it back before timing. Median CPU time falls from 2.75 µs to 1.69 µs
per render.

| Workload | Before CPU ns/op | After CPU ns/op | CPU speedup | Before wall ns/op | After wall ns/op |
| --- | ---: | ---: | ---: | ---: | ---: |
| ASCII, 0–7 bytes | 15.96 | 11.43 | 1.40× | 18.12 | 11.57 |
| ASCII URI | 258.68 | 18.79 | 13.77× | 286.31 | 19.23 |
| ASCII, 4 KiB | 14035.10 | 519.57 | 27.01× | 17902.33 | 550.80 |
| Dense Unicode | 977.53 | 720.19 | 1.36× | 1152.45 | 772.78 |
| Mixed text | 502.73 | 194.36 | 2.59× | 571.86 | 221.93 |
| Invalid first word | 19.06 | 13.92 | 1.37× | 24.78 | 16.02 |
| Truncated tail | 931.03 | 47.77 | 19.49× | 1056.17 | 49.36 |
| JSON diagnostic | 2745.66 | 1685.66 | 1.63× | 3481.40 | 1884.04 |

Every direct batch records 80 heap bytes of measurement overhead in both
builds. JSON rendering records 2,920 heap bytes per render plus the same fixed
batch overhead. The pinned compiler checks the candidate's strict
zero-allocation contract, and ARM64 disassembly shows one native load for
each eight-byte ASCII word.
