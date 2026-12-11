-- feature: letandwhere/scope of the local declarations
-- expect: reject
-- agda-error: Not in scope:
module ch10_letandwhere.ex12_reject_whereblock_outside_parent where

-- Definitions in an anonymous where-block are not visible outside their
-- parent clause.

open import Agda.Builtin.Nat

double : Nat → Nat
double n = twice n
  where
  twice : Nat → Nat
  twice m = m + m

four : Nat
four = twice 2
