# Local pattern inverse and nullable lookup

Compare caller-region inverse allocation and nullable lookup with
`018e20e02f42246ad33df7ee9913cdd768ad21f5`. Both versions already include the
earlier full-context identity optimization. Reversed contexts exercise the
general path. Every solver operation validates the complete installed solution,
including the parameter order.

The final [before](before.csv) and [after](after.csv) samples use 128 operations
per batch, three warmups per workload, and eleven measured batches. Twenty-two
fresh benchmark processes alternate before/after order by batch; each runs all
sixteen workloads. [Order and timestamps](order.json) and
[environment, source, and executable hashes](environment.json) are retained.
The baseline was rebuilt from a clean detached checkout. Final sampling runs
after our build, verification, and browser work finished. The host is shared;
there is no CPU isolation or upstream Agda comparison.

The important deterministic result is GC allocation: the 512-variable reversed
context goes from 79,144.625 to 34,016.625 bytes per operation, about 57% less.
The raw-inverse regression separately runs 100,000 inversions and lookups with
80 measured bytes total, including allocation-counter overhead. These are GC
heap figures: local scratch still occupies region memory, and peak RSS was not
measured. General association-table inversion still has quadratic work.

Small timing differences are sensitive to host load. No whole-checker speedup
is established. Keep slower rows and compare timing controls as well as the
solver rows.

Earlier observations are retained separately: `exploratory_*` used sequential
runs; `preliminary_*` were an initial alternating run; `callback_*` measured
local installation callbacks before they were eliminated; and
`verification_overlap_*` overlapped verification. Some early workload sources
preceded formatter-only edits, as recorded in the environment metadata. They
are not the final comparison.

## Final paired medians

<!-- Measurements are generated from every retained final sample. -->

| Workload | Before ns/op | After ns/op | Time ratio | Before GC bytes/op | After GC bytes/op |
| --- | ---: | ---: | ---: | ---: | ---: |
| agda_lex | 118170 | 120539 | 0.98x | 277848.625 | 277848.625 |
| agda_parse | 251295 | 243246 | 1.03x | 254360.625 | 254360.625 |
| agda_typing | 346583 | 347892 | 1.00x | 1918264.625 | 1918264.625 |
| agda_check | 764104 | 761882 | 1.00x | 2450488.625 | 2450488.625 |
| agda_warm | 21 | 23 | 0.92x | 1.313 | 1.313 |
| agda_noop | 393 | 393 | 1.00x | 1.313 | 1.313 |
| agda_edit | 814576 | 812794 | 1.00x | 2451489.313 | 2451489.313 |
| agda_solve_8 | 292 | 292 | 1.00x | 1816.625 | 1760.625 |
| agda_solve_32 | 718 | 731 | 0.98x | 3352.625 | 3296.625 |
| agda_solve_128 | 3377 | 3406 | 0.99x | 9496.625 | 9440.625 |
| agda_solve_512 | 15186 | 15200 | 1.00x | 34072.625 | 34016.625 |
| agda_solve_reverse_8 | 361 | 364 | 0.99x | 2536.625 | 1760.625 |
| agda_solve_reverse_32 | 2775 | 2036 | 1.36x | 6184.625 | 3296.625 |
| agda_solve_reverse_128 | 35300 | 35601 | 0.99x | 20776.625 | 9440.625 |
| agda_solve_reverse_512 | 504759 | 504376 | 1.00x | 79144.625 | 34016.625 |
| agda_implicit_32 | 48079 | 49606 | 0.97x | 231024.625 | 230968.625 |
