# 0083: Definitions by the fields of a record result

## Decision

A function whose result is a record with eta-equality can be defined by
clauses that project the result, `fst (pair n) = …` or `pair n .fst = …`.
The clauses are split by the field they define. Each field becomes a function
of its own over the arguments of the function, with the field's type at the
function applied to those arguments, and the function is the record's
constructor applied to the field functions. A projection around another is
taken off when the inner field's function is defined in its turn, so
projections nest, and patterns after a projection are patterns of the field's
function.

`r .π` in an expression is the field `π` of `r`.

The fields are defined in the order in which they are first given. While one
is defined, an earlier field is known only if all of its clauses come before
the first clause of the one being defined.

The clauses of an irrelevant field may match on irrelevant arguments and use
irrelevant variables. The field itself holds the erased value.

Not implemented, and reported as such: a record without eta-equality, and a
function with some clauses by projection and others not.

## Rationale

`Data.Irrelevant` defines `recompute` this way and stood before 694 modules of
the standard library fixture.

For a record with eta-equality every value is the constructor applied to its
projections, so the function the clauses describe is the constructor applied
to the field functions, and conversion needs no new rule: both sides of
`f x = g y` unfold to constructors and are compared field by field. A kernel
rule that reduces `π (f x)` and leaves `f x` alone would need typed
conversion to compare two such functions.

For a record without eta-equality that unfolding is not an equation of the
language: upstream rejects `w n ≡ wrap n` by `refl`. Those need the kernel
rule, and with it coinduction.

Upstream checks clause by clause, so a clause sees the clauses before it.
Here a field's clauses are compiled together. Showing a field only when all
of its clauses are behind shows no more than upstream has seen, so nothing is
accepted on the strength of a clause that upstream has not reached. It can
show less: clauses of two fields that alternate, where a later field's type
depends on an earlier field, are rejected here and accepted upstream.

Termination needs nothing new. The function calls its field functions on the
same arguments and they call it back, so a cycle decreases only if a
recursive call does.

## Evidence

Named cases in `copatterns_test`: both spellings and their agreement, eta
against the constructor, recursion, `with`, alternating clauses, nested
projections, patterns after a projection, hidden arguments, a dependent
field, the order in which fields are known, a missing field, a result that is
no record, a field of another record, recursion that does not decrease, an
irrelevant field, and the two forms that are not implemented. A case in
`expression_test` covers `r .π`. Seventeen sources were compared with
upstream Agda 2.8.0, which agrees on each except the two forms reported as
not implemented.

`copatterns.agda` proves that a function into a record with eta-equality is
the constructor applied to its fields and that the fields of the constructed
function are the field functions; that splitting drops and repeats no clause
and gives each part only its own; and that the relation "shown to" between
parts orders their clauses, is transitive, and never holds both ways.

## Open questions

- Alternating clauses of dependent fields, as described above.
- A hidden pattern directly after the projection of a function whose last
  argument is hidden is refused: the patterns before and after the projection
  are joined, and the hidden one would be read as that argument.
