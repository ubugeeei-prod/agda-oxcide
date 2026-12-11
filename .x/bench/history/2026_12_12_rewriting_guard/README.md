# Rewrite rules without rules

`4bd0dbe` added rewrite rules to reduction. Its own measurement compared user
time on a loaded machine, which cannot resolve a cost near 1%. Cachegrind
instruction counts of release builds on a dedicated 32-vCPU Blacksmith
testbox, one run each, with identical output and no `--rewriting` in use:

| Workload | `ce99336` (parent) | `4bd0dbe` | `fb271beb` | `fb271beb` with the guard |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties` | 2,462.3 M | 2,471.9 M (+0.39%) | 2,492.8 M | 2,486.9 M (−0.24%) |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,375.5 M | 3,387.0 M (+0.34%) | 3,397.3 M | 3,390.1 M (−0.21%) |

`cg_annotate --diff` of the parent and `4bd0dbe` on `Data/Nat/Properties`
put 5.6 M of the 9.7 M added instructions in `Eval.eval_application`. A
stuck application of a postulate or datatype tested `rewriting_active` after
building its spine, which kept the head's arguments live across the fold. The
test is now a guard on the match case. With rules in scope, the application
goes through `apply_definition`, which builds the same spine and tries the
rules as before. Without rules, the case builds the spine as before
`4bd0dbe`. The guard recovers 61% of the commit's cost. The rest is spread
over the runtime and the other evaluator functions.

[Samples](instructions.csv)
