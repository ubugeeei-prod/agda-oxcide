-- feature: with_abstraction/lhs_let_bindings
-- expect: accept
-- A left-hand side binding `using p ← e` unpacks a record without
-- abstracting; its variables are in scope in later with-clauses.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex19_lhs_binding where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Sigma

module _ {A : Set} where
  data Vec : Nat → Set where
    []  : Vec zero
    _∷_ : ∀ {n} → A → Vec n → Vec (suc n)

  _×_ : (B C : Set) → Set
  B × C = Σ B (λ _ → C)

  splitAt : ∀ m {n} → Vec (m + n) → Vec m × Vec n
  splitAt zero    xs       = ([] , xs)
  splitAt (suc m) (x ∷ xs) using (ys , zs) ← splitAt m xs = (x ∷ ys , zs)

  contrived : ∀ m {n} → Vec (m + n) → (Vec m → Bool) → (Vec n → Bool) → Bool
  contrived m xs p q using (ys , zs) ← splitAt m xs
                     with p ys
  ... | true = true
  ... | false with q zs
  ...   | true  = false
  ...   | false = true
