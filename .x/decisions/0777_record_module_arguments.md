# Infer shared module arguments from record fields

At `4a9bb909`, `Haskell.Prim.Monoid` stopped at line 78 before the target
field types could constrain `iDefaultMonoidList`. A module used inside
a record expression supplies several fields from one application. All
selected fields must agree on the application's implicit arguments.

Use the existing local type deferral while applying this module, restoring
the original mode on return or failure. The enclosing declaration already
checks the entire range of new metavariables. Overriding every field leaves
no evidence for the omitted type and must still fail. Ordinary standalone
module applications retain their original checking boundary.

The second failure at line 114 involved a copattern lambda. Recognize
projections by the candidate lookup the clause compiler uses, so that
opening two records with the same field is allowed. The expected record
must resolve the candidates. Apply local deferral at the end of a
copattern group just as at the end of an ordinary function, allowing
the field type to determine the implicit argument of `id` in the lambda.

Agda 2.8.0 and agx agreed on shared, filtered and overloaded fields,
arguments constrained by a later field check, conflicting types, unrelated
projections, an unconstrained standalone application and arguments left
unsolved by field overrides. Both checked the pinned Monoid module with
the library options. agx reported 118 definitions. Data.Ord and
Law.Applicative then reached an unsupported `open` in an instance block
in Prim.Applicative at line 45.

See the [successful control workload](../bench/history/2026_12_12_record_module_arguments/README.md).
