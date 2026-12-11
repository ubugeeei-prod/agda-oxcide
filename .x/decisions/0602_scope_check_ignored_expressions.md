# Scope check the expressions that Agda ignores

Pinned Agda 2.8.0 accepts three kinds of expression that it never type
checks, with a warning:

- the right-hand side of a clause with an absurd pattern
  (AbsurdPatternRequiresAbsentRHS);
- the value of a field that the record does not have (TooManyFields);
- a second value for a field of a record expression or update
  (DuplicateFields). The first value is used.

It scope checks each of them first, so `f () = nope` and
`record { a = x ; b = nope }` are rejected with NotInScope, and
`f () = 1 + + 2` with NoParseForApplication. agx rejected all of them,
which made `ch07/ex14` and `ch09/ex13` wrong rejections.

## Decision

`Heads.scope_only` follows an expression as Agda's scope checker would and
type checks nothing. A name must be a variable of the context, a variable
bound by the clause's patterns or by a lambda or function type inside the
expression, a name in scope, or a sort such as `Set₁`. An operator
application is read with the same resolver as elaboration, which fails as
Agda does on a sequence it cannot parse. The check returns `false` for a
form it does not follow: a let, a pattern-matching lambda, a binder with a
pattern or tactic, a do block, an idiom bracket, a record built from
modules, and a name that two openings bring. The caller then refuses the
expression as unsupported, so such an expression is never accepted
unchecked.

An absurd clause whose right-hand side passes reports
AbsurdPatternRequiresAbsentRHS and stays absurd. A where block, rewrite, or
with on an absurd clause is still unsupported: Agda checks a where block
there, which agx does not yet do.

A record expression keeps the first value of each field. The values of
unknown fields and the later values of known ones are scope checked, then
DuplicateFields and TooManyFields are reported with Agda's text, including
"but it would have the field…" for an update that leaves fields unchanged.
Both warnings stay decided in `Warning_triggers`: under `-Werror` agx stops
where Agda does.

## Evidence

Pinned Agda 2.8.0 and agx agree on 69 probes: 26 absurd right-hand sides,
the 20 forms of `heads_test.ml`, 7 absurd patterns in pattern lambdas,
copatterns, and with-clauses, and 16 record expressions and updates. The
tests in `heads_test.ml`, `records_test.ml`, `expression_test.ml`, and
`check_test.ml` cover the accepted, the NotInScope, and the refused forms,
and the warning texts.

Open question: a where block below an absurd clause is checked by Agda and
refused by agx.
