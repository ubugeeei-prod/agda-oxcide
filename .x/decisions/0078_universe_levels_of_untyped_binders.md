# 0078: Universe levels of binders and solutions that are functions

## Decision

Two changes to how the universe of an inferred type is found.

Before the sort of a function type is computed from a codomain level that
still contains a metavariable, the outstanding obligations are settled. Only a
level that is still unknown after that is equated with a fresh metavariable
that cannot mention the bound variable.

An obligation whose solution is a function is examined against the function
type its position demands: the solution is applied to the bound variable and
the type of the result is compared with the codomain.

## Rationale

A binder written without a type, as in `∀ y → B y`, gets a metavariable for
its type and one for its universe. The codomain fixes the type at once; the
universe follows from it, but only through an obligation that was settled at
the end of the declaration. Meanwhile each enclosing function type saw an
unknown level, assumed that it could not depend on its bound variable, and
equated it with a metavariable outside that binder. When the level was in
fact a universe variable bound by the signature, as in
`∀ {a} {A : Set a} → (∀ y → A) → …`, the outermost such metavariable had no
solution and was reported as an implicit argument that cannot be inferred.
Any signature with a universe variable and an untyped binder failed. In the
standard library that is `Function.Base`, which 193 other modules import.

The second failure was behind it. The family of `_$_` in `flip _$_` is solved
by `λ x → B x`. A function has no type to read off, so its obligation was
dropped and the level of the family stayed unknown.

## Evidence

Named cases in `metas_test`: an untyped binder under universe variables, with
`∀ y →` and with `(y : _) →`; a binder that nothing determines is still
rejected, as upstream rejects it; and `_|>_ = flip _$_` with universe
polymorphic `flip` and `_$_`, used at `2 |> suc`. All specifications still
check. `Function.Base` now gets from line 86 to line 191, where it declares a
function with an instance argument.

## Open questions

- Settling early only helps when the binder's type is already known. A level
  that becomes known later and depends on the bound variable still leaves an
  unsolvable metavariable; the sort should then be decided when it is known.
- Of the 1,187 modules of the standard library fixture, 10 check. The first
  failures, with the number of modules each stops: `syntax` declarations
  (`Data.Product.Base`, 396); instance argument binders (`Function.Base`,
  193); a generalizable variable in a module telescope
  (`Relation.Nullary.Recomputable.Core`, 138); pattern synonyms with hidden
  arguments (`Data.Nat.Base`, 85); named `where` modules (`Data.List.Base`,
  55); and the builtin modules for sizes, coinduction, input and output,
  strings, characters, and reflection.
