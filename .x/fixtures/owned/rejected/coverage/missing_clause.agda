-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module missing_clause where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

partial : Bool → Bool → Nat
partial true  _     = 0
partial false true  = 1
