-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module le_gap where

open import Agda.Builtin.Nat

data _≤_ : Nat → Nat → Set where
  z≤n : {n : Nat} → zero ≤ n
  s≤s : {m n : Nat} → m ≤ n → suc m ≤ suc n

shrink : {m n : Nat} → suc m ≤ n → m ≤ n
shrink (s≤s z≤n) = z≤n
