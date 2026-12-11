-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module max_split where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

max : Nat → Nat → Nat
max zero    n       = n
max m       zero    = m
max (suc m) (suc n) = suc (max m n)

stuck : (n : Nat) → max n zero ≡ n
stuck n = refl
