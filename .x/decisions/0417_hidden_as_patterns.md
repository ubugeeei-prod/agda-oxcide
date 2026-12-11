# Name hidden arguments with as-patterns

`Data.Nat.Combinatorics.Specification` names hidden arguments while it
matches them:

```agda
P′-rec n@{suc n-1} k@{suc k-1} k≤n = …
```

Upstream Agda reads `x@{p}` as the hidden argument matched by `p` and
named `x`, and `x@{{p}}` likewise for an instance argument. The parser
already kept the form as an as-pattern around braces, but the checker took
the braces for an explicit pattern and reported `this is not a pattern`.
A clause argument of that shape is now the hidden or instance argument
whose pattern is the as-pattern of its contents, so the existing as-pattern
and coverage checks apply.

A pattern case defines a function by `n@{suc m}` and a hidden zero and
checks its value, which upstream Agda accepts. The specification module
now stops at a later typing diagnostic at line 121.
