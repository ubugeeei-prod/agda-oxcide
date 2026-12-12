# Group interleaved clauses and constructor blocks

Agda places a function's clauses at its first clause, and a datatype's
constructors at its first body. Group each in input order with the scope
name map and reversed lists. Leave signatures at their written positions.
In particular a late clause cannot see a signature introduced after
the first clause. Require all pending declarations to close inside
the block. Ordinary mutual blocks retain their own header pass.

Use the data signature's parameters for every constructor block. A
record body still binds its own parameter names. For anonymous data
blocks, select the earlier signature at the head of each constructor
result. The ordinary constructor checker then checks the full type.
Retain all source declarations in syntax storage. Unsupported clause
heads, anonymous targets and block members stop checking.

Pinned Agda 2.8.0 and agx agreed on 52 probes (28 accepted, 24 rejected).
Tests cover scope, missing signatures, termination, positivity, duplicate
constructors and coverage over the combined datatype. Chapters 11 and
35 now agree throughout. The pinned Cubes.Base lossless dump now
parses the interleaved block at line 31 without a diagnostic. This
check only covers syntax and preservation of the source bytes.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#interleaved-mutual-blocks)
