# 0084: Idiom brackets

## Decision

`⦇ f a₁ … aₙ ⦈` is `pure f <*> a₁ <*> … <*> aₙ`, where `pure` and `_<*>_` are
whatever those names mean where the bracket stands. The head and its
arguments are those of the expression after operators are resolved, so
`⦇ a + b ⦈` is `pure _+_ <*> a <*> b`. A token `⦇` or `⦈` standing alone is a
bracket; joined to other characters it is part of a name, as upstream has it.

The ASCII spelling `(| … |)`, the empty bracket, and alternatives separated
by `|` are not implemented and do not parse.

## Rationale

`Data.Irrelevant.zipWith` is written with the bracket, behind the copattern
that decision 0083 handles. The translation is a fold over the arguments and
needs no knowledge of what an idiom is, which is also why upstream resolves
the two names by scope.

## Evidence

A named case in `grammar_test` covers the bracket around an application and
around a name, as an argument, a name that contains `⦇`, and the two ways it
can be malformed. A named case in `expression_test` checks the bracket for an
option type, with an operator inside, and for a `pure` and `_<*>_` that are
no idiom at all, and that it is rejected when the names are not in scope.
Upstream Agda 2.8.0 accepts the same sources and rejects the same one.

`expression.agda` proves that read with `pure` as the identity and `_<*>_` as
application the bracket is plain application, and that it uses one `_<*>_`
per argument.
