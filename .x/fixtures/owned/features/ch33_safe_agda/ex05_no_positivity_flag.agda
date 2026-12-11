{-# OPTIONS --safe --no-positivity-check #-}
-- feature: safe_agda/no_positivity_check
-- expect: reject
-- agda-error: --no-positivity-check
-- --no-positivity-check would admit non-strictly-positive types.
module ch33_safe_agda.ex05_no_positivity_flag where

data ⊥ : Set where

data Bad : Set where
  bad : (Bad → ⊥) → Bad
