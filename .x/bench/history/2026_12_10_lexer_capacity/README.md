# Bound token storage by source bytes

Compare the pinned OxCaml release builds of the same source workloads.
Eleven process pairs alternate order for each workload. Each process
performs three warmup batches and measures one batch. Results and document
work counters match. The [environment and hashes](environment.json) record
the version, executable identities, and batch sizes.

The small fresh checks allocate 316 fewer heap bytes per operation. The
128-definition check saves 4,848 bytes. Median CPU time is slightly higher
for lexing alone and slightly lower for the full check in these samples.

Keep the [paired raw samples](samples.csv) and [run order](order.json).

| Workload | Before wall ns/op | After wall ns/op | Before CPU ns/op | After CPU ns/op | Before GC bytes/op | After GC bytes/op |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| check_fresh | 3582.5 | 3605.0 | 3582.3 | 3601.3 | 17838.020 | 17522.020 |
| check_changed | 4060.5 | 4123.3 | 4061.0 | 4119.9 | 20028.020 | 19735.020 |
| agda_lex | 73317.8 | 75633.1 | 73261.7 | 75267.6 | 277848.156 | 273000.156 |
| agda_check | 516417.3 | 512167.0 | 514710.9 | 512125.0 | 2164632.625 | 2159784.625 |
