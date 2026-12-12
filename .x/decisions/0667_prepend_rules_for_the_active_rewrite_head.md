# Prepend rules for the active rewrite head

When the visible list adds exactly one rule to an active table containing
only that rule's head, prepend to the immutable bucket and share its tail.
The interface passes the previous list, so a physical tail comparison
identifies this extension. A batch or another head uses the table builder.

`RewriteBucket.prepend-equivalent` models how prepending agrees with filtering
the complete newest-first list for that head. Native tests cover an older
specific rule and a newer general rule installed by separate pragmas. Both
agx and pinned Agda use the newer rule when both match.

[Paired source check measurements](../bench/history/2026_12_12_rewrite_view_reuse/README.md#one-active-head)
