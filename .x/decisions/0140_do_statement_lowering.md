# Lower ordinary do statements through application checking

The concrete tree records the binding token, the original left arrow, the
operand expression, and the remaining statements. Each layout statement
consumes a level of the parser's recursion budget while its continuation is
read. This also bounds nested blocks by the depth of the lowered expression.

The final expression stands on its own. An earlier expression calls the
in-scope `_>>_` with the rest of the block as its second operand. A name bind
calls `_>>=_` and checks the rest under an ordinary lambda for that name.
The operands retain their spans and grouping, independent of the operators'
declared fixity. No generated source needs to be lexed or parsed.

This increment supports layout and ordinary name and wildcard binds. Explicit
braces, let statements, absurd matches, and constructor or other pattern
binds still require further work. A name that resolves to a constructor or
pattern synonym is rejected explicitly instead of being treated as a variable.

The colocated safe Agda examples compare the supported notation with explicit
applications of arbitrary operators. Executable cases exercise token spans,
resource bounds, and inference with a polymorphic clause-local bind operator.
Upstream Agda 2.8.0 accepts the pinned standard-library `Effect.Monad`; agx
now proceeds past its do block and reports an earlier dependency's
`Effect.Applicative` typing error at `128:21`.

[Agda do-notation reference](https://agda.readthedocs.io/en/v2.8.0/language/syntactic-sugar.html#do-notation)
