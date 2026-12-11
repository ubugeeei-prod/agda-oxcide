# 0289 Match string and character literals

String and character patterns match their builtin types and literal
values. Each case tree stores the keys in sorted order and includes a
checked fallback. Merge each matching clause group with applicable
fallback clauses in source order. Coverage still checks the fallback
and termination still visits each branch. Compared literals refine the
selected slot when checking a matching branch.

Binary search performs a logarithmic number of key comparisons. String
ordering compares byte lengths first, then scans borrowed slices in
machine words through the shared prefix. The final differing byte
determines the order. The checked comparison allocates no heap memory and
does not copy slices from `primStringUncons`. Charge long comparisons
to the evaluation budget in proportion to their byte length.

Specialize a known literal in the literal branch of clause compilation.
Keeping that work out of constructor normalization removed a measured
instruction regression on `Function.Bundles`.

[Corpus and timing results](../bench/history/2026_12_11_literal_pattern_dispatch/README.md)
