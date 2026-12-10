# 0267 Export named modules from matched clauses

Elaborate a named `where` module with the full context of its parent clause.
When a pattern fixes an argument, use a checked wrapper to supply that
argument when callers reach the module from outside. The wrapper abstracts
over the remaining pattern variables. Its type and body use the same
substitution into the original checked definition.

Keep module publication in the enclosing function until its case tree is
complete. While checking a clause, put earlier checked modules in scope only
when their source tokens precede that clause. This prevents constructor order
from exposing a later module to an earlier clause. Tests check the exported
types for zero and successor branches, visibility in a later clause, and
rejection of a forward reference.

Branches that need a reordered dependent telescope and matched module
exports of non-function declarations remain open. A sibling reference also
requires the earlier clause module to have been checked by the case compiler.

[Agda 2.8.0 named where scopes](https://agda.readthedocs.io/en/v2.8.0/language/let-and-where.html#scope-of-the-local-declarations)

[Corpus and timing results](../bench/history/2026_12_11_named_clause_modules/README.md)
