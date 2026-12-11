# Read only constructor operators in patterns

The standard library binds `with ps , qs , eq , ↭ ← helper …` and
`let ps , qs , eq , ↭ = …` while the permutation relation `_↭_` is in
scope. Pinned Agda 2.8.0 reads `↭` as a pattern variable there. Probes
against it show the same for a function operator `_↭_`: a part of an
operator that is not a constructor or pattern synonym names a variable in
a pattern.

Patterns now resolve operators with only constructors and pattern
synonyms as candidates. This covers argument, with, and inversion
patterns, lambda and let binder patterns, and `using` bindings. A pattern
that applies a non-constructor operator is still rejected, now because a
variable is applied to arguments. A clause head keeps the full operator
set, because it may define an operator function. Only when no reading of
the head succeeds, a constructor-only reading is tried, and it is used
only when its root is a constructor or pattern synonym operator, which
only a let binding accepts. A function clause such as `f ↭ = ↭` with
`_↭_` in scope therefore remains rejected, although Agda accepts it.

The colocated equations in `patterns.agda` bind `↭` in a with binding and
in a let binding while the datatype `_↭_` is in scope. Pinned Agda and
agx both check them. At the pinned revision,
`Data.List.Relation.Binary.Permutation.Setoid.Properties` checks with 228
definitions, together with two dependent modules. Fourteen other modules
that failed at the same with binding now stop at an absurd instance
pattern in `Data.Nat.Primality`.
