# Packed parser cursor

The two release binaries check the same 128-definition module and the same
solver workloads on OxCaml 5.4.0-ox9. Each of the eleven pairs alternates
process order. Each process warms up three times and measures one batch of 128
operations per workload. Checksums, document counters, inputs, and compiler
settings match. The host was shared.

The parse stage takes 122 µs per operation instead of 238 µs. It allocates
40,256 fewer heap bytes. Full checking takes 603 µs instead of 745 µs on this
fixture, and changing one definition takes 642 µs instead of 744 µs.
The standalone lex stage is slightly slower, with identical allocation.

The first design maintained a counter on each token emission. Its isolated
lex stage within the suite took 183 µs instead of 156 µs. The shipped design
keeps that work out of emission and counts trivia flags once during parser
initialization. The rejected design's [before](emission_count/before.csv),
[after](emission_count/after.csv), [order](emission_count/order.json), and
[hashes](emission_count/environment.json) are retained.

The suite's 128-variable identity solver control was slower. In a follow-up
with only that workload and 8,192 operations per batch, the median was
3.57 µs before and 3.44 µs after, with identical allocation. The 32-binder
source workload also changes direction when run alone. These controls show
the sensitivity of the timings to the surrounding workload.

See [before](before.csv), [after](after.csv), [run order](order.json), and
[environment and hashes](environment.json). The separate controls retain
[identity before](solve_control_before.csv) and [identity after](solve_control_after.csv),
[lex before](agda_lex_before.csv) and [lex after](agda_lex_after.csv), and
[implicit before](agda_implicit_32_before.csv) and [implicit after](agda_implicit_32_after.csv).

| Workload | Before ns/op | After ns/op | Wall time ratio | Before GC bytes/op | After GC bytes/op | CPU time ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| agda_lex | 117304 | 121194 | 0.97× | 277848.625 | 277848.625 | 0.97× |
| agda_parse | 238074 | 121622 | 1.96× | 254360.625 | 214104.625 | 1.99× |
| agda_typing | 337558 | 335655 | 1.01× | 1918272.625 | 1918272.625 | 1.01× |
| agda_check | 745025 | 602795 | 1.24× | 2450496.625 | 2410240.625 | 1.24× |
| agda_warm | 23 | 21 | 1.11× | 1.313 | 1.313 | 1.33× |
| agda_noop | 724 | 398 | 1.82× | 1.313 | 1.313 | 1.84× |
| agda_edit | 743690 | 641701 | 1.16× | 2451497.313 | 2411241.313 | 1.16× |
| agda_solve_8 | 295 | 291 | 1.01× | 1768.625 | 1768.625 | 1.05× |
| agda_solve_32 | 838 | 840 | 1.00× | 3304.625 | 3304.625 | 0.98× |
| agda_solve_128 | 3480 | 7483 | 0.47× | 9448.625 | 9448.625 | 0.47× |
| agda_solve_512 | 15317 | 14833 | 1.03× | 34024.625 | 34024.625 | 1.02× |
| agda_solve_reverse_8 | 375 | 378 | 0.99× | 1768.625 | 1768.625 | 0.98× |
| agda_solve_reverse_32 | 923 | 928 | 0.99× | 3304.625 | 3304.625 | 1.00× |
| agda_solve_reverse_128 | 4408 | 4060 | 1.09× | 9448.625 | 9448.625 | 1.06× |
| agda_solve_reverse_512 | 17952 | 16019 | 1.12× | 34024.625 | 34024.625 | 1.12× |
| agda_implicit_32 | 47458 | 50681 | 0.94× | 230976.625 | 225248.625 | 0.92× |
