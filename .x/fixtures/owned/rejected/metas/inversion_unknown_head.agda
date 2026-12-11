-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module inversion_unknown_head where

-- Record 0525: the successor clause of h returns a call of k, whose head
-- is unknown, so it is a candidate for every head. With the zero clause
-- there are two candidates for h _ = a, and upstream leaves it unsolved.

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

data Three : Set where
  a b c : Three

k : Nat → Three
k n = a

h : Nat → Three
h zero = a
h (suc n) = k n

x : h _ ≡ a
x = refl
