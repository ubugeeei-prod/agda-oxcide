# 0103: A name that is also a part of an operator

## Decision

A token that is a name in scope and also a part of an operator in scope can
be read either way. It is read as the name. Then:

- A clause head must define a function whose signature is waiting. If the
  reading with names as names does not, and exactly one reading that takes
  some of those tokens as operator parts does, that reading is the head.
- In an expression, if any reading that takes some of those tokens as
  operator parts parses as well, the expression is ambiguous and rejected.
- Patterns other than clause heads read names as names.

## Rationale

`Data.Parity.Base` imports the constructors `+` and `-` of `Sign` and
defines `_+_` on parities by clauses `0ℙ + p = p`; `Relation.Unary` has `⊥`
of `Data.Empty` in scope and defines `_⊥_` by `P ⊥ Q = …`. With the token
read as the name, the first token of such a clause was taken for the
function being defined. Between them these stood before 635 modules of the
standard library fixture.

Upstream considers every reading. For a clause head only those that define
the awaited function count, which picks the operator. For an expression
more than one reading is an error, and so `g + -` is rejected there: it is
`g` applied to two constructors or `_+_` applied to `g` and `-`. Reading
the token as the name alone accepted that expression.

## Evidence

A named case in `operators_test`: clauses that define `_+_` with a
constructor `+` in scope, the constructor in a pattern and alone, the
operator by its full name, and three expressions that can be read both
ways. Upstream Agda 2.8.0 agrees on six sources. `Data.Parity.Base` and
`Relation.Unary` of the fixture check; 81 of its 1,187 modules do.

## Open questions

- More than four such tokens in one sequence are refused rather than tried
  in every combination.
