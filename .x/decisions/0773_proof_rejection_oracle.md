# Pin more ways an incomplete proof can fail

Add 83 unchanged modules from Agda 2.8.0's `test/Fail` suite to the
[rejection inventory](../fixtures/upstream_rejected.tsv). Successful
checking of the colocated specifications alone would miss a checker
that stopped enforcing one of these obligations.

| Obligation | Cases |
| --- | ---: |
| Pattern and projection coverage | 3 |
| Definitions for declared names | 5 |
| Relevance of variable uses | 10 |
| Record and datatype universe bounds | 7 |
| Index unification and elimination without K | 18 |
| Explicit proof goals | 7 |
| Inferred arguments | 15 |
| Missing instances | 9 |
| Ambiguous instances | 9 |

Each new agx expectation fixes the first diagnostic's file, line,
column, stage and reason. For the six cases where Agda reports unlocated
constraints before a goal or metavariable, check both error codes in
order. Six modules need supporting test sources. Declare the transitive
imports so the sandbox and the oracle see the same inputs.

At `df483268` with this inventory, both
`dune build @.x/fixtures/upstream_rejected/runtest` and
`./x oracle --upstream-rejected` passed 376 cases. In separate runs on
the 83 additions, the cached, native and projection evaluators all
returned exit 1 and the reference evaluator's first compact diagnostic.

## Disagreements found while selecting cases

At the same revision, agx accepted each file below while pinned Agda
rejected it. Reproduce with the corresponding filename in
`.x/fixtures/git/agda/test/Fail`. For agx use `check` and include both
`test/Fail` and `test`. For Agda use `--double-check --no-libraries`
and the same two include roots. None requires extra command-line flags.

| Agda error | Files |
| --- | --- |
| UnsolvedConstraints | Issue1435-helper-absurd.agda, Issue2721.agda, Issue292.agda, Issue292c.agda, Issue292e.agda |
| SplitError.UnificationStuck | Issue280.agda, Issue4195.agda, Issue4986b.agda, PartiallyAppliedConstructorInIndex.agda, UnificationAndSubtyping.agda |
| SplitOnIrrelevant | Issue2989.agda |
| UnsolvedMetaVariables | Issue7669Unify.agda |

Keep these separate from the passing inventory until the checker rejects
each for the intended reason. Unsupported syntax and exhausted resources
also provide no evidence for the intended rejection.

After the initial survey, 17d434af corrected the irrelevant let-pattern
split in Issue2989. The rejection inventory now pins the upstream code
and the checker's location and message for that case.

## Follow-up

All twelve files now have pinned rejections. See [symbolic domains](0782_symbolic_index_domains.md),
[partial constructors](0790_partial_constructor_indices.md),
[cyclic dependencies](0791_index_dependencies.md),
[quantity](0793_index_erasure.md), [closed aliases](0785_nonvariant_type_aliases.md)
and [domain checks and forcing](0794_index_domains_and_forcing.md).
