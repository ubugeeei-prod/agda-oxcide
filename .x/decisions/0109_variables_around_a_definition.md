# 0109: Indices may determine a variable bound around the definition

## Decision

When a clause matches on a constructor of an indexed family, unifying the
indices may give a value to any variable in scope: a parameter of the
enclosing module, a variable of the clause that a local definition stands
in, a variable around a function given by clauses. Until now only the
variables that the definition's own patterns bind could be determined.

A function given by clauses, `λ where …` or `λ { … }`, that is an argument
of an application is checked after the result of the application has been
compared with the expected type, when its own result type is not yet known.

## Rationale

`≡-go x≡y (relTo y∼z) = relTo (case x≡y of λ where refl → y∼z)` in
`Relation.Binary.Reasoning.Base.Single` matches on `refl : x ≡ y` inside a
function whose `x` and `y` belong to the clause around it. It stood before
218 modules of the standard library fixture.

A definition is elaborated over the whole context and is a function of all
of it, so a clause may learn about any of those variables; the kernel's case
tree does not change, since the match itself is on the definition's own
argument. Upstream has allowed this since module parameters became
instantiable. The restriction here was a caution that rejected what
upstream accepts, in a `where` block and for a module's parameter too.

In `case x≡y of λ where refl → y∼z` the result type of the function is the
motive of `case_of_`, a metavariable until the application's result is
compared. Checked before that, the clause solved it in a context where `y`
was already `x`, and the answer did not fit outside the clause. Upstream
postpones a function given by clauses whose type is not known.

## Evidence

A named case in `indices_test`: a module parameter determined by a match,
with the function used from outside; a variable of the enclosing clause
determined in a `where` block; and two functions given by clauses under
`case_of_`. The case replaces one that asserted the old restriction.
Upstream Agda 2.8.0 accepts the four sources. 123 of the 1,187 modules of
the fixture check.
