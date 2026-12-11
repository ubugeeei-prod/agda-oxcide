# Read a parenthesized name as a quantified binder

The agda2hs Boolean laws write `ifFlip : ∀ (b) → …`. Upstream Agda reads
the parentheses as a binder pattern, and a pattern that is one variable
binds that variable. `(a b)` is an application pattern that Agda refuses
in a quantifier, so only a single name or wildcard qualifies.

The quantifier grammar now reads `(x)` and `(_)` as untyped explicit
binders, the same bindings as `∀ x` and `∀ _`. Other parenthesized
patterns, including `(x y)`, still report an unsupported
pattern-matching binder. Lambdas already read `λ (x) →` as an
irrefutable binder pattern.

Parser cases cover both single forms and the refused application, and
the colocated safe Agda example checks with upstream Agda and agx. The
agda2hs module now stops at the erasure check of an earlier import.
