# Elaboration

Resolve source-owned names through a bounded canonical interner. Local binders
use canonical identity; global slots use owner-checked dense symbol indices.
No second string hash table or copied source representation is needed.

Lower dependent surface roles into scoped typed terms. Expected-type cursors
guide explicit parameters and insertion of omitted hidden lambdas. The type
checker checks every completed definition before its global slot becomes visible.
Unknown names, recursive references, duplicate declarations, and goals fail.

Datatype and constructor names use the same canonical slots. Their annotations
are lowered in source order and published only after the datatype transaction
passes. Errors retain the failing constructor's source annotation.

This slice does not implement metavariable solving, implicit application
inference, patterns, imports, parameterized/indexed families, or the rest of Agda.
The safe hidden-lambda example is a correspondence law, not elaborator refinement.
