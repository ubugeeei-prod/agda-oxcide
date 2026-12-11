-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_cycle where

-- A cycle through three datatypes with one negative edge.
data ⊥ : Set where

data A : Set
data B : Set
data C : Set

data A where
  a : B → A

data B where
  b : C → B

data C where
  c : (A → ⊥) → C
