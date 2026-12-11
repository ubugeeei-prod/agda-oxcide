-- feature: telescopes/telescope bindings
-- expect: accept
module ch06_telescopes.ex01_dependent_bindings where

-- A telescope is a sequence of typed bindings in which each type may
-- depend on the variables bound before it.

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A zero
  _∷_ : {n : Nat} → A → Vec A n → Vec A (suc n)

length : (A : Set) (n : Nat) (v : Vec A n) → Nat
length A n v = n
