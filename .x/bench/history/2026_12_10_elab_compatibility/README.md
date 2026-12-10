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
