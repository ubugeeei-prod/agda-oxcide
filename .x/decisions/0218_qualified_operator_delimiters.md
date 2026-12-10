# 0218 Resolve multi-part operators from the qualified first part

An expression such as `xs List.[ i ]∷= v` chooses the operator in
`List`. The remaining name parts are plain delimiters even when the
module was imported without opening that operator. Another qualified
part cannot serve as its delimiter.

Keep the first qualified token distinct in the grammar so operator
lookup and fixity use that module. Collect the possible following
spellings for the current expression. They can complete a qualified
notation and can start an ordinary operator only if that name already
has an ordinary notation in scope.

The executable cases cover a module alias, nested operands, a wrong
delimiter, and an extra qualifier. The independent Agda example checks
the result of a nested qualified application. Qualified syntax
declarations and forms with holes left inside a qualified mixfix
operator remain open.

[Corpus and timing results](../bench/history/2026_12_11_qualified_operator_parts/README.md)
