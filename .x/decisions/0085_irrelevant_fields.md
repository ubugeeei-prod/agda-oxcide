# 0085: Irrelevant fields hold the erased value

## Decision

A record remembers which of its fields are irrelevant. The projection of such
a field from a value that is not a constructor is the erased value, in a case
tree that takes the record apart and in eta-equality, which does not compare
the field. A pattern that takes a constructor apart binds an irrelevant field
to the erased value, not to an unknown, and a record expression erases an
irrelevant field as an application erases an irrelevant argument.

The projection function of an irrelevant field cannot be used in an
expression, in any position.

## Rationale

Irrelevant arguments were already erased where they are applied, so that all
of them are convertible. Three paths produced a value for an irrelevant field
that was not the erased one, and each made the checker reject what upstream
accepts:

- `keep [ a ] = [ a ]` on a variable `r` gave `[ _ ]`, and comparing that with
  `r` compared the erased value with a projection of `r`;
- a pattern `(a , b)` bound the irrelevant `b` to a variable, so two such
  patterns gave different values;
- `record { irrelevant = x }` kept `x`.

The projection was accepted inside an irrelevant argument. Upstream rejects
it everywhere unless `--irrelevant-projections` is given, which is not safe
and is not implemented, so those programs were accepted here and rejected
there.

## Evidence

Named cases in `unify_test` and `eval_test` build a record with an irrelevant
field in the kernel: eta-equality ignores the field, a relevant field is
still compared, and a split on a variable gives the erased value. Cases in
`elab_test` check `keep b ≡ b`, a constructor with an irrelevant argument
taken apart and rebuilt, and a record expression against a constructor; cases
in `elab_test` and `expression_test` check that the projection is refused in
both spellings. Upstream Agda 2.8.0 agrees on each source.

`unify.agda` states, for a record with one irrelevant field, that a value is
its constructor applied to its relevant field and anything, and that two
values with the same relevant field are equal.
