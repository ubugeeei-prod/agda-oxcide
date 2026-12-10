# 0220 Combine inline and ordinary with items

An inline pattern can precede ordinary with expressions in the same
clause. The ordinary expressions each consume a pattern written in
the following clauses. The inline patterns are checked in those
branches without consuming a written pattern.

Elaborate the scrutinees in their original lexical scope and abstract
their values together. Supply the inline patterns to each branch.
Only subsequent clauses can use the names these patterns bind.
Transport those names through nested abstractions as inherited
bindings, with the same shadowing rules as the names of equations.

The executable cases cover explicit with-clause heads, ellipses,
nested abstractions, and a sibling scrutinee that tries to use a
name its inline pattern has not bound yet. The colocated Agda example
computes through the mixed and nested branches.

[Agda with-abstraction reference](https://agda.readthedocs.io/en/v2.8.0/language/with-abstraction.html#irrefutable-with) · [Corpus and timing results](../bench/history/2026_12_11_mixed_with_items/README.md)
