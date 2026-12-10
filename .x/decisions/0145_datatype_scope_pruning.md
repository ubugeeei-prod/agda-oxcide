# Restrict the scope of inferred datatype arguments

An untyped binder can elicit an equation such as
`?T Γ = Dec (?level Γ d) (?A Γ d)`. Its type was created before the
binder `d`, while implicit insertion for a later use of `d` gave the
datatype arguments access to it. A solution for the binder's type can
mention only the variables in `Γ`.

When ordinary assignment cannot rename such a type into scope, restrict
direct metavariable arguments of the rigid datatype to the variables of
the outer metavariable. Require distinct bare variables on both spines.
Retry ordinary assignment of the outer equation, and postpone it if it
remains undecided. A datatype head cannot compute away its arguments,
which permits the restriction. Applications of definitions that can
reduce remain on the usual constraint path.

Reuse the scope restriction for repeated-variable pruning. The argument
heads are collected in a local OxCaml list and visited under the typing
budget. Speculative conversions trail and restore the additional
assignments. This introduces no work on successful ordinary assignments.

Native coverage exercises a rigid datatype argument, a matchable
argument spine and rollback after an escaping variable. The colocated
example checks with agx and Agda 2.8.0 in safe mode. In the pinned standard
library `Decidable.agda`, the failure advances from pattern splitting
at line 63 to a local signature metavariable at line 62. That variable
requires information from the enclosing clause.

[Paired native measurements](../bench/history/2026_12_10_datatype_scope_pruning/README.md)
