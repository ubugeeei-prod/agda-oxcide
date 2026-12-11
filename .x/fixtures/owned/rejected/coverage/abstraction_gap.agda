-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module abstraction_gap where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

pick : Nat → Bool → Nat
pick n b with b
... | true = n
