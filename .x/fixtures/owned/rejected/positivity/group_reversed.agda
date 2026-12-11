-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_reversed where

-- The negative occurrence comes before its target is defined.
data ⊥ : Set where

data A : Set
data B : Set

data A where
  a : (B → ⊥) → A

data B where
  b : A → B
