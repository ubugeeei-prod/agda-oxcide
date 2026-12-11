-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_block where

-- The negative occurrence of an explicit mutual block, after its target is
-- already defined.
data ⊥ : Set where

mutual
  data Left : Set where
    left : Right → Left

  data Right : Set where
    right : (Left → ⊥) → Right
