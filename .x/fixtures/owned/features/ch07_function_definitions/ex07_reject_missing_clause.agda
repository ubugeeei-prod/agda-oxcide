-- feature: function_definitions/general form
-- expect: reject
-- agda-error: Incomplete pattern matching for head-or-zero.
module ch07_function_definitions.ex07_reject_missing_clause where

-- The clauses together must cover every possible input.

open import Agda.Builtin.List
open import Agda.Builtin.Nat

head-or-zero : List Nat → Nat
head-or-zero (x ∷ _) = x
