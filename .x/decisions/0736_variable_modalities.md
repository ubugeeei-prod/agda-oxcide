# Check generalizable variables at declaration and preserve their binders

A declaration may have no uses. Check its type once in the preceding
scope, before installing any of its names. Share the rule for open
parameters and levels with instantiation. A later use still gets its
own fresh dependencies.

Ordinary variables generalize to hidden arguments. An instance stays
an instance, including while instance resolution waits for the generalized
context. Keep erasure and irrelevance with the same binder. Check relevance
both while resolving a name and when accessing the abstracted argument.

Pinned Agda and agx agree on the instance and relevance probes. In
particular, matching a generalized instance with a single pair of braces
fails. The generalization tests also reject an unused missing name, a
non-type and an interaction hole. All 22 chapter examples now agree.
The Cubical Equiv.Properties failure remains at the same endpoint with a
different metavariable number. The native semantics, feature, lint and
self checks passed. See the [control measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#variable-declarations).

The declaration check and later instantiation still elaborate the type
separately. Sharing a checked template would need fresh dependencies and
an explicit account of the scope at the use site.
