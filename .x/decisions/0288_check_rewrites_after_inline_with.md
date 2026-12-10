# 0288 Check rewrites after inline with

An inline `with` group can bind a name used in a following `rewrite`.
Keep the rewrite expressions on the final item of that group in the
concrete syntax. Keep a rewrite written before the group on the parent
clause. The lossless syntax dump exposes both positions.

Pass the later rewrites to the inline group's checked continuation, after
the patterns have bound their names and before the next group or the
right-hand side. Reuse ordinary rewrite abstraction and coverage checks.

[Corpus and timing results](../bench/history/2026_12_11_rewrite_after_inline_with/README.md)
