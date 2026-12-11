-- feature: opaque_definitions/what_actually_unfolds
-- expect: reject
-- agda-error: Unfolding declarations can only appear as the first declaration
module ch21_opaquedefinitions.ex10_reject_late_clause where

-- An `unfolding` clause after other definitions in the block is a syntax
-- error.

open import Agda.Builtin.Nat

opaque
  x : Nat
  x = 3

opaque
  y : Nat
  y = 4
  unfolding x
