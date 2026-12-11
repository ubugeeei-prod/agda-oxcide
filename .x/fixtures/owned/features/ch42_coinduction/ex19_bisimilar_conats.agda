{-# OPTIONS --guardedness #-}
-- feature: coinduction/musical
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex19_bisimilar_conats where

-- A coinductive family relates two conaturals. The recommended form keeps
-- ♯ out of the constructor indices and forces the arguments instead.

open import Agda.Builtin.Coinduction
open import ch42_coinduction.ex16_musical_conat

data _≈_ : Coℕ → Coℕ → Set where
  zero : zero ≈ zero
  suc  : {m n : ∞ Coℕ} → ∞ (♭ m ≈ ♭ n) → suc m ≈ suc n

≈-refl : (n : Coℕ) → n ≈ n
≈-refl zero    = zero
≈-refl (suc n) = suc (♯ ≈-refl (♭ n))
