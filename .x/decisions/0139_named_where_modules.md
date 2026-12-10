# Preserve clause scope for named where modules

Keep a named where block attached to its clause in the concrete tree. Its
members are in scope inside the block and the clause body, where they use the
clause's live slots. After checking that body, publish the module as a qualified
namespace. Reuse module retagging to turn the clause slots into parameters of
the exported members. The surrounding module's slots are still implicit in
qualified references from that surrounding context.

The parent declaration's privacy governs the module's visibility. A private
parent permits aliases to the module in its enclosing scope. The members follow
their own privacy annotations. The clause itself sees the unqualified local
names. This follows the pinned Agda manual's
[where-block scope rules](../fixtures/git/agda/doc/user-manual/language/let-and-where.lagda.rst).

Support a single clause with variable and wildcard patterns. Defer anonymous
where modules, copatterns, rewrites, with clauses, and branches that refine the
capture telescope. A clause may become several leaves after splitting. Before
supporting those clauses, choose where to elaborate the exported module once
and determine its parameters independently of any particular leaf.

The colocated Agda example checks in Agda and agx. Both check the exact
`inits` and `tails` definitions extracted from the pinned `Data.List.Base`
fixture with small equivalent prerequisites, including reduction checks and a
qualified call to `Inits.tail`. The unchanged full file reaches its
pattern-matching lambda binder at line 229. Checking the exact source prefix
through `tails` reaches the existing instance declaration in the imported
`Data.Nat.Base`. Those two features still gate the full fixture.
