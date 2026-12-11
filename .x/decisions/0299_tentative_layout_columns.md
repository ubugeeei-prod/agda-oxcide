# 0299 Tentative layout columns

When two layout keywords occur on the same line, as in
`private module M where`, the inline block's column is tentative.
The following block can start to its left while still lying inside the
enclosing confirmed layout. The tentative column still ends the inline
block at the usual offside boundary.

Keep the enclosing confirmed column while parsing an inline block.
Confirm the block when a token starts a new line inside it, or when a
confirmed block begins farther to the right and then closes. This follows
the stacking rules in the pinned [Agda layout lexer][agda-layout]. The
parser continues to use the original significant token indices and source
columns.

[agda-layout]: https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/Syntax/Parser/Layout.hs

[Corpus and timing results](../bench/history/2026_12_11_tentative_layout/README.md)
