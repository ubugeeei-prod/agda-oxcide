-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module dot_mismatch where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

wrong : (m n : Nat) → m ≡ n → Nat
wrong m .(suc m) refl = m
