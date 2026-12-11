-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module inversion_no_candidate where

-- Record 0525: no clause of f returns c, so f _ = c has no solution.

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

data Three : Set where
  a b c : Three

f : Nat → Three
f zero = a
f (suc n) = b

x : f _ ≡ c
x = refl
