-- feature: universe_levels/no_universe_check_pragma
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- The pragma only skips the universe check; positivity is still checked.
module ch28_universe_levels.ex23_no_universe_check_other_checks where

{-# NO_UNIVERSE_CHECK #-}
data U : Set where
  el  : Set → U
  bad : (U → U) → U
