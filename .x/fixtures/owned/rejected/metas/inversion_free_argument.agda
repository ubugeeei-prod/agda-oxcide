-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module inversion_free_argument where

-- Record 0525: only the successor clause of f returns b, so upstream
-- inverts f _ = b to _ := suc _n, and nothing determines n.

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

data Three : Set where
  a b c : Three

f : Nat → Three
f zero = a
f (suc n) = b

x : f _ ≡ b
x = refl
