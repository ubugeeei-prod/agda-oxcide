{-# OPTIONS --guardedness #-}
-- feature: coinduction/musical
-- expect: accept
module ch42_coinduction.ex16_musical_conat where

-- Old-style coinduction marks coinductive occurrences with ∞. A call
-- under the delay operator ♯ is guarded, and ♭ forces a suspension.

open import Agda.Builtin.Coinduction

data Coℕ : Set where
  zero : Coℕ
  suc  : ∞ Coℕ → Coℕ

infinity : Coℕ
infinity = suc (♯ infinity)

predecessor : Coℕ → Coℕ
predecessor zero    = zero
predecessor (suc n) = ♭ n
