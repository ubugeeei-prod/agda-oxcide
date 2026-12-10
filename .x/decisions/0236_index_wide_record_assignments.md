# 0236 Index wide record assignments

Field expressions must be checked in declaration order because later field
types can depend on earlier values. Index the written assignments by spelling
when there are at least 32 of them. The existing ordered map gives a bounded
logarithmic lookup and avoids rebuilding the remaining assignment list on
each field. The final scan reports the first unknown name in source order.
Duplicate known fields are still diagnosed in declaration order. Keep a
bounded list for shorter inputs and compare token bytes in place.

Index construction and its final traversal count against the checker's work
budget. Tests exercise reordered fields as well as duplicate and unknown
names on the indexed path. The benchmark checks projections at both ends of
the record and also compares HIR where it fits the dump depth limit.

[Corpus and timing results](../bench/history/2026_12_11_indexed_record_assignments/README.md)
