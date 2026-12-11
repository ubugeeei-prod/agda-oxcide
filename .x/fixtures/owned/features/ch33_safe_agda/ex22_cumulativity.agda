{-# OPTIONS --safe --cumulativity #-}
-- feature: safe_agda/cumulativity
-- expect: reject
-- agda-error: --cumulativity
-- --cumulativity is unsafe due to its heuristic for solving levels.
module ch33_safe_agda.ex22_cumulativity where

data Unit : Set where
  unit : Unit
