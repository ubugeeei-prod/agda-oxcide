-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module literal_gap where

open import Agda.Builtin.Nat
open import Agda.Builtin.Bool

small : Nat → Bool
small 0 = true
small 1 = true
