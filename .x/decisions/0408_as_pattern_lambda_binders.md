# Read as-patterns as lambda binders

`Cubical.Categories.Presheaf.Properties` names a pair it takes apart:
`funExt λ cx@(c , x) → …`. The lambda grammar stopped at the `@` and
reported `expected arrow`. A lambda binder that is a name, `@`, and a
parenthesized pattern is now the binding of that name with the pattern,
the same binding a typed telescope already gives `(p@(a , b) : T)`. The
checker binds the argument under the name and takes it apart with the
existing irrefutable binder check, which refuses patterns other than
constructors of records with eta.

A parser case keeps the name and the pattern next to a plain binder, and
the colocated safe Agda example checks with upstream Agda and agx.
