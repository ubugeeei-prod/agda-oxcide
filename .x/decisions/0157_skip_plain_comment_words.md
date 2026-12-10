# Skip plain comment words

Scan eight bytes at a time when all are in the range 0x20 to 0x7f and
neither delimiter byte occurs. The high-bit mask, printable-range mask,
and byte-match masks operate on the same native word. Each load is guarded
by the remaining byte count. The scalar scan handles candidate words and
tails so tabs, line endings, UTF-8, nested delimiters, and malformed input
still reach the existing lexer state machine.

OxCaml checks strict zero heap allocation for the scanner. The Agda model
proves that consuming a plain prefix before scanning the suffix preserves
the stopping position. Native cases place ASCII values, nested comments,
and malformed UTF-8 at every lane and check token or column behavior.

[CLI measurements](../bench/history/2026_12_10_comment_words/README.md)
include line and block comments and a pinned standard library control.
