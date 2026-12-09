# 0061: A kernel with case trees, level normal forms, and metavariables

## Decision

Add `agda-oxcide/semantics/core`. Terms are de Bruijn-indexed; values use
levels, closures, and spines. Clause-defined functions run through case trees.
Datatype parameters are erased from constructor terms. Universe levels evaluate
to maxima of atoms with offsets. Conversion and pattern unification share one
function; equations that cannot be decided are postponed.

## Rationale

The `typing` kernel has a fixed eliminator per datatype, no metavariables, and
closed universe levels. Agda programs need implicit arguments, indexed
families, universe polymorphism, and definitions by clauses, none of which fit
that term language.

Case trees make evaluation of pattern-matching definitions a sequence of slot
lookups and constructor dispatches, without re-matching clauses. Slots are
addressed by level, so a leaf body is a term over every bound slot and needs no
substitution when a split refines earlier variables.

A stuck match records what blocks it. Only matches blocked on a metavariable or
an undefined function are retried; a match stuck on a variable is final,
because left-hand-side refinement re-evaluates terms instead of mutating
values.

Literal naturals avoid unary numerals for values such as `1114112`. Refusing
overflow keeps the fast path sound without an arbitrary-precision integer.

## Evidence

Named cases cover reduction, case-tree dispatch, stuck and resumed matches,
literal arithmetic and overflow, pattern unification, postponement, eta, level
laws, the sort of level-polymorphic function types, display, and resource
limits. `core.agda` proves the `⊔` laws over ℕ and is checked by upstream Agda
2.8.0 and by the new elaborator.

## Open questions

- Conversion is untyped: eta for unit-like records between neutral values is
  missing.
- No arbitrary-precision naturals.
- Definitions always unfold; there is no lazy unfolding of constants yet.
- A separate checker for elaborated core terms is not implemented.
