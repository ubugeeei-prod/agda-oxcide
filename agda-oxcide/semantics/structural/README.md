# Structural clause compiler

Resolve source-owned names through a bounded canonical intern. Local binders
use canonical identity; global slots use owner-checked dense symbol indices.
No second string hash table or copied source representation is needed.

Lower dependent lossless roles into scoped typed terms. Expected-type cursors
guide explicit parameters and insertion of omitted hidden lambdas. The type
checker checks every completed definition before its global slot becomes visible.
Unknown names, unchecked recursive references, duplicate declarations, and goals fail.

Datatype and constructor names use the same canonical slots. Their annotations
are lowered in source order and published only after the datatype transaction
passes. Errors retain the failing constructor's source annotation.

First-argument constructor clauses compile to dependent induction. Every
constructor must have exactly one clause; fields bind variables, and direct
structural recursive calls use the induction hypothesis for that field. Later
arguments may change. Nested patterns, catchalls, and general recursion remain
unsupported. Sort spellings resolve after local names, preserving scope even
when a parameter is named `Set`.

This slice does not implement metavariable solving, implicit application
inference, imports, parameterized/indexed families, or the rest of Agda.
The safe hidden-lambda example is a correspondence law, not refinement of this compiler.
