# Dense pattern inverse

Compare an association list with a bounded dense table for raw rigid spines.
Each process checks the complete installed solution and runs all 16 workloads.
The eleven pairs alternate process order. Each process performs three warmups
and measures one batch of 128 operations per workload.

Keep the [before](before.csv), [after](after.csv), [run order](order.json),
and [environment and hashes](environment.json) together. The host was shared.
At width 512, the reversed context changes from 503.7 µs to 18.6 µs per solve.
The GC heap bytes stay the same. The dense table uses local region memory.
The 32-variable identity control slowed down in this run. These timings cover
isolated workloads and do not compare agx with upstream Agda.

| Workload | Before ns/op | After ns/op | Time ratio | Before GC bytes/op | After GC bytes/op |
| --- | ---: | ---: | ---: | ---: | ---: |
| agda_lex | 121615 | 122780 | 0.99x | 277848.625 | 277848.625 |
| agda_parse | 244472 | 241116 | 1.01x | 254360.625 | 254360.625 |
| agda_typing | 351368 | 353793 | 0.99x | 1918264.625 | 1918264.625 |
| agda_check | 804189 | 772372 | 1.04x | 2450488.625 | 2450488.625 |
| agda_warm | 21 | 21 | 1.00x | 1.313 | 1.313 |
| agda_noop | 393 | 393 | 1.00x | 1.313 | 1.313 |
| agda_edit | 844133 | 833459 | 1.01x | 2451489.313 | 2451489.313 |
| agda_solve_8 | 293 | 287 | 1.02x | 1760.625 | 1760.625 |
| agda_solve_32 | 725 | 852 | 0.85x | 3296.625 | 3296.625 |
| agda_solve_128 | 3491 | 3585 | 0.97x | 9440.625 | 9440.625 |
| agda_solve_512 | 15286 | 15644 | 0.98x | 34016.625 | 34016.625 |
| agda_solve_reverse_8 | 359 | 388 | 0.92x | 1760.625 | 1760.625 |
| agda_solve_reverse_32 | 2142 | 929 | 2.30x | 3296.625 | 3296.625 |
| agda_solve_reverse_128 | 35570 | 4814 | 7.39x | 9440.625 | 9440.625 |
| agda_solve_reverse_512 | 503737 | 18633 | 27.03x | 34016.625 | 34016.625 |
| agda_implicit_32 | 50098 | 49534 | 1.01x | 230968.625 | 230968.625 |
