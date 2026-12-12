# Include path boundaries and index transport in strict positivity

Two safe modules accepted by agx at `3ceb7e70` are rejected by the
pinned Agda 2.8.0 checker with `NotStrictlyPositive`. Both are unchanged
files in `.x/fixtures/git/agda/test/Fail`.

- `Issue6336.agda` passes the datatype to a bound function in the left
  endpoint. Agda's `Agda.TypeChecking.Positivity` collects `ConEndpoint`
  occurrences as well as constructor domains. Scan both endpoints in
  the field context and keep the family out of that traversal. Only
  unindexed datatypes support path constructors here.
- `Issue7668.agda` places inductive equality to the left of an arrow.
  Its type parameter occurs in the index domain. In a cubical-compatible
  module `Agda.TypeChecking.Rules.Data.defineTranspIx` turns such domains
  into path fields of a transport constructor. Include their occurrences
  in the graph while checking the defining module. This keeps the result
  available after import and does not depend on the name of equality.

The source tests vary the endpoint and the defining module's cubical
options. The two pinned cases now fail at the expected positions. All
287 upstream rejections passed both the sandboxed agx suite and the
Agda oracle. The [CLI measurements](../bench/README.md#cubical-positivity)
use inputs accepted by both builds.
