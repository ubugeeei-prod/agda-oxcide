-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_unfolded_first where

-- A mutual block may define H before D. Its clauses still belong to the
-- group, so H true is not unfolded in the type of c.
data ⊥ : Set where

data Bool : Set where
  true false : Bool

mutual
  H : Bool → Set
  H true = D
  H false = D → ⊥

  data D : Set where
    c : H true → D
