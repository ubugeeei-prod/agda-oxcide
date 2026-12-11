{-# OPTIONS --guardedness #-}
-- feature: coinduction/musical
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch42_coinduction.ex17_musical_unguarded where

-- Forcing a suspension does not make it smaller. This definition recurses
-- on ♭ of its argument without producing output, so it is not productive.

open import Agda.Builtin.Coinduction

data Stream (A : Set) : Set where
  _∷_ : A → ∞ (Stream A) → Stream A

drain : {A : Set} → Stream A → Stream A
drain (x ∷ xs) = drain (♭ xs)
