# Elaboration compatibility

Recheck the same 2,919 modules as the
[previous snapshot](../2026_12_10_expanded_corpus/README.md). The fixture
revisions, include roots, process count, time limits, and output limits
match. The [summary](results.json) records the executable's digest and the
recorded source revision for this run.

| Fixture | Previously accepted | Now accepted | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 172 | 183 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 1 | 1 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 174 | 185 | 2,919 | |

All previously accepted modules still check. Every rejected module returned
a checker diagnostic. The collector observed no resource, I/O, internal,
timeout, output-limit, or process failures.

The [relation inference change](../../../decisions/0130_rigid_hidden_relation_arguments.md)
admitted the Setoid and DecSetoid properties, Star decorations, and the
algebra and properties modules for propositional equality. The
[qualified alias change](../../../decisions/0131_qualified_open_module_aliases.md)
admitted six more modules, including the consequences for setoid functions.
Many dependents now reach later errors in scope and type inference. These
are native source-check outcomes. The upstream oracle smoke suite runs
separately.

## Existing checker workloads

Use the [baseline](before.csv), [updated](after.csv), [process order](order.json),
and [environment](performance_environment.json) together. Each of the eleven
paired batches measures the same 128 operations per workload after three
warmups. Checksums and work counts match for every pair. The host was shared.

The solver state has one additional word for the optional trail. Workloads
that create a new state allocate eight more GC bytes per operation on this
host. Full source checking was 0.8% faster in the sample and the edit workload
was 1.6% slower. These timings cover existing workloads.

| Workload | Before ns/op | After ns/op | Before GC bytes/op | After GC bytes/op |
| --- | ---: | ---: | ---: | ---: |
| agda_lex | 131853 | 131150 | 277848.625 | 277848.625 |
| agda_parse | 243910 | 243423 | 254360.625 | 254360.625 |
| agda_typing | 365626 | 350442 | 1918264.625 | 1918272.625 |
| agda_check | 774483 | 768327 | 2450488.625 | 2450496.625 |
| agda_warm | 21 | 20 | 1.313 | 1.313 |
| agda_noop | 395 | 393 | 1.313 | 1.313 |
| agda_edit | 811431 | 824651 | 2451489.313 | 2451497.313 |
| agda_solve_8 | 296 | 299 | 1760.625 | 1768.625 |
| agda_solve_32 | 836 | 826 | 3296.625 | 3304.625 |
| agda_solve_128 | 3605 | 3605 | 9440.625 | 9448.625 |
| agda_solve_512 | 15217 | 15540 | 34016.625 | 34024.625 |
| agda_solve_reverse_8 | 382 | 372 | 1760.625 | 1768.625 |
| agda_solve_reverse_32 | 931 | 899 | 3296.625 | 3304.625 |
| agda_solve_reverse_128 | 4626 | 4617 | 9440.625 | 9448.625 |
| agda_solve_reverse_512 | 18660 | 18589 | 34016.625 | 34024.625 |
| agda_implicit_32 | 49375 | 50443 | 230968.625 | 230976.625 |
