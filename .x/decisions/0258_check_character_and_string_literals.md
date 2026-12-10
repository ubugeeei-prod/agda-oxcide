# 0258 Check character and string literals

Keep the original quoted tokens in the lossless tree. Decode their
value when checking the expression. The decoder recognizes character
escapes, numeric bases, named controls, empty escapes, and string gaps
using Agda's literal syntax. Strings replace escaped surrogate code
points with U+FFFD. The checker rejects a surrogate as a character
literal. [Agda 2.8.0 literal lexer](https://github.com/agda/agda/blob/v2.8.0/src/full/Agda/Syntax/Parser/StringLiterals.hs)

Reuse word-at-a-time scanning for ASCII runs between quoted
delimiters and validate UTF-8 when decoding. The embedded character
and string modules expose opaque types at `Set` backed by primitive
identities. Their builtin bindings supply the types of literal
values in conversion and rechecking.

Reduce character code conversion and equality, string append
and equality, and natural-number display on literals. The reductions
can retry after an argument metavariable is solved. Charge string
copying and content comparison against the checker's step budget.
The colocated witnesses cover Unicode and escape equivalence,
surrogate conversion, code point wrapping, and primitive reduction.
Character classification, case conversion, and the remaining
string primitives require their corresponding reductions.

[Corpus and timing results](../bench/history/2026_12_11_text_literals/README.md)
