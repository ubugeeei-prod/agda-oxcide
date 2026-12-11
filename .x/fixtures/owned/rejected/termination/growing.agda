-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module growing where

open import Agda.Builtin.Nat

grow : Nat → Nat
grow zero    = zero
grow (suc n) = grow (suc (suc n))
