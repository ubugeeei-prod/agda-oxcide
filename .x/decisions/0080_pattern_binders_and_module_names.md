# 0080: Pattern binders in function types, and other names for a module

## Decision

A function type may bind a pattern in place of names: `((a , b) : Σ A P) → T`.
One unnamed variable is bound, and each name of the pattern becomes a
definition, local to the rest of the type, whose value is the projection it
stands for. The pattern must be the constructor of a record with eta, applied
to a pattern for every field. The names shadow variables of the same name and
are gone after the type. A pattern in a lambda binder or in a parameter
telescope is reported as unsupported.

`module N = M directive` gives the contents of `M`, after the directive,
another name, and `open module N = M directive` also opens them. Applying a
module to arguments stays unsupported.

`hiding (x)` hides the name `x` and the module `x`; `hiding (module x)` hides
the module only.

## Rationale

All three stood between `Data.Product.Base` and the 598 modules of the
standard library fixture that import it.

A record with eta is its constructor applied to its projections, so such a
pattern cannot fail and needs no case analysis: it only names the projections.
Local definitions are how `let` is already elaborated, and they unfold during
conversion, so `B a` in the rest of the type is `B (fst p)` whenever that
matters.

The hiding rule was wrong in both directions before two attempts. Hiding had
removed a module together with a name for both forms, so
`hiding (module Σ)` also hid the type `Σ`; a first correction kept the module
when the name was hidden, which upstream does not.

## Evidence

Named cases in `expression_test`, `declarations_test`, and `imports_test`.
Checked by upstream Agda 2.8.0 and agx with the same result: a source with
dependent, nested, and computing uses of pattern binders, one where the
pattern shadows a universe variable, a source with five module aliases, and
four combinations of hiding a record's name or module.

`Data.Product.Base` now gets from line 111 to line 173. There
`dmap′ f g = dmap f g` needs unification to solve a family applied to the
projections of a variable, by treating that variable as a pair.

## Open questions

- The count for the standard library fixture is unchanged: 12 of 1,187. The
  module that most others import needs, next, pattern unification up to eta
  for record variables.
- Each name of a pattern binder is a global definition over the whole
  context and is counted among a file's definitions.
- A pattern must name every field; hidden fields cannot be skipped.
