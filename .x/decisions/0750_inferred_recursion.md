# Preserve the shape of inferred arguments for termination checking

At `28b77d01`, the pinned Agda source `test/Fail/Issue2403.agda` exposed
a disagreement outside the owned feature matrix. Agda 2.8.0 with
`--no-libraries --double-check` and the upstream test include root reports
`TerminationIssue`. agx accepted three definitions. Varying only the
first argument of the recursive call gives these results.

| Recursive call | Agda | agx before | agx after |
| --- | --- | --- | --- |
| `test n (f p)` | Accept | Accept | Accept |
| `test (pred (suc n)) (f p)` | Reject | Reject | Reject |
| `test _ (f p)` | Reject | Accept | Reject |

The inferred index comes from the type of `f p`. Agda prints the
unreduced predecessor application in its call report. Evaluation gives
the same index as the pattern variable. The [size-change rule](0068_size_change_library.md)
distinguishes those shapes when written explicitly. Evaluating the entire
metavariable application lost that distinction before building the call
matrix.

## Read the solution closure during the comparison

The existing solution retains the predecessor application under two
lambdas. Bind the shapes of the arguments in the closure environment and
inspect its body with the ordinary termination rules. Charge the depth
budget for nested solutions and the work budget for each binder. This
needs no new retained data or changes to conversion.

The pinned rejection inventory now checks Issue2403. Native tests cover
both a written hole and an omitted implicit index. When the proof maps
`P (suc n)` directly to `P n`, both forms still check. Pinned Agda agrees
on all six variants. The [performance controls](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#inferred-recursive-arguments)
exercise the positive implicit case and a complete library import.
This comparison can preserve only the syntax still present in a solution
closure. It cannot recover reductions already performed during inference.
