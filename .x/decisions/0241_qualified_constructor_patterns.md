# 0241 Resolve qualified constructor patterns

Use the module qualifier of the first operator part to resolve a
constructor pattern. Later delimiters can be plain names, as in qualified
operator applications. Keep operator sections disabled in patterns.
Pattern binders use the same qualified scope for mixfix constructors and
for constructors written with their full names.

The executable cases check a constructor with two parts, a qualified
record constructor in a clause using binding, and its full-name form.
The colocated Agda example proves the qualified pattern's reduction.

[Corpus and timing results](../bench/history/2026_12_11_qualified_patterns/README.md)
