{-# OPTIONS --safe --without-K #-}

module split_order_stuck where

-- The case tree of [h] splits on the field of the record argument before
-- the Bool inside [checked], so [h x (checked false)] is stuck on [x].
-- Pinned Agda 2.8.0 rejects this equation.

open import Agda.Builtin.Equality using (_≡_; refl)

data Bool : Set where
  true false : Bool

data Maybe : Set where
  nothing : Maybe
  just : Bool → Maybe

data Check : Set where
  raised : Check
  checked : Bool → Check

record Q : Set where
  constructor q
  field
    stored : Maybe

h : Q → Check → Bool
h x raised = true
h (q (just b)) (checked true) = b
h (q nothing) (checked true) = true
h x (checked false) = false

stuck : ∀ x → h x (checked false) ≡ false
stuck x = refl
