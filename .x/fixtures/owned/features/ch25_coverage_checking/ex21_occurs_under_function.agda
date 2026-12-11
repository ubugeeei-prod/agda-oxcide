-- feature: coverage_checking/unification
-- expect: reject
-- agda-error: Is empty: n ≡ suc (pred n) (stuck)
-- note: `n ≡ suc (pred n)` is not a cycle: `pred n` is not a constructor
-- note: form and the equation holds for n = 1. Treating it as absurd would
-- note: prove ⊥.
module ch25_coverage_checking.ex21_occurs_under_function where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

pred : Nat → Nat
pred zero    = zero
pred (suc n) = n

no-cycle : (n : Nat) → n ≡ suc (pred n) → ⊥
no-cycle n ()

absurd : ⊥
absurd = no-cycle 1 refl
