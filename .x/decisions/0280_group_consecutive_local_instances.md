# 0280 Group consecutive local instances

In an inline let, a semicolon can introduce another instance block
inside the layout block of the first. Collect the declarations in source
order before checking that local instance block. They share the scope
of the let expression and remain available only in that scope.

Traverse the nested layout with an explicit stack of remaining
declarations. Ordinary instance blocks keep the same list. Existing
checks still require a valid signature and a checked instance term.

[Corpus and timing results](../bench/history/2026_12_11_consecutive_local_instances/README.md)
