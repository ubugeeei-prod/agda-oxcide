# Lossless lex

Store token kinds, byte ranges, and source positions in two growing byte
buffers: one byte per kind and four 32-bit words per token. The collector never
scans them and growing is a block move. Positions are 32-bit, so sources of 2
GiB or more are refused. Token access returns an unboxed product; spellings are
copied only by the explicit text accessor. Green leaves borrow the same source snapshot. Concrete tokens
partition every byte; EOF is a virtual zero-width token. Pragmas and holes stay
semantically visible, while comments and whitespace remain available to tools.
The high bit of a kind byte marks trivia. The parser counts significant tokens
directly from the kind buffer, allocates its index once, and reads kind, line,
and column independently.

Token storage starts with at most 64 slots and grows within the source
length and configured token budget. The virtual EOF uses no stored slot.

An ASCII byte is classified by one table lookup and never decoded. Names,
blanks, and the insides of comments are skipped in runs; only a tab, a line
end, the first byte of a delimiter, or a byte that starts a longer scalar is
looked at more closely.

For comments and holes, the scanner skips whole words of ordinary ASCII.
The scalar path resolves delimiter candidates, control bytes, and short tails.

Scanning is iterative, including nested comments and holes. Source bytes, token
count, nesting, and retained diagnostic count have explicit limits. Suppressing
diagnostic text never suppresses the error state. Unicode scalar columns, CRLF,
tabs, and a leading BOM have explicit position handling. Malformed UTF-8 remains
recoverable in comments and literals as well as ordinary source.

The current lex recognizes decimal digit runs and retains other literal syntax
without interpreting escapes, floats, or numeric separators. Literal validation,
mixfix parsing, and complete layout conformance belong to later lossless passes;
lexical success alone is never checking success. The safe model proves, for
every scanning rule and input, that token lengths sum to the source length,
that every token is non-empty, that cutting the source at the token lengths and
concatenating reproduces it, and that recovery gives each byte its own token.
It also proves that the number of significant tokens is the size of their
projection. The byte-class table and buffers have native conformance cases.
