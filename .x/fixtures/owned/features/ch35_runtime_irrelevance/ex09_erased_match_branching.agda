{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/rules
-- expect: reject
-- agda-error: the solution cannot be used at relevant, unrestricted modality
-- Without matching the length first, matching the erased vector would
-- determine the run-time length from erased data.
-- note: adapted from the Agda user manual (runtime-irrelevance), MIT license
module ch35_runtime_irrelevance.ex09_erased_match_branching where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

foo : (n : Nat) (@0 xs : Vec Nat n) → Nat
foo n []       = 0
foo n (x ∷ xs) = foo _ xs
