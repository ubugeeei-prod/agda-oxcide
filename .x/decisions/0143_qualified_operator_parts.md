# Resolve qualified operator parts in their module

[Decision 0208](0208_qualified_operator_sections.md) adds single-part sections.
[Decision 0218](0218_qualified_operator_delimiters.md) adds plain delimiters after a qualified first part.

A token such as `A.⊛` can name a part of the single-part operator
`A._⊛_`. Classify it using the namespace selected by its qualifier and
that namespace's fixity. Preserve the token interval on the resolved
application so its head resolves through the same module, including when
the module is an alias or an applied record module.

The qualified spelling may also name a regular value. Try that reading
through the existing ambiguity check and reject two valid parses. Keep
ordinary qualified access on the same namespace lookup. This increment
covers single-part operator applications in expressions. Qualified
sections, multiple parts, and qualified `syntax` declarations are
future work.

The safe Agda cases distinguish identically spelled operators with
opposite associativities and compare the qualified operator of an applied
record with its fully written name. The executable cases also cover
private operators and ambiguous spellings. On the pinned standard
library at `2a5a0dec`, agx now checks `Effect.Monad` with 155 definitions.
