# Resolve inherited with-pattern binders in lexical order

An ellipsis reuses patterns with their original source tokens. When a later
pattern binds the same name, resolve that name to the newer binder. The
auxiliary telescope can reorder slots by dependency, so the source order
determines which binding reaches the clause body. Apply that rule through
nested with-clauses. Pattern variables take precedence over equation names
bound by `with … in`, and the latest equation wins between equations.

Keep the same-clause duplicate check for explicit repeated prefixes and for
multiple new patterns written in the same clause. Upstream Agda also checks
some nonlinear patterns when indices force the occurrences to have equal
values. agx still rejects those repeats.

The common lookup path compares spellings directly, and a clause without
bindings keeps its context. The safe colocated witness checks nested
shadowing in both Agda and agx. Independent upstream probes check explicit
prefix repetition, nested ellipses, and equation name precedence.
[Agda with-clause scope rules](../fixtures/git/agda/doc/user-manual/language/with-abstraction.lagda.rst)

The pinned `Data.Nat.Base` checks all 77 definitions. Its previous first
error was the inherited `m` in `compare` at 417:15. The pinned
`Data.List.Base` dependency check now reaches `Data.Fin.Base` at 35:19,
where a constructor result mentions a generalizable index.
