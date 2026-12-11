# Bind the hidden arguments after a clause's last pattern

agx accepted

```agda
f : {y : ℕ} → ℕ
f = λ {y} → y
```

which pinned Agda 2.8.0 rejects with `{y : _} → _ !=< ℕ`. Upstream's
left-hand-side checker calls `insertImplicitPatterns ExpandLast`
(`Agda/TypeChecking/Rules/LHS/Implicit.hs`): after a clause's last
pattern it inserts a hidden pattern for every hidden or instance binder
of the whnf of the remaining type, up to its first visible binder. The
right-hand side is then checked against the type after those binders, so
`λ {y} → y` meets `ℕ`. Probes against pinned Agda gave the same rejection
for `id = λ {A} x → x` at `{A : Set} → A → A`, for a hidden binder
behind a type synonym, for an instance binder, for copattern clauses, for
pattern-matching lambdas, and for functions in `where` blocks.

The case-tree compiler only bound those arguments when the clause had a
`with`, `rewrite`, or `where`. Otherwise the body was checked against the
hidden function type and ordinary bidirectional checking accepted a hidden
lambda. Clauses now always bind them, as upstream does.

Upstream checks two forms without inserting trailing patterns:
definitions with no type signature (`checkAlias`) and `let` bindings,
which the scope checker turns into lambdas. Pinned Agda accepts
`let f : {y : ℕ} → ℕ; f = λ {y} → y in …`. Rows of a `let` binding are
therefore marked `Let_binding` and keep checking their body against the
remaining type.

A function with trailing hidden arguments now takes them as clause
arguments, so an application that lacks them stays a `VDef` instead of
unfolding. Upstream's type-directed conversion compares such a partial
application by eta at its function type. agx's untyped conversion now does
the same when a checked function that awaits arguments meets a rigid or
blocked neutral: both sides are applied to a fresh variable. Without this,
`Induction.WellFounded` in the pinned standard library failed to check
`wfRecBuilder P f x y<x ≡ wfRec P f y`. The same rule lets
`Data.Container.Combinator.Properties` and the two modules that import it
check; pinned Agda accepts all three.

The owned fixtures `trailing_hidden_bound.agda` and
`rejected/implicit/trailing_hidden_lambda.agda` pin both outcomes.
`./x oracle` checks that pinned Agda accepts the first and rejects the
second with `UnequalTerms`; the check tests and the rejected fixture
snapshot require the same from agx.

Open: agx also accepts a `let` that matches on constructors in several
clauses, which upstream rejects as `NotAValidLetBinding`.
