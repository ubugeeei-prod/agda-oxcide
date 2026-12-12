# Scan word-sized blocks when constructing a text index

Count CR or LF with a single byte search that considers both delimiters,
then consume CRLF as one ending. During checkpoint construction, use the
existing printable ASCII scanner within a checkpoint block. Its accepted
bytes contribute one byte and one UTF-16 unit each. The scalar path keeps
an interior checkpoint at the previous scalar or line ending boundary.
Queries and storage retain their existing contracts.

The colocated safe specifications prove that a block free of both
delimiters is skipped, the block search returns the earlier delimiter, and
both coordinates advance by the length of a printable run. The checkpoint
search preserves a positive lower bound on later lines. For the first
line, block zero is always in range and its zero column matches, so the
result has a predecessor. Executable tests check lanes, budgets, malformed bytes,
surrogate pairs, and mixed line endings. Machine-word and implementation
refinement are separate.

The [paired LSP measurements](../bench/history/2026_12_12_text_index_construction/README.md)
exercise full edits and outline requests with byte-identical replies.
