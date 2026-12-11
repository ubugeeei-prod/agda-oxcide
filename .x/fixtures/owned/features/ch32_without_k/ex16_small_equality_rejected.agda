{-# OPTIONS --without-K #-}
-- feature: without_k/universe_levels
-- expect: reject
-- agda-error: [NotLeqSort]
-- Without K, the types of all indices must fit in the sort of the data
-- type, so the same definition is rejected.
module ch32_without_k.ex16_small_equality_rejected where

data _≡₀_ {ℓ} {A : Set ℓ} (x : A) : A → Set where
  refl : x ≡₀ x
