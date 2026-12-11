-- feature: without_k/universe_levels
-- expect: accept
-- With K, an equality type whose index lives in `Set ℓ` may itself be
-- declared in `Set`.
-- note: adapted from the Agda user manual (without-k), MIT license
module ch32_without_k.ex15_small_equality where

data _≡₀_ {ℓ} {A : Set ℓ} (x : A) : A → Set where
  refl : x ≡₀ x
