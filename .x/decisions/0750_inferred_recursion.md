# Preserve the shape of inferred arguments for termination checking

At `28b77d01`, the pinned Agda source `test/Fail/Issue2403.agda` exposes
an open disagreement outside the owned feature matrix. Agda 2.8.0 with
`--no-libraries --double-check` and the upstream test include root reports
`TerminationIssue`. agx accepts three definitions. Varying only the
first argument of the recursive call gives these results.

| Recursive call | Agda | agx |
| --- | --- | --- |
| `test n (f p)` | Accept | Accept |
| `test (pred (suc n)) (f p)` | Reject | Reject |
| `test _ (f p)` | Reject | Accept |

The inferred index comes from the type of `f p`. Agda prints the
unreduced predecessor application in its call report. Evaluation gives
the same index as the pattern variable. The [size-change rule](0068_size_change_library.md)
distinguishes those shapes when written explicitly. In the current
implementation, reading a solved metavariable as a value can lose that
distinction before the call matrix is built.

Preserve this case separately from the pinned rejection inventory until
the checker can recover the computed argument. A fix must keep direct
solutions to pattern variables usable, including implicit arguments.
The open question is where to carry the unreduced solution through
conversion without keeping entire elaboration contexts alive.
