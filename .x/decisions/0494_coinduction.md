# Coinduction

## Decision

Check coinductive records, definitions by copatterns of records without eta,
and Agda's guardedness, the way Agda 2.8.0 does.

- A `coinductive` record has no eta-equality. Agda ignores `eta-equality` on
  it with the `CoinductiveEtaRecord` warning; the `ETA` pragma turns eta on,
  and `--safe` refuses the pragma. No clause matches on a coinductive record
  (`Pattern matching on coinductive types is not allowed`).
- A definition by copatterns of a record without eta installs a new case-tree
  leaf, `Copattern { record; fields }`, after the binders of its arguments.
  Evaluation leaves the application stuck (`VBlocked` with the rigid
  blocker). Projecting field `i` of the stuck application runs
  `fields.(i)`, the function that the clauses of that field define, on the
  same arguments. Nothing else unfolds it, so conversion never expands an
  infinite value, and without eta two such values are equal only when they
  are the same application. A record that clauses can match on without eta
  (one declared with `pattern`, or a recursive one without a directive)
  refuses copatterns with Agda's message
  `Copattern matching is disabled for record R`.
- Termination checking adds Agda's guardedness parameter to every call
  matrix of a group that contains a field function under at least one
  recursive coinductive projection, and only under `--guardedness`. The
  corner of the matrix is `decr (projsCaller - projsCallee)`: the recursive
  coinductive projections that define the caller, less those that eliminate
  the call. A call in an argument of a function or a variable gets
  `Unknown`, as do all calls of a function whose type does not end in a
  datatype or record under `--without-K`. A call to a definition by
  copatterns is a call to each of its field functions, with the arguments
  in the same positions, as Agda's clauses for the fields are clauses of
  one function. The projections of coinductive records are opaque in
  structural comparison.

## Rationale

Agda's `TermCheck.compareArgs` computes the guardedness from projection
patterns, and `TermCheck.function` makes a call under a constructor count as
guarded only for a call to a record type (issue #5823); a call under a
coinductive record constructor is therefore not guarded, as the owned case
`ch42_coinduction/ex09_cons_not_guarding` shows. With the default cut-off of
0, `Order.decr` maps a positive difference to `Lt`, zero to `Le`, and a
negative one to `Unknown`, so agx's three orders represent the parameter
exactly. Without `--guardedness`, `withOrWithoutDotPatterns` does not accept
termination whose only evidence is guardedness, which is the same as leaving
the parameter out.

Agda's `isCoinductiveProjection True` counts a projection only when its
field type mentions a name of the record's mutual block. agx finds the block
by following the constructor types of datatypes and records from the field
type back to the record. Agda's occurrence graph also passes through
functions, so agx counts a subset of Agda's recursive projections: it can
reject a guarded definition that Agda accepts, never the other way.

Agda compares a projection elimination of a call with a projection pattern
of the caller (`compareProj`). agx leaves projection positions out of both
the rows and the columns. The remaining arguments keep their positions,
because every clause of a definition by copatterns takes all arguments of
the function before its projection; the only evidence lost is an earlier
field counting as smaller, which can only reject more.

A copattern leaf, rather than Agda's clauses with projection patterns,
keeps the existing case-tree compiler: each field is still compiled as a
function of its own by `Copatterns.plan`. Records with eta keep their
translation to the constructor applied to the field functions, which is
the same function there.

## Evidence

- Owned feature cases: `ch42_coinduction` ex01–ex15 except ex11 agree with
  Agda 2.8.0. ex11 (a copattern-matching lambda) is refused as before.
  `ch09_recordtypes/ex32_reject_copatterns_on_matchable` is no longer a
  wrong acceptance. `ch24_copatterns/ex12–13`,
  `ch23_withabstraction/ex14`, `ch43_sized_types/ex15`,
  `ch33_safe_agda/ex11`, and `ch09_recordtypes/ex33–35` now agree with Agda.
- Unit cases in `copatterns_test.ml` and `records_test.ml`: projection
  reduces and a value stays stuck otherwise; unguarded, re-projected, and
  argument calls are rejected; a non-recursive coinductive projection does
  not guard; a guarded mutual call through an ordinary function is
  accepted.

## Open questions

- `INLINE` on a coinductive constructor turns a clause returning it into
  copattern clauses in Agda. agx refuses the pragma on such a constructor.
- Copattern-matching lambdas (`λ where .hd → …`) are still refused.
- Musical coinduction (`∞`, `♯_`, `♭`) is the next step.
