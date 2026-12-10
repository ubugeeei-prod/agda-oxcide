# 0273 Read natural literals from source

Recognize decimal naturals with digit separators and hexadecimal and
binary naturals with the same separator rules. A numeral matches the whole
word before it is split into mixfix name parts. An individual part that
would be a numeral on its own is reserved.

The lexer stores the same source range for each spelling. Decode the value
directly from those bytes, without allocating a substring. Check the next
digit before multiplying or adding, and report an input value outside the
machine-integer range as resource exhaustion. The evaluator and literal
pattern compiler receive the same natural value for each radix.

Scan for underscores eight bytes at a time for longer names, using a
bounded scalar tail. Preserve the existing decimal token kind for plain
decimal digits and use a separate kind for the additional spellings.
Negative and overloaded literals still require elaboration support.

[Agda 2.8.0 lexer](https://github.com/agda/agda/blob/v2.8.0/src/full/Agda/Syntax/Parser/Lexer.x#L42-L62)
and [timing results](../bench/history/2026_12_11_natural_literals/README.md)
