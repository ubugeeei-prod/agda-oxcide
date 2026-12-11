-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module no_eta where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Cell : Set where
  no-eta-equality
  constructor cell
  field
    value : Nat

eta : (c : Cell) → c ≡ cell (Cell.value c)
eta c = refl
