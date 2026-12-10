# 0208: Resolve single-part sections in their qualified module

Sections such as `M._⊖ 2` and `5 M.⊖_` select the operator and fixity in `M`.
For a section with a missing first operand, the qualifier belongs to the
operator head. Build its lambda with a local variable whose source token is
the final part of the qualified spelling. This preserves both the qualified
lookup and the lexical scope of the missing operand.

The new cases check both orientations through an alias, use a first-hole
section where its type is inferred or supplied, and reject a private operator
that the module does not export. Multi-part qualified sections remain open.
[Corpus and timing results](../bench/history/2026_12_11_qualified_sections/README.md)
