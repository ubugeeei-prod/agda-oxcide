{-# OPTIONS --safe --allow-incomplete-matches #-}
-- feature: safe_agda/allow_incomplete_matches
-- expect: reject
-- agda-error: --allow-incomplete-matches
-- --allow-incomplete-matches would allow ⊥ through a partial function.
module ch33_safe_agda.ex04_incomplete_matches where

data ⊥ : Set where

data Unit : Set where
  unit : Unit

partial : Unit → ⊥
partial ()
