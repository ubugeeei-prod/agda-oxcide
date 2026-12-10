# Compare source ranges by word

Compare the same release-profile workloads with scalar and word-at-a-time
range equality. Eleven process pairs alternate order per workload. Each
process performs three warmup batches and measures one batch. The
[environment](environment.json) records the iteration counts, executable
hashes, and OxCaml version. Checksums and work counters match within every
pair. The host ran other tasks during the experiment.

The 32-byte equality workload falls from 108.29 to 12.64 ns per operation by
median process CPU clock, with zero heap bytes per operation at this batch
size. The full-check workload has virtually the same median CPU time.
Lexing was slower in this suite. A separate lex-only control alternates seven
pairs with one warmup and 4,096 operations per batch. Its median CPU time is
141.1 µs before and 139.1 µs after.

Keep the [paired samples](samples.csv), [sample order](order.json), and the
[lex-only control](lex_control.csv).

| Workload | Before wall ns/op | After wall ns/op | Before CPU ns/op | After CPU ns/op | CPU time ratio | Before GC bytes/op | After GC bytes/op |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| source_equal | 389.95 | 17.64 | 108.29 | 12.64 | 8.57× | 0.000 | 0.000 |
| source_copy | 73.35 | 72.33 | 19.40 | 18.51 | 1.05× | 64.000 | 64.000 |
| check_changed | 22233.68 | 19544.78 | 7073.97 | 6910.16 | 1.02× | 19860.020 | 19860.020 |
| agda_lex | 531535.89 | 445970.21 | 136025.39 | 145972.66 | 0.93× | 277848.156 | 277848.156 |
| agda_parse | 441830.24 | 560787.92 | 169880.86 | 169246.09 | 1.00× | 214104.156 | 214104.156 |
| agda_check | 3491486.16 | 3386657.23 | 948312.50 | 948089.84 | 1.00× | 2165448.313 | 2165448.313 |
