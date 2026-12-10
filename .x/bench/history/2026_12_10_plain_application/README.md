# Resolve plain applications directly

The same release-profile workloads run before and after direct construction of
applications consisting only of atoms. Both executables use OxCaml 5.4.0-ox9
and run on the same shared Apple M5 Pro. Eleven process pairs alternate order.
Each process warms up three times and measures one batch of 128 operations per
workload. Checksums and document work counters match.

Typing and full checking allocate 244,800 fewer heap bytes per operation on the
128-definition source fixture. The full-check median CPU time falls by about
7%. Wall timings vary in both directions on this host, including in the
unchanged lexer and parser stages. Keep both timing columns alongside the
allocation results.

See [before](before.csv), [after](after.csv), [run order](order.json), and
[environment and hashes](environment.json).

| Workload | Before ns/op | After ns/op | Wall time ratio | Before GC bytes/op | After GC bytes/op | CPU time ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| agda_lex | 274543 | 326749 | 0.84× | 277848.625 | 277848.625 | 0.90× |
| agda_parse | 224038 | 297753 | 0.75× | 214104.625 | 214104.625 | 0.97× |
| agda_typing | 713129 | 765251 | 0.93× | 1918280.625 | 1673480.625 | 1.04× |
| agda_check | 1569031 | 1338906 | 1.17× | 2410248.625 | 2165448.625 | 1.08× |
| agda_warm | 31 | 31 | 1.01× | 1.313 | 1.313 | 1.25× |
| agda_noop | 495 | 571 | 0.87× | 1.313 | 1.313 | 0.89× |
| agda_edit | 1645652 | 1714270 | 0.96× | 2411249.313 | 2166449.313 | 1.02× |
| agda_solve_8 | 372 | 386 | 0.96× | 1768.625 | 1768.625 | 0.96× |
| agda_solve_32 | 1059 | 1157 | 0.92× | 3304.625 | 3304.625 | 0.93× |
| agda_solve_128 | 14279 | 5743 | 2.49× | 9448.625 | 9448.625 | 2.54× |
| agda_solve_512 | 25307 | 30618 | 0.83× | 34024.625 | 34024.625 | 0.97× |
| agda_solve_reverse_8 | 476 | 471 | 1.01× | 1768.625 | 1768.625 | 1.00× |
| agda_solve_reverse_32 | 1218 | 1218 | 1.00× | 3304.625 | 3304.625 | 1.00× |
| agda_solve_reverse_128 | 6061 | 5780 | 1.05× | 9448.625 | 9448.625 | 0.82× |
| agda_solve_reverse_512 | 28554 | 32273 | 0.88× | 34024.625 | 34024.625 | 0.86× |
| agda_implicit_32 | 102740 | 124335 | 0.83× | 225256.625 | 221680.625 | 1.01× |
