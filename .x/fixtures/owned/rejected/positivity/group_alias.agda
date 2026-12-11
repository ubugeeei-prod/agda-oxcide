-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_alias where

-- A function of the group unfolds to the datatype it occurs negatively in.
data ⊥ : Set where

data D : Set
F : Set

data D where
  c : (F → ⊥) → D

F = D
