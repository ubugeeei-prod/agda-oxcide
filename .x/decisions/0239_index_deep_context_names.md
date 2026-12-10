# 0239 Index names in deep contexts

Contexts below 32 slots retain linear lookup over their name list. Wider
contexts maintain a persistent ordered map from spelling to the latest
absolute slot. Binding adds one entry, and truncation exposes the previous
map, including any shadowed spelling. Rename and hide operations rebuild
the index from the replacement names. Definitions, variables, and the
lists used for term evaluation retain their existing representation.

Lookup in the indexed context is logarithmic. This helps record field
checks in particular because both duplicate-name checks and references to
global types otherwise scan all the preceding fields. The ordered map
bounds lookup independently of the spellings in the input.

Tests cross the indexing threshold and verify lookups after shadowing,
truncation, renaming, and hiding.

[Corpus and timing results](../bench/history/2026_12_11_indexed_local_names/README.md)
