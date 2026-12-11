-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module less_suc where

open import Agda.Builtin.Nat
open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

stuck : (n : Nat) → (n < suc n) ≡ true
stuck n = refl
