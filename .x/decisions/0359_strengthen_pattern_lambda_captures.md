# Strengthen pattern lambda captures

`Data.List.Relation.Unary.All.Properties` computes the same membership lookup
through two paths in its `there` branch. Both paths call a lifted pattern
lambda whose equality split is blocked on the same proof. The helper used to
receive its enclosing list and `All` witness even though its checked type and
body only use the predicate parameters, the selected element, and the lambda's
own arguments. Conversion compared the differing lists and witnesses in the
blocked spines.

Strengthen the private helper before returning its first reference. Mark
captures from its remaining function type and checked decision tree, including
split slots and both sides of recorded branch refinements. Walk the closing
telescope from right to left so the domain of every marked binder can mark its
earlier dependencies. Preserve the relative order of retained binders. Rename
their domains, the function type, and the decision tree together. A renamed
term keeps the same local binders and constructor fields. Splits use positions
from the outside of the environment, while terms and branch refinement keys
count from the inside of their own scope.

Retain the original helper and call when the scan encounters an explicit meta
reference, a self reference, signature generalization, or a new nested global.
Nested lifting may retain implicit dependencies that require inspecting several
helpers as a group. The optional scan and rewrite share a 4,096-step cap and
can spend up to one quarter of the checker's remaining work budget. Install the
rewritten helper only after its type, type value, tree, and reference are built.

The colocated Agda witnesses use `--safe --without-K`. They cover conversion
on an unknown proof, an interior unused capture, a retained record domain,
and constructor branches containing additional binders. The selection model
proves that recovering a retained slot in the original environment commutes
with extending both environments by any local binders. Executable checks
also inspect the relocated branch refinement and reject a differing value used
by a nested helper.

[Fixture replay and accepted controls](../bench/history/2026_12_11_pattern_lambda_captures/README.md)
