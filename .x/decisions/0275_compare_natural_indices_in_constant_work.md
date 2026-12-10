# 0275 Compare natural indices in constant work

Size-change checking compares recursive arguments with the shapes known
from their patterns. A compact natural literal shares the subterm ordering
of its successor form. Compare two natural magnitudes directly. A smaller
literal is a strict descent, an equal literal keeps the existing weak
relation, and a larger or unknown argument gives no relation.

The earlier comparison walked every intervening predecessor. The new
comparison does fixed work and constructs no intermediate values. The
colocated proof checks a recursive step from the index 1,000,000,000 to
zero, with the index forced by its constructor pattern.

[Timing and corpus results](../bench/history/2026_12_11_literal_descent/README.md)
