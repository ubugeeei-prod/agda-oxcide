# 0111: A name that openings bring twice is ambiguous

## Decision

When an opening brings a name that already stands for something else where
the opening is written, the name becomes ambiguous. Opening is no error; a
use of the name is. The name keeps every meaning it could have, and the
error names them.

Three things are not ambiguous. A definition reached a second way, through
another module or another opening of the same one, is itself. Constructors
share a name and stand side by side, as before. Of two fields the later is
taken, as before; the copies that applying a record's module makes of its
fields count as fields.

In a pattern only constructors and pattern synonyms count. A name that is
ambiguous between other things is a variable there, and one that could be a
constructor is that constructor. A binder of the name is a variable.

An opening with `public` makes what it brings the module's own. There a
name that the module already exports as something incompatible is declared
twice, and the opening is refused.

## Rationale

The later opening used to win. `open A` and `open B` with an `x` in both
made `x` mean `B.x`, where upstream reports `AmbiguousName`; a program that
upstream rejects was accepted and given a meaning. The same held for a
definition followed by an opening that brings its name.

Upstream resolves a name to everything in scope under it and accepts the
result when it is one definition, only constructors, only fields, or only
pattern synonyms. For `public` it compares what the opening brings with the
module's own names and reports `ClashingDefinition` unless both are
constructors or both are fields. The kind of a name survives module
application, so `open R r public` twice over different records exports
their fields side by side: `Algebra.Bundles` exports `*-identity` both from
`IsNonAssociativeRing` and from `UnitalMagma`. A table of the definitions
that name a field, copies included, makes the same distinction here.

## Evidence

Upstream Agda 2.8.0 and agx agree on twenty-one sources: uses in an
expression, as an operator, and in a pattern; binders; the same module
opened twice; `hiding`; an opening in a nested module; a definition
followed by an opening; and for `public` the same thing twice,
constructors, fields, a definition of a record's module, and a private
name.

Of the 1,187 modules of the standard library fixture none fails with an
ambiguity or a clash, and the 172 that checked before still do.

Two named cases in `imports_test` cover these. `imports.agda` models what a
name stands for as one definition, shared constructors, or several things,
and proves that a definition reached twice is itself, that two definitions
are ambiguous, that an ambiguous name stays so whatever is opened later,
that no constructor is lost when constructors are merged, and that what a
public opening is admitted with never leaves an exported name ambiguous.

## Open questions

- Two fields of one name are not told apart by the type of the record they
  are applied to; the later one is used. Upstream resolves them by type and
  fails when it cannot.
- Modules of one name that are opened are joined and not compared.
- Pattern synonyms that share a name are refused where they are declared.
