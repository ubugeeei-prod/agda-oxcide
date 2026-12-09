# Compile constructor clauses through dependent induction

Consecutive source clauses retain token-owned patterns. Elaboration checks
complete, nonoverlapping first-argument constructor coverage and lowers clauses
through the type checker's dependent induction API. Direct recursive calls on
recursive fields become the corresponding checked induction hypotheses. Later
arguments may change; unrelated arguments and shadowed names cannot authorize
recursion. Multiple recursive fields retain distinct hypotheses.

Branch cursors preserve outer binders and dependent result types. Tests cover
natural-number addition, type families, polymorphic results, binary trees,
coverage failures, shadowing, and proof goals inside clauses. The owned recursive
fixture is checked independently by upstream Agda. Nested patterns, catchalls,
later-argument splitting, and general termination checking remain unfinished.

The colocated induction correspondence laws describe the mathematical schema;
they do not establish refinement of native pattern compilation.

# Resolve sort spellings after lexical scope

The surface parser preserves `Set` and subscripted variants as names. Semantic
resolution consults local and global bindings before recognizing an unbound sort
spelling. This prevents a local parameter named `Set` from changing meaning.
Tests recheck rendered proofs with that binder and reject incorrect result
types. Upstream Agda accepts the positive owned shadowing fixture.
