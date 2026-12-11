# Compare calls stuck on another function's missing clauses

[0547](0547_calls_awaiting_clauses.md) let `Unify.unify` compare two calls
of a function `f` by their arguments when both are blocked only on `f`'s own
missing clauses. A call blocked on another function's missing clauses still
waited, without an upstream reason.

`Data.List.Fresh` defines, in one mutual group,

```agda
fromList   : ∀ {xs} → AllPairs R xs → List# A R
fromList-# : ∀ {xs} (ps : AllPairs R xs) → All (R x) xs → x # fromList ps

fromList (r ∷ rs) = cons _ (fromList rs) (fromList-# rs r)
```

The `_` is solved from `fresh _x (fromList rs) = fresh x (fromList rs)`.
`fresh` has clauses, but `fromList` has none yet, so both calls are blocked
on `fromList`'s missing clauses. Pinned Agda 2.8.0 (`-v tc.conv:45`) reaches
`compareAtom` with both calls neutral and runs `compareElims` on `fresh`'s
arguments, solving `_x := x`. When `fresh` ignores its first argument
(`fresh a (cons x xs _) = fresh a xs`), the argument is `Nonvariant`, it is
not compared, and Agda reports the metavariable unsolved.

## Decision

In the same-head case, a blocker that is any function's missing clauses is
treated as stuck for good, like the function's own. The arguments are
compared with the polarity mask of [0514](0514_stuck_call_arguments.md), so
a nonvariant argument is still skipped. A call blocked on a metavariable is
unchanged.

## Evidence

- A `metas` test has both versions of the `fresh` program. It accepts the
  one where the first argument is used and rejects, with an unsolved
  metavariable, the one where it is nonvariant. Pinned Agda 2.8.0 does the
  same.
- The `unify` test of 0547 now solves the call stuck on another function's
  clauses and still leaves a call blocked on a metavariable waiting.
