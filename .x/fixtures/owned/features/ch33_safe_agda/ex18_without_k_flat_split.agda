{-# OPTIONS --safe --without-K --flat-split #-}
-- feature: safe_agda/without_k_flat_split
-- expect: reject
-- agda-error: --without-K and --flat-split
-- --flat-split is not safe together with --without-K.
module ch33_safe_agda.ex18_without_k_flat_split where

data Unit : Set where
  unit : Unit
