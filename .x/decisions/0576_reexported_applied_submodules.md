# Re-exported submodules of an applied module keep their parameters

`Monoidal/Interchange/Braided.agda:51:1` writes

```agda
module swapInner {W X Y Z} = _≅_ (swapInner {W} {X} {Y} {Z})
```

where `_≅_` is the record module that `Construction.Core.Shorthands`
re-exports with `open Morphism public using (module _≅_)`, and `Morphism`
is `Categories.Morphism 𝒞`, already applied. agx reported "applying a module
that has no definition taking its parameters". Five agda-categories
modules stopped there.

## Cause

`Imports.foreign` marks the names that `open M public` re-exports inside a
parameterized module. When `M` still takes parameters, those parameters
are not parameters of the module that re-exports the names, so agx sets
their parameter count to zero and marks them re-exported. It did this for
the submodules of `M` too. In an applied `M`, what a submodule's
definitions still take are the submodule's own parameters, such as the
`{A B}` and the record value of the record module `_≅_`. With them marked,
no definition of `_≅_` took parameters, and the module could not be
applied.

Agda's `open` only re-exports names. It never changes a module's
telescope, so `Shorthands._≅_` takes the same parameters as `Morphism._≅_`.

## Change

`foreign` now reads the module being opened. When its own definitions
take no parameters, as after an application, its submodules pass through
unchanged and only its top-level names are marked. A module that still
takes parameters, or one without definitions of its own, keeps the
earlier treatment.

## Evidence

- An `applied_modules` test applies a re-exported record module of an
  applied module to a record value and uses a field of a re-exported record
  module of an unapplied one. Pinned Agda 2.8.0 checks both.
- A testbox corpus run of this change with
  [record 0577](0577_imports_apart_from_modules.md), at `--jobs 12` on top
  of records 0574 and 0575, took agda-categories from 424 to 428 of 502
  with no module lost. This change gains `Monoidal/Interchange/Braided`,
  `Monoidal/Interchange/Symmetric`, and `Functor/Monoidal/Tensor`. The
  standard library stayed at 937 of 1187 and the Agda fixture at 5 of 36.
