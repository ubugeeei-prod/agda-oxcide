# 0223 Elaborate consecutive with groups in order

Consecutive inline `with` groups scope names over the following groups.
The inline items separated by `|` in one group still check their scrutinees
in the same context. The first ordinary item begins the final abstraction,
where the names of preceding inline patterns are in scope. Ordinary items
can extend that same abstraction across another `with` keyword.

Keep the keyword boundaries in the concrete view. Elaborate each prefix of
inline items through the existing auxiliary clause mechanism, carrying its
local names forward. Only the ordinary items consume written branch
patterns. Charge sequential inline groups to the parser depth limit.

Agda 2.8.0 accepts the consecutive inline forms and lets an ordinary item
use a preceding inline name in the same written clause. Regression cases
check both behaviors and keep the rejection of references between sibling
inline items.

[Corpus and timing results](../bench/history/2026_12_11_consecutive_with_groups/README.md)
