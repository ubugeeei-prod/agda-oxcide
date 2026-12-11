{-# OPTIONS --without-K #-}
-- feature: without_k/universe_levels
-- expect: accept
-- Declared at `Set ℓ`, the equality type is accepted without K.
-- note: adapted from the Agda user manual (without-k), MIT license
module ch32_without_k.ex17_large_equality where

data _≡′_ {ℓ} {A : Set ℓ} : A → A → Set ℓ where
  refl : {x : A} → x ≡′ x
