-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module inversion_unknown_body where

-- Record 0525: for h _ = b, the clause with the unknown head is the only
-- candidate. Inverting through it unfolds h (suc _n) to k _n, which is c.

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

data Three : Set where
  a b c : Three

k : Nat → Three
k _ = c

h : Nat → Three
h zero = a
h (suc n) = k n

x : h _ ≡ b
x = refl
