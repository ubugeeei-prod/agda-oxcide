# Let the application result determine a pattern after an instance

At `dd052f76`, a pattern lambda following a supplied instance checked
against the expected result, while an omitted instance switched to
left-to-right application. In `Haskell.Prim.Traversable`, the second
explicit argument to the lambda has type `t a`. The expected result
fixes `t` to `Maybe`. Checking the lambda before that comparison left
the split on `Nothing` blocked.

When a lambda with clauses follows an omitted instance, build the
preceding operands in order and insert the instance as usual. Continue
planning the application so the result comparison still precedes the
independent lambda. Preserve delayed evidence for irrelevant instances.
This keeps the operand in the original context and requires the same
search and quantity checks as a plain application.

Agda 2.8.0 and agx agreed on ordinary, irrelevant and erased evidence,
reduction under a selected branch, missing or conflicting instances
and an incomplete match. Both checked the pinned Traversable and Data.Ord
modules with library flags. agx reported 45 and two definitions.

Rechecking the 30 affected files from the [previous corpus](../bench/history/2026_12_12_branch_coverage_f584101b/agda2hs/agda2hs.json)
cleared this diagnostic in all of them. Twelve passed. Eleven reached
Extra.Dec at line 59, four reached Data.Map.Prop at line 225, two reached
Extra.Erase at line 16, and one reached Extra.Delay at line 23.
See the [successful control comparison](../bench/history/2026_12_12_instance_pattern_arguments/README.md).
