# 0086: A record with an empty field is empty

## Decision

An absurd pattern `()` is accepted for a record with eta-equality when one of
its fields has an empty type, and a case with such an argument needs no
clause. The rule applies again to a field that is itself such a record. It
does not apply to a record without eta-equality, and not to a datatype: a
datatype is empty only when no constructor fits the indices, whatever the
constructors take.

## Rationale

`Data.Empty` defines `⊥` as `Irrelevant Empty` and eliminates it with `()`,
and 692 modules of the standard library fixture import it. A value of the
record would give a value of each field, so the rule is sound for any
record; upstream applies it to records with eta-equality only, and so does
this. A record with eta-equality is not recursive, so the search ends; a
bound on its depth is kept all the same.

## Evidence

A named case in `clauses_test`: `Irrelevant Empty`, relevant and irrelevant;
an empty field nested in two records; an equation that cannot hold as a
field; a case that needs no clause; and the four things the rule does not
cover. Upstream Agda 2.8.0 agrees on each, including the two records it
calls "not obvious".

`indices.agda` proves that a record with an empty field is empty, through
nesting, and that a record whose fields have values has one.
