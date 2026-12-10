# Refine argument types before reporting missing coverage

Keep source constructor-pattern positions when the clauses that wrote
them are discarded. Align their remaining patterns as the missing branch
binds more arguments. First look for a directly empty argument. If none
appears, try a source-constrained, relevant data argument whose value
occurs in a later argument's type, or whose constructor indices can
refine earlier variables.

Accept this split only when every applicable constructor branch has a
directly empty argument after the refinement. The search also checks
new constructor fields. An undecided or inhabited branch leaves a
coverage error. Each candidate is tried at most once and each successful
proof uses one additional split. Reuse the borrowed free-variable
traversal to find dependent arguments under the typing-step budget.
The original explicit absurd-pattern and record-eta checks remain in
their existing paths.

Agda and agx accept the colocated dependent coverage examples. The
upstream probes reject an inhabited branch and the function that
omits the constructor pattern on its dependent argument.
[Agda coverage checking](../fixtures/git/agda/doc/user-manual/language/coverage-checking.lagda.rst)

The pinned `Data.Fin.Base` moves past `inject!` at 119:1 and
`inject≤` at 127:1. It now reaches overloaded `suc` in `cong suc`
at 135:54, where the expected constructor type is still unknown.
The pinned `Data.List.Base` reaches the same dependency error.
