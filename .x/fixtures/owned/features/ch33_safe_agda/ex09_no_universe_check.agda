{-# OPTIONS --safe #-}
-- feature: safe_agda/no_universe_check_pragma
-- expect: reject
-- agda-error: Cannot use NO_UNIVERSE_CHECK pragma with safe flag.
-- The NO_UNIVERSE_CHECK pragma would let a large type live in Set.
module ch33_safe_agda.ex09_no_universe_check where

{-# NO_UNIVERSE_CHECK #-}
data Large : Set where
  wrap : Set → Large
