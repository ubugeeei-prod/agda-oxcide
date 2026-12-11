{-# OPTIONS --safe --experimental-irrelevance #-}
-- feature: safe_agda/experimental_irrelevance
-- expect: reject
-- agda-error: --experimental-irrelevance
-- --experimental-irrelevance enables potentially unsound irrelevance
-- features.
module ch33_safe_agda.ex14_experimental_irrelevance where

data Unit : Set where
  unit : Unit
