-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module inversion_two_candidates where

-- Record 0525: both clauses of g return a, so inverting g _ = a could
-- commit to either and lose a solution. Upstream leaves it unsolved.

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

data Three : Set where
  a b c : Three

g : Nat → Three
g zero = a
g (suc n) = a

x : g _ ≡ a
x = refl
