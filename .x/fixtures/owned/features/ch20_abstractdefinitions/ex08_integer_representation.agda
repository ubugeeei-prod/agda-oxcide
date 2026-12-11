-- feature: abstract_definitions/examples
-- expect: accept
-- note: adapted from the Agda user manual (abstract-definitions), MIT license
module ch20_abstractdefinitions.ex08_integer_representation where

-- Integers as differences of naturals, with the representation hidden: a
-- client can build integers but reasons only through `invℤ`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    proj₁ : A
    proj₂ : B

module Integer where
  abstract
    ℤ : Set
    ℤ = Nat × Nat

    0ℤ : ℤ
    0ℤ = 0 , 0

    _+ℤ_ : (x y : ℤ) → ℤ
    (p , n) +ℤ (p' , n') = (p + p') , (n + n')

    -ℤ_ : ℤ → ℤ
    -ℤ (p , n) = (n , p)

    _≡ℤ_ : (x y : ℤ) → Set
    (p , n) ≡ℤ (p' , n') = (p + n') ≡ (p' + n)

    infixl 20 _+ℤ_
    infix 10 _≡ℤ_

    private
      postulate
        +comm : ∀ n m → (n + m) ≡ (m + n)

    invℤ : ∀ x → (x +ℤ (-ℤ x)) ≡ℤ 0ℤ
    invℤ (p , n) rewrite +comm (p + n) 0 | +comm p n = refl

open Integer

client : (x : ℤ) → (x +ℤ (-ℤ x)) ≡ℤ 0ℤ
client = invℤ
