# Resolve overloaded projections as Agda does

`ch24_copatterns/ex15_ambiguous_projection` was a known wrong acceptance.
When two opened modules brought fields with different projections under one
name, agx kept the later one and checked every use against it. Pinned Agda's
scope checker keeps every field the name can stand for (`FieldName` in
`Agda.Syntax.Scope.Monad`), and `inferOrCheckProjApp`
(`Agda.TypeChecking.Rules.Application`) chooses among them at each use.

agx now follows that rule:

1. Opening keeps fields of one name side by side when they project with
   different projections. A copy made by module application before its record
   value was given still projects and counts as its original projection
   (`projOrig`); one made from a given record value is a function of its own.
2. Applied to a visible argument, the record type of the first one, the
   principal argument, chooses. Its type must be a record type, or the name is
   refused ("principal argument … should be of record type"). A projection
   matches when it projects from that record. A copy from a record value is
   tried as Agda's `getDefType` tries a function: its type includes the
   parameters of the modules it is defined in, so it matches when its first
   argument has the record type, or when it is projection-like, with the
   record's parameters before that argument. Several matches, after grouping
   copies of one projection, are refused, as are none.
3. Without a visible argument the expected type chooses the record's own
   field. Without an expected type the name is refused ("not applied to a
   visible argument").
4. A postfix projection `r .π` is the same application with `r` as the
   principal argument. A copattern chooses the field of the record being
   defined, as `disambiguateProjection` does in `Agda.TypeChecking.Rules.LHS`.
5. Agda postpones the choice while the principal argument's type is a
   metavariable. agx cannot postpone it, so it refuses the name. This is
   stricter than Agda, never more permissive.

Evidence: probes against Agda 2.8.0 agreed on every verdict, including a copy
in a section or `where` block that does not match, a top-level copy from a
postulated record value that makes the name ambiguous, and copies of one
projection made with different parameters. The corpus comparison on a testbox
(base `a7314656`) accepted 2 more `standard_library` modules and 14 more
`agda_categories` modules, with no module regressing.
