{-# OPTIONS --safe --irrelevant-projections #-}
-- feature: safe_agda/irrelevant_projections
-- expect: reject
-- agda-error: --irrelevant-projections
-- --irrelevant-projections allows projecting irrelevant record fields.
module ch33_safe_agda.ex15_irrelevant_projections where

data Unit : Set where
  unit : Unit
