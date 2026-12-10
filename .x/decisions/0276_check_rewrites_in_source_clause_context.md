# 0276 Check rewrites in the source clause context

The coverage decision tree can split an argument for an earlier clause
before it reaches a later clause that names that argument as a variable.
If the later clause is elaborated in each specialized branch, an expression
containing that variable can normalize to the rewrite's left-hand side
and be abstracted accidentally.

When an earlier constructor pattern can specialize a variable of a later
clause with a rewrite, check that later clause as a private function under
its own patterns. This also applies when the rewrite is in a with-clause.
Keep the owner's ordinary decision tree and coverage check. The tree
invokes the private function only for a branch selecting that source clause,
and the kernel checks the generated application against the branch type.
Termination checks the owner and its auxiliaries together.

The selection compares constructor patterns on aligned written arguments.
It leaves a clause after a named where module on the ordinary path, where
it can see the source-ordered module.

[Corpus and timing results](../bench/history/2026_12_11_source_clause_rewrites/README.md)
