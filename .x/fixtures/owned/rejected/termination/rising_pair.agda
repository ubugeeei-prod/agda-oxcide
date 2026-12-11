-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module rising_pair where

open import Agda.Builtin.Nat

down : Nat → Nat
up   : Nat → Nat

down zero    = zero
down (suc n) = up n
up n = down (suc (suc n))
