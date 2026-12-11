{-# OPTIONS --without-K #-}

module irrelevant_definitions where

-- A dotted definition is used only in irrelevant positions. Its clauses,
-- and the where block under them, can use other irrelevant definitions.
-- Pinned Agda 2.8.0 accepts this module.

data ⊥ : Set where

record ⊤ : Set where
  constructor tt

data Nat : Set where
  zero : Nat
  suc : Nat → Nat

postulate
  .assume : (A : Set) → A

.absurd : Nat → ⊥
absurd zero = assume ⊥
absurd (suc n) = absurd n

.nested : ⊥
nested = inner
  where
    inner : ⊥
    inner = assume ⊥

ignore : .⊥ → ⊤
ignore _ = tt

used : ⊤
used = ignore (absurd zero)
