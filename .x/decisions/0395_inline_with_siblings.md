# Read an ellipsis after a nested inline with as its sibling

A with clause can end in an absurd inline with:

```agda
pick n no b with b
... | true with () ← no n
... | false = 2
```

The inline with has no body and takes no clauses of its own, so upstream
Agda reads `... | false` as the next clause of the outer `with b`. The
clause grouping refused any ellipsis clause after an inline with without
a body. It now refuses that only at the top level, where the ellipsis has
no other with clause to belong to. Under a with parent the ellipsis clause
is grouped with its siblings and coverage checks the absurd branch as
before. A sibling that writes more with patterns than its parent still
reports the existing count error, as upstream refuses it.

The proof lane found the rejection in its Agda specifications. Auxiliary
cases accept the example and its reduction and keep both refusals.
