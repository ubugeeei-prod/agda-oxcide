# 0293 Infer the unique constructor returning zero

After ordinary constraints settle, an equation such as `toℕ ?j ≡ 0`
can determine an argument of a checked function. Use the typed goal to
enumerate its viable constructors. Refine constructor fields against the
goal's indices while keeping the surrounding variables rigid. Evaluate
the checked function on each constructor with symbolic fields.

Commit the unique input that produces zero only when its fields are
determined and the other viable constructors produce positive naturals.
A second zero result, an unresolved index comparison, or a stuck result
leaves the goal unresolved.

[Corpus and timing results](../bench/history/2026_12_11_unique_zero_results/README.md)
