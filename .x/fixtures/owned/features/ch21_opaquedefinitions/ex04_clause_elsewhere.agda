-- feature: opaque_definitions/unfolding_opaque_definitions
-- expect: accept
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex04_clause_elsewhere where

-- Unlike abstract definitions, opaque ones can be unfolded selectively:
-- a block in another module names `ℤ` in an `unfolding` clause.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    proj₁ : A
    proj₂ : B

module Integer where
  opaque
    ℤ : Set
    ℤ = Nat × Nat

    _≡ℤ_ : (x y : ℤ) → Set
    (p , n) ≡ℤ (p' , n') = (p + n') ≡ (p' + n)

    _+ℤ_ : (x y : ℤ) → ℤ
    (p , n) +ℤ (p' , n') = (p + p') , (n + n')

    _*ℤ_ : (x y : ℤ) → ℤ
    (a , b) *ℤ (c , d) = ((a * c) + (b * d)) , ((a * d) + (b * c))

    infix  10 _≡ℤ_
    infixl 20 _+ℤ_
    infixl 30 _*ℤ_

module Integer-ring where
  open Integer

  opaque
    unfolding ℤ

    distlℤ : ∀ x y z → x *ℤ (y +ℤ z) ≡ℤ x *ℤ y +ℤ x *ℤ z
    distlℤ (a , b) (c , d) (e , f) = use-nat-solver where postulate
      use-nat-solver
        : a * (c + e) + b * (d + f) + (a * d + b * c + (a * f + b * e))
        ≡ a * c + b * d + (a * e + b * f) + (a * (d + f) + b * (c + e))
