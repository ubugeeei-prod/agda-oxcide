-- feature: opaque_definitions/what_actually_unfolds
-- expect: reject
-- agda-error: Unfolding declarations can only appear as the first declaration
module ch21_opaquedefinitions.ex11_reject_clause_outside_block where

-- An `unfolding` clause outside any `opaque` block is a syntax error.

open import Agda.Builtin.Nat

opaque
  x : Nat
  x = 3

unfolding x
