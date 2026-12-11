-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

-- After the projection, j : Size< ↑ k is at most as large as k: compared
-- with the pattern k, the successor in its bound cancels the decrease.
{-# OPTIONS --sized-types --no-guardedness #-}
module successor_bound where

open import Agda.Builtin.Size

data Nat : Size → Set where
  zero : ∀ {i} → Nat (↑ i)
  suc : ∀ {i} → Nat i → Nat (↑ i)

postulate
  any : ∀ i → Nat i

record S (i : Size) : Set where
  coinductive
  field force : ∀ {j : Size< i} → S j
open S

g : ∀ k → Nat (↑ k) → S (↑ k)
g k n .force {j} = g j (any (↑ j))
