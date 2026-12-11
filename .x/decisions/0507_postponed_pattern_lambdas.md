# Postpone a pattern lambda until the type it matches on is known

`Data.List.Extrema` writes

```agda
tabulate (inj₂ ∘ Any.map (λ {≡-refl → refl}) ∘ ys⊆xs)
```

The predicates of `Any.map` are known only from `ys⊆xs` and from the
expected type of the composition. agx checked the lambda as soon as it met
it. Matching `≡-refl` on `_P x` then failed with "not a defined datatype",
or the body left `refl`'s implicit argument unsolved. Pinned Agda 2.8.0
postpones such a lambda and accepts the module. Seventeen stdlib modules
failed first here.

A lambda with clauses now waits when two things hold. First, its first
explicit argument type is a metavariable, or so is the result after that
argument. Second, some clause matches on that argument: the first explicit
pattern is not a variable or `_`. It then becomes a typed placeholder
recorded with the postponed constructor obligations (`Postponed_lambda`),
along with the scope it was written in:

- `settle_constructors` checks it once the type is known, and equates the
  placeholder with the auxiliary function.
- If nothing settles the type by the end of the declaration,
  `finish_declaration` checks it as it stands and reports the original
  error. It no longer reports an ambiguous constructor.
- The check runs one nesting level deeper, so the auxiliary function's own
  finish does not demand the enclosing declaration's open equations. Those
  are often the ones waiting for the placeholder.

A clause that only binds variables is still checked at once, so a lambda
that determines its own result type keeps doing so.

Evidence: a `heads` test pins a lambda whose predicate comes only from the
argument after a composition. It also pins a rejection whose argument type
is never known, which Agda 2.8.0 also rejects. The lane's stdlib sweep went
from 849 to 862 accepted modules with no regressions. Among them are
`Data.List.Extrema`, `Data.String`, `Data.Vec` and `Data.Vec.Bounded`. The
agda-categories module `Categories.Category.Instance.FinCatShapes` now
checks, so its pinned conformance expectation is now acceptance.
