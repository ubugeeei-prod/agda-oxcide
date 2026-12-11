-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_unfolded_later where

-- The functions of the group are not unfolded in its constructor types, so
-- the negative clause of H counts though H true reduces to D.
data ⊥ : Set where

data Bool : Set where
  true false : Bool

mutual
  data D : Set where
    c : H true → D

  H : Bool → Set
  H true = D
  H false = D → ⊥
