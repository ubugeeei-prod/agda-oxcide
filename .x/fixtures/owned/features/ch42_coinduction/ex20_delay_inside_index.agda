{-# OPTIONS --guardedness #-}
-- feature: coinduction/musical
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex20_delay_inside_index where

-- Agda accepts ♯ inside constructor indices, but the manual discourages it:
-- each ♯ creates a fresh suspension, so such indices rarely unify.

open import Agda.Builtin.Coinduction
open import ch42_coinduction.ex16_musical_conat

data _≈′_ : Coℕ → Coℕ → Set where
  zero : zero ≈′ zero
  suc  : {m n : Coℕ} → ∞ (m ≈′ n) → suc (♯ m) ≈′ suc (♯ n)
