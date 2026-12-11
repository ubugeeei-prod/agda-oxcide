-- Sealed definitions imported by the sealing fixtures.

module seals.sealed where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

abstract
  secret : Nat
  secret = 1

  -- Inside the abstract block the body is visible.
  secret-is-one : secret ≡ 1
  secret-is-one = refl

  data Box : Set where
    box : Nat → Box

opaque
  hidden : Nat
  hidden = 2
