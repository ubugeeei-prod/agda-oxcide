# Publish the active rewrite table once per pragma

A `REWRITE` pragma checks its candidates against the preceding signature
before registering any rule. Keep that check and the order of the
registered events. Publish the reduction table after the whole batch
because no evaluation observes its intermediate prefixes.

The existing executable case checks both orders of overlapping rules
in one pragma, and the 2,000-case differential suite includes grouped
rules and their warning categories. A paired check with a 256-rule
pragma and 400 unrelated imports gave 29.19 ms before batching and
27.23 ms after it with the same output.

[Benchmark history](../bench/history/2026_12_12_rewrite_view_reuse/README.md)
