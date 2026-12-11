-- feature: abstract_definitions/examples
-- expect: reject
-- agda-error: ℤ !=< (
-- note: adapted from the Agda user manual (abstract-definitions), MIT license
module ch20_abstractdefinitions.ex09_reject_representation_inside_signature where

-- Even inside an abstract block, `ℤ` does not unfold in a type signature,
-- so `proj₁ x` for `x : ℤ` does not type check there.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    proj₁ : A
    proj₂ : B

open _×_

abstract
  ℤ : Set
  ℤ = Nat × Nat

  shape : (x : ℤ) → proj₁ x ≡ proj₁ x
  shape x = refl
