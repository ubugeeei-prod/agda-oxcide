# Packed flags for dependent coverage

The common flags probe allocates a set, marks one of its final three slots,
checks emptiness, and removes the bit. It compares the boolean array and packed
set using the same positions and verifies the checksum. Eleven alternating
process pairs use Apple M5 Pro and release OxCaml 5.4.0-ox9. Heap bytes per
operation exclude the fixed 80-byte batch measurement cost.

| Capacity | Array CPU ns/op | Packed CPU ns/op | Array heap bytes/op | Packed heap bytes/op |
| ---: | ---: | ---: | ---: | ---: |
| 3 | 27.04 | 14.33 | 32 | 24 |
| 133 | 213.37 | 28.64 | 1072 | 64 |
| 65536 | 97220.00 | 1806.67 | 524296 | 8232 |

The CLI fixtures differ in telescope width. Each function covers the missing
branch using a constructor pattern discarded from the current branch. The
narrow source checks 804 definitions. The wide source checks 32 and places 130
Boolean arguments before the dependent ones. Both executables report the same
counts for every file. The wide fixture also checks with upstream Agda 2.8.0.

Eleven fresh-process pairs checked one file per process. Their median wall
times were 52.47 ms array and 59.13 ms packed on the narrow case, and 49.54 ms
array and 53.36 ms packed on the wide case. The wall ranges overlap in both
cases.

The longer control checks 16 copies of the same input sequentially per process
with `--jobs 1`. Seven pairs alternate order. The table records medians across
the processes.

| Fixture | Array wall ms | Packed wall ms | Array CPU s | Packed CPU s | Array instructions | Packed instructions | Array RSS MB | Packed RSS MB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Narrow | 589.95 | 596.85 | 0.53 | 0.52 | 5492707493 | 5492129931 | 34.46 | 34.65 |
| Wide | 550.35 | 555.71 | 0.50 | 0.50 | 4788040285 | 4793308428 | 24.56 | 26.00 |

Narrow wall times span 563.93–634.66 ms with the array and 553.58–636.04 ms
with packed flags. Wide RSS spans 23.35–26.02 MB with the array and
23.30–26.85 MB with packed flags. The host ran other work during sampling.

[Flags samples](flags.csv), [fresh CLI samples](check.csv),
[batched CLI samples](check_batch.csv), and [environment](environment.json)
retain ordering, counts, and input and executable hashes.
