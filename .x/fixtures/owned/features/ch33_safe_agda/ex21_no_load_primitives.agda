{-# OPTIONS --safe --no-load-primitives #-}
-- feature: safe_agda/no_load_primitives
-- expect: reject
-- agda-error: --no-load-primitives
-- --no-load-primitives lets the user bind sort and level primitives.
module ch33_safe_agda.ex21_no_load_primitives where

data Unit : Set where
  unit : Unit
