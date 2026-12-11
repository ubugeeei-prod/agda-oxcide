{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/rules
-- expect: accept
-- Matching on an erased argument is allowed when at most one case is
-- valid: after matching the length, the vector has one possible shape.
-- note: adapted from the Agda user manual (runtime-irrelevance), MIT license
module ch35_runtime_irrelevance.ex08_erased_match_one_case where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

foo : (n : Nat) (@0 xs : Vec Nat n) → Nat
foo zero    []       = 0
foo (suc n) (x ∷ xs) = foo n xs
