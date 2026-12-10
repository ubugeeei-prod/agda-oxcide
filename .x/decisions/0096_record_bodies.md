# 0096: Declarations after the fields of a record

## Decision

What follows the fields in a record declaration is the rest of the record's
module. It is elaborated over the record's parameters, hidden as they are
for a projection, and one value of the record; a field named there is the
projection of that value. Seen from outside, each such declaration is a
function of the parameters and of a record value, like a projection.

The record's constructor is in scope after the declaration, not inside it.

A field that a record expression does not give is a metavariable, as an
underscore in its place would be.

A declaration between two field blocks is not implemented and is reported.

## Rationale

`Relation.Binary.Bundles.Raw` defines `_≉_` after the fields of `RawSetoid`,
and the algebraic hierarchy of the standard library is built this way; the
missing feature stood before 493 modules of the fixture. A module with
parameters already elaborates its body over a context and exports it from
outside that context; the body of a record is the same with the record's
value as one more parameter. `rawSetoid = record { _≈_ = _≈_ }` in the same
file leaves `Carrier` to be inferred.

Upstream rejects a use of the constructor inside its own record as not in
scope, so declaring it before the body accepted programs that upstream
rejects.

To let a module application find the parameters later, a name now carries
how many arguments it takes for the modules it is seen through; nothing
uses the count yet.

## Evidence

Named cases in `records_test`: definitions after the fields used qualified
and after opening the record, with the parameters given and inferred;
private names; a module inside and its public opening; a record inside a
module with parameters; the constructor inside its record; and a declaration
between fields. A case in `expression_test` leaves fields out of record
expressions, inferred and not. Upstream Agda 2.8.0 agrees on nine sources.

`records.agda` declares a record with definitions after its fields and
proves what they mean from outside, and that a field left out of a record
expression is found.

## Open questions

- Definitions between fields, which upstream allows.
- Opening a record's module for one value, `open R r`, which is how the
  standard library uses most of these declarations.
