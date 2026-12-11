# Incremental failures leave no trace

AGENTS.md requires that an incomplete check is never cached as a
success. In `Incremental.ensure`, a derived query that is not verified at
the current revision checks the depth budget, validates its recorded
dependencies, and recomputes when one moved. Any of these steps may
raise: resource exhaustion, a cycle, or an exception of the callback.
`Fun.protect` clears `running` and restores `depth`, and the value,
change stamp, dependencies, and verification stamp are written only after
the computation returns.

[`incremental.agda`](../../lib/incremental/incremental.agda) models that
order, with the outcomes of validation and of the computation as inputs,
and proves:

- `ensure-failed`: a failed `ensure` leaves the query's stored result,
  dependencies, and verification stamp as they were.
- `ensure-depth`: every outcome restores the depth.
- `retry`: so a retry after a failure behaves exactly like a first
  attempt, whatever the dependencies and the computation do then.
- `verified-answered`: a query left unverified is marked verified at the
  current revision only together with an answer.

Dependency reads, the step counter, the reader, and the cached path for a
query already verified at the revision are not modelled. This is a
specification proof about the model, not a refinement proof of
`incremental.ml`.

The executable conformance test "should run a failed query again at the
same revision" makes the callback fail on its first run only, and checks
that the next `get` without any input change runs it again and that the
answer is then reused.

While writing this proof, agx accepted a `refl` that Agda 2.8.0 rejects:
for a function that matches a record constructor pattern in an earlier
clause and a variable in a later one, agx reduced the later clause where
Agda's case tree is stuck. The proof here passes both checkers. The
divergence was reported to the coordinator with a minimal reproduction.
