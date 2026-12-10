# 0269 Compare partially applied definitions

When two different definition heads are still waiting for arguments, read
their remaining function types from the checked telescopes. If their next
binders have the same visibility and the same domain and codomain, apply both
to the same fresh variable and compare the results. Ordinary conversion
continues to compare applications with the same head before this rule can run.

This gives the conversion rule for functions written with different
definitions, even while an enclosing expression is blocked on another
argument. The Agda proof compares two such functions under a blocked natural
number iterator. Kernel cases distinguish different bodies and domains.

[Corpus and timing results](../bench/history/2026_12_11_partial_functions/README.md)
