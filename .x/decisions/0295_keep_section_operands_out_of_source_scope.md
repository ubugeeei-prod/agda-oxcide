# 0295 Keep section operands out of source scope

A section introduces a binder for each open operand. Resolving a written
operand inside that section uses the source scope, in which none of the
introduced binders has a name. Spelling such a binder `_+` can make the
inner `+` look like a postfix operator or turn a second `_+` section into
a variable reference.

Represent inserted section operands with their binder levels and source
origins. Scope lookup remains available for written terms, and inserted
operands use the usual local variable type and relevance checks directly.
Binder names remain available for printing the elaborated terms.

[Corpus and timing results](../bench/history/2026_12_11_section_operand_scope/README.md)
