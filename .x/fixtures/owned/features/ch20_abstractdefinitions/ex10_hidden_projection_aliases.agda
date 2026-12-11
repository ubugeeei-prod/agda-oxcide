-- feature: abstract_definitions/examples
-- expect: accept
-- note: adapted from the Agda user manual (abstract-definitions), MIT license
module ch20_abstractdefinitions.ex10_hidden_projection_aliases where

-- Abstract aliases for the projections let a signature talk about the
-- representation. Keeping them private stops the details from leaking.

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

  0ℤ : ℤ
  0ℤ = 0 , 0

  _≡ℤ_ : (x y : ℤ) → Set
  (p , n) ≡ℤ (p' , n') = (p + n') ≡ (p' + n)

  private
    postulate
      +comm : ∀ n m → (n + m) ≡ (m + n)

    posZ : ℤ → Nat
    posZ = proj₁

    negZ : ℤ → Nat
    negZ = proj₂

    shape-of-0ℤ : ∀ (x : ℤ) (is0ℤ : x ≡ℤ 0ℤ) → posZ x ≡ negZ x
    shape-of-0ℤ (p , n) refl rewrite +comm p 0 = refl
