# Check calls through definitions created by module application

At `bcba8d49`, agx accepted the upstream failures `Issue7751.agda` and
`Issue7751b.agda`. The safe variant `Issue7751c.agda` exhausted its checking
budget. Agda 2.8.0 reports a termination error on `Bad` for all three.

In `open M Bad`, each copied member has a body that applies the original
definition to `Bad`. If the definition of `Bad` then uses a copy, that
body closes a recursive cycle. Include the copy in the active termination
group so the existing call graph sees both edges. Check nested blocks as
well because a where block can hide the enclosing pending list.

The source tests vary the argument, cover data and record members, and
exercise a local open. The sandbox and Agda oracle each passed 292
rejections. See the [copy workload](../bench/README.md#applied-module-termination)
for the cost on a module argument independent of the open definition.
