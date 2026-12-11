# Match record patterns by field name

`record { f = p ; g = q }` in a pattern matches a value of a record type
whose fields include `f` and `g`. Agda checks the pattern against the
record type the clause expects, places each written pattern at its field,
and leaves every other field as a wildcard, hidden fields included.
[Agda 2.8 record patterns](https://agda.readthedocs.io/en/v2.8.0/language/record-types.html)

The written names select the candidate records with the same search a
record expression uses when its type is unknown. Patterns are resolved
before their types are known, so all candidates become the constructors of
one overloaded constructor pattern and the expected type chooses between
them, as it does for overloaded data constructors. Each written pattern is
explicit and carries its field name. Ordinary syntax only names hidden and
instance patterns, so a named explicit pattern identifies a record pattern;
alignment then places patterns by name instead of position and rejects a
name that is not a field of the chosen record. Duplicate names are
rejected before checking.

The colocated equations in `patterns.agda` match out of declaration order,
omit an explicit and a hidden field, match a hidden field by name, nest a
constructor pattern inside a field, and let the expected type choose
between records with the same fields. Pinned Agda 2.8.0 and agx both check
them. Probes against pinned Agda agree in rejecting an unknown field, a
field from another record, a duplicate field, a pattern of a non-record
type, and a wrong computed result.

At the pinned revision, `Data.List.Relation.Binary.Sublist.Heterogeneous.Properties`
failed at 610:23. It now checks with 328 definitions, together with ten
dependent sublist modules and `Function.Related`.
