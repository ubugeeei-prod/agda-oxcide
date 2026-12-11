-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module fin_coverage where

open import Agda.Builtin.Nat

data Fin : Nat → Set where
  fzero : {n : Nat} → Fin (suc n)
  fsuc  : {n : Nat} → Fin n → Fin (suc n)

last : (n : Nat) → Fin (suc n) → Nat
last zero    fzero = 0
last (suc n) (fsuc i) = last n i
