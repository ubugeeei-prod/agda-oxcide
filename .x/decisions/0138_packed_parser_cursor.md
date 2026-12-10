# Pack the parser cursor index

Layout queries often need just a token kind or column. The cursor previously
loaded the complete unboxed token, and initialization traversed the lossless
tokens twice before writing an index array and a separate line-start buffer.

Count significant tokens by summing trivia flags in the contiguous kind
buffer. Build one cursor index directly from that count. A concrete token
index fits below 2³¹ because the lexer bounds
source size and emits nonempty concrete tokens. Use the upper bit for line
starts and store entries in an OxCaml `int32_u array`. Keep field accessors
allocation-free and use the checked array primitives under strict allocation
contracts for entry reads and writes.

The safe models prove the projection size and the agreement of packing and
unpacking at any given boundary. Native cases cover the highest index that
fits, both line flags, malformed input, trivia, adjacency, and virtual EOF.
Packed entries preserve the indices of the full lossless tokens so downstream
source ranges continue to select the same bytes.

The [paired comparison](../bench/history/2026_12_10_packed_cursor/README.md)
records the timing and allocation effects on the current checking stages.
