# 0079: Notations from `syntax` declarations

## Decision

`syntax f a (λ x → b) = p₁ x p₂ a p₃ b` is parsed and registered. The
notation is put in scope under the operator name its parts spell with a hole
for every argument and bound name (`p₁_p₂_p₃_`), with the fixity of `f`. The
generic resolver reads it like any operator. The elaborator then applies `f`
to the holes in the order of `f`'s arguments, and turns an argument that the
declaration wrote as `(λ x → b)` into a function of the name found in the
hole `x`.

The notation follows `f` through `using`, `hiding`, and `renaming`. A
declaration is rejected when a hole is missing from the notation, occurs
twice, or shares its name with another hole, and when the notation has no name
part or two holes side by side. Two name parts side by side are reported as
unsupported.

## Rationale

`Data.Product.Base` of the standard library declares `Σ[ x ∈ A ] B` and uses
it a few lines later, and 578 of the 1,187 modules of the fixture import it,
directly or not. The standard library has 82 such declarations; most of the
rest are the steps of equational reasoning, which are operators with outer
holes whose arguments are rearranged.

A notation needs nothing from the resolver that an operator does not. Putting
it in scope as an operator name keeps the resolver unaware of it, and the
existing index from name parts to operators finds it.

The bound name is an atom while operators are resolved and is only bound when
its argument is elaborated, so the body is resolved before its binder exists.
That is sound here because resolution classifies an unknown name as an atom
either way; it would not be if a notation could bind a name that is also a
name part.

## Evidence

A source with `Σ[ x ∈ A ] B`, `∃[ x ] B`, nested uses, and a reasoning chain
`x ≡⟨ p ⟩ q ≡⟨ r ⟩ s ∎` is accepted by upstream Agda 2.8.0 and by agx. Five
import directives give the same result in both: the notation is available
exactly when its name is imported, under any new name. Three named cases in
`declarations_test` cover binding, argument order, fixity, the malformed
declarations, and imports. `Data.Product.Base` now gets from line 58 to line
111, where a function type binds a pattern.

The elaboration of a `syntax` declaration has since moved from
`declarations` into `notations`, with these cases in `notations_test` and a
specification of holes and name parts in `notations.agda`.

## Open questions

- The operator name of a notation shares the namespace of ordinary names. A
  function named `_⊞_` and a notation `m ⊞ n` shadow each other.
- Two name parts side by side are accepted upstream.
- A notation cannot be used in a pattern, as a section, or with its bound
  name written as anything but one name.
- Next for the standard library: pattern-matching binders
  (`((a , b) : Σ A P) → …`), a generalizable variable in a module telescope,
  pattern synonyms with hidden arguments, and named `where` modules.
