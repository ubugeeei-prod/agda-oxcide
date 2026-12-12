{-# OPTIONS -Werror #-}
-- feature: coverage_checking/unreachable_clauses
-- expect: reject
-- agda-error: Unreachable clause
module ch25_coverage_checking.ex28_reject_fatal_unreachable_clause where

-- The coverage warning is subject to the module's warning settings.

open import Agda.Builtin.Nat

bad : Nat → Nat
bad n = n
bad zero = 1
