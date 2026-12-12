{-# OPTIONS -WnoUnreachableClauses #-}
-- feature: coverage_checking/unreachable_clauses
-- expect: reject
-- agda-error: Bool !=< Nat
module ch25_coverage_checking.ex27_reject_unreachable_type where

-- Each clause's body still has to inhabit its own result type.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

bad : Nat → Nat
bad n = n
bad zero = true
