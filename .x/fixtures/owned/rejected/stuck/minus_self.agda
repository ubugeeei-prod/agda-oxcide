-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module minus_self where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

stuck : (n : Nat) → n - n ≡ 0
stuck n = refl
