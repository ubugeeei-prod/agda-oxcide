-- feature: core_language/internal syntax
-- expect: reject
-- agda-error: Loop is not strictly positive, because it occurs
module ch02_core_language.ex21_reject_not_strictly_positive where

-- The safety checks include positivity checking for data types.

data Loop : Set where
  loop : (Loop → Loop) → Loop
