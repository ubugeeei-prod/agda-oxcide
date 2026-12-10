# 0196: Find nested absurd patterns in braced lambdas

A single braced lambda clause may omit its arrow when a pattern is absurd.
The empty parentheses can occur inside a constructor pattern. The lookahead
now recognizes that form through its existing bounded token walk. An outer
colon starts a hidden binder type, which can itself contain an arrow.

Keep the clause body absent in the syntax tree and use ordinary coverage
checking to establish that the pattern is impossible. Parser cases distinguish
the braced clause from a typed hidden binder, and elaboration cases accept a
constructor with an empty argument and reject the same pattern at an inhabited
argument type. Agda 2.8.0 accepts the corresponding empty-argument example.
[Agda language reference](https://agda.readthedocs.io/en/v2.8.0/language/lambda-abstraction.html#absurd-lambda)

The pinned standard library still has 316 accepted files out of 1,187.
The parser fix removes the first diagnostic for 41 files. Forty now reach an
unsupported parameterized module re-export, and one reaches an overloaded
constructor that requires more type information.
