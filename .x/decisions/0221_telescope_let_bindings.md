# 0221 Scope let bindings in function telescopes

Parse a parenthesized let once. A closing parenthesis makes it a telescope
entry. An `in` followed by a body makes it an ordinary expression. Lower
telescope entries into nested `Pi` and `Let` expressions so the existing
elaborator scopes each declaration over the following binders and result.

Keep the parser's depth and node limits across both forms. Tests cover an
ordinary let used as an arrow domain, nested ordinary lets under a node
budget, and destructuring and typed binders that use the local scope.
Agda 2.8.0 and `agx check` both accept the colocated specification example.

[Corpus and timing results](../bench/history/2026_12_11_telescope_lets/README.md)
