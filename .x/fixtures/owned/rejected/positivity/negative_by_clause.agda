-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module negative_by_clause where

-- One clause uses the argument negatively, so the argument is mixed when
-- the selector does not reduce.
data Bool : Set where
  true false : Bool

data Nat : Set where
  zero : Nat

Select : Bool → Set → Set
Select true X = X
Select false X = X → Nat

data D : Set where
  c : ((b : Bool) → Select b D) → D
