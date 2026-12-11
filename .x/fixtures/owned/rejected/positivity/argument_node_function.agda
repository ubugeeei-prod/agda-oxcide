-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module argument_node_function where

-- A function of the group feeds D into the argument of D as well.
data ⊥ : Set where

data Nat : Set where
  zero : Nat

mutual
  data D (A : Set) : Set where
    c : (A → ⊥) → D A

  F : Set
  F = D (D Nat)
