# Parse Unicode instance delimiters

Agda recognizes U+2983 and U+2984 as delimiters when they are complete words.
The lexer records each glyph as a single token over its original UTF-8
bytes. A longer name containing either glyph stays a name.

Unicode and ASCII forms share the instance-group parser for applications,
typed and untyped binders, and pattern synonym parameters. ASCII closing
braces must be adjacent. The closing form may use either spelling, as in
Agda 2.8.0. Layout recognizes the Unicode closing token, and a module
header's lookahead counts equivalent ASCII and Unicode pairs the same way.

Upstream Agda and agx check the same safe examples of explicit instance
arguments. The pinned agda2hs `Haskell.Prim` now parses in full and
reports `26:3: typing: unsupported: erasure checking`. Instance search
and quantity checking are independent of recognizing these delimiters.

[Agda instance arguments](https://agda.readthedocs.io/en/v2.8.0/language/instance-arguments.html)
