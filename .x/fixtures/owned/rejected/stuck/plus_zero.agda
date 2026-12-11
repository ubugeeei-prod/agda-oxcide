-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module plus_zero where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

stuck : (n : Nat) → n + 0 ≡ n
stuck n = refl
