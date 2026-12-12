# Check coverage of binds in do notation

Agda 2.8.0 uses a pattern lambda for a bind with a constructor,
a pattern synonym, or a compound pattern. The remainder of the block
forms the first clause, and any `where` alternatives follow it. Coverage
applies even if the bind has no `where` block. A final visible absurd
bind is an application of `_>>=_` to the value and `λ ()`.

The parser keeps the final absurd pattern, arrow, and value separately
from the preceding statements. The elaborator classifies bare names once
in the enclosing scope, before any `let` or pattern introduces names.
Generated continuations reuse that classification and resolve operator
applications in the scope where they are checked. A matching bind uses
the ordinary extended-lambda checker, and the final absurd bind uses
the existing emptiness check. Ordinary variable binds still introduce
a plain lambda.

The fixtures check a pattern synonym, indexed exhaustiveness, a local
opening, and an absurd bind following a constructor bind and a `let`.
They also check both rejection paths. A partial Boolean pattern reports
the missing `false` case, and an absurd pattern over `Nat` reports that
`zero` applies. The lossless dump keeps the original spans, including
parentheses and the name of an as-pattern in the final bind.

[Do notation in the Agda manual](https://agda.readthedocs.io/en/v2.8.0/language/syntactic-sugar.html#do-notation)

[Do notation and standard-library measurements](../bench/history/2026_12_12_do_bind_coverage/README.md)
