-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module function_injective where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

drop : Nat → Nat
drop zero    = zero
drop (suc n) = n

injective : (m n : Nat) → drop m ≡ drop n → m ≡ n
injective m n p = p
