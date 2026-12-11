-- feature: universe_levels/no_universe_check_pragma
-- expect: accept
-- NO_UNIVERSE_CHECK skips the check that constructor arguments fit in the
-- data type's universe.
-- note: adapted from the Agda user manual (universe-levels), MIT license
module ch28_universe_levels.ex22_no_universe_check where

{-# NO_UNIVERSE_CHECK #-}
data U : Set where
  el : Set → U
