# Text index construction through LSP

Apple M2 Max, macOS arm64, pinned OxCaml 5.4.0+ox, Dune release profile.
The baseline is `ab843df8`. Each variant ran five fresh LSP sessions per
workload, alternating which variant ran first. In each session the client
opened `IndexProbe.agda`, discarded five revisions, then measured 40
revisions. Each measurement includes the full `didChange` round trip and
the subsequent `documentSymbol` round trip. The result below is the median
of the five session medians.

| Document | Source bytes | Before | After |
| --- | ---: | ---: | ---: |
| One long printable ASCII comment | 265,056 | 3.1915 ms | 1.5518 ms |
| 1,500 short mixed Unicode and ASCII comment lines | 51,056 | 0.9371 ms | 0.7580 ms |
| One dense Unicode comment | 88,056 | 1.3983 ms | 1.3733 ms |

The sources start with `module IndexProbe where` and end with the definition
`value : Set₁` and `value = Set`. The long comments repeat
`keep source bytes intact ` 10,600 times or `λβ😀` 11,000 times. The short
lines repeat `-- αβγ 😀 supplementary line` followed by LF. Every revision
alternates one byte at the end of the comment block. Diagnostics were empty
and the full versioned diagnostics and symbol replies, including UTF-16
ranges, were byte-identical between variants.

[Paired samples](samples.csv)

The initial version ran the printable scanner in both construction passes.
Its dense Unicode workload was slower, 1.5926 ms against a 1.4133 ms
baseline. Counting line endings with the two-byte word search avoids that
cost in the first pass.
