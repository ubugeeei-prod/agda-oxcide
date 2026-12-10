# Intern lookup with shared word hashing

Compare the interner at `6e4d11d` with the word-hashing implementation using
the pinned OxCaml native compiler on Apple M5 Pro. Both executables link the
same release dependencies. Both compile the interner with `-O3` and the
corresponding native library interfaces available.

Each process preinterns one immutable spelling, warms 20,000 hits, and measures
a batch that checks each result has the original identity. Spelling byte `i`
is `(i * 31 + 17) land 255`. Two warmup pairs precede nine measured pairs per
length. Execution order alternates, and the checksum equals the batch size.

| Bytes | Hits per sample | Before CPU ns/hit | After CPU ns/hit |
| ---: | ---: | ---: | ---: |
| 4 | 1,000,000 | 13.51 | 13.34 |
| 12 | 1,000,000 | 21.93 | 15.43 |
| 64 | 500,000 | 127.05 | 31.25 |
| 1,024 | 60,000 | 2,602.88 | 571.28 |

Values are medians and cover the full `Intern.intern` hit path. Both sides
allocated 80 bytes per measured batch. A separate fixed-seed test built a
capacity-1,024 table containing all 720 permutations of `abcdef`; both
versions accepted all entries within the default collision limit.
[Raw samples](samples.csv)
