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

## Update: copies and qualified names

The agda-categories corpus showed three gaps, and the rule changed as
follows:

- A copy remembers its original projection together with the position of
  the record value among its own arguments. Applying a module again keeps
  the origin while that position is not among the arguments it supplies.
  Before, a module applied to all of its parameters lost the origin of a
  copy it had made, and `Categories.Morphism.Isomorphism` saw two candidates
  where Agda sees one.
- A definition copied in a record's module after its fields takes the
  record's value, and Agda treats it as projection-like. It matches exactly
  when the principal argument has that record type. Applying a module keeps
  this while the value is not supplied. Any other copy from a given value is
  tried with its whole type, so it matches only when its first argument has
  the record type. Among a record's fields, the context binds the earlier
  fields as variables, as in Agda, so a copy made there from a field can
  match through that field's type: Agda then reports several candidates
  too. This replaces the earlier projection-like guess from argument
  counts, which matched module parameters of a record type.
- A qualified name looks in every module of its first name, as Agda's
  `resolveName` does, and fields with different projections found there
  are candidates of one overloaded projection. Joining modules of one name
  used to drop such a name (`dinatural.α` in `Categories.Diagram.End`,
  `Equiv.sym` in `Categories.Diagram.Pullback.Properties`).

The feature cases `ch24_copatterns/ex16` to `ex19` pin these verdicts, and
each was checked against pinned Agda 2.8.0.

Two refinements came with `--no-projection-like` support (decision 0539):

- A copy of a projection that is given a variable for the record value
  stays a projection of that variable's slot, as Agda's `copyDef` keeps it,
  unless the module was checked with `--no-projection-like`. Inside the
  module the copy already takes the variable; outside, the variable is an
  argument again. A group of copies of one projection is represented by a
  copy that still takes the record value where there is one.
- Opening keeps distinct definitions of a field name side by side even when
  they copy one projection, as Agda's scope checker keeps distinct names.
  They count as one candidate only where the name is used. Before, the later
  one replaced the other, so a projection opened beside a copy from a given
  variable was no longer overloaded and its use was not refused as Agda
  refuses it.
