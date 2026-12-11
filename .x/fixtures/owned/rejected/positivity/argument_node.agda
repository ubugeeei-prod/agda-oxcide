-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module argument_node where

-- D occurs in the first argument of D, and that argument occurs negatively
-- in D. Upstream's graph has a node for the argument, so the walk from D
-- through it back to D is negative, though the occurrence is in E.
data ⊥ : Set where

data Nat : Set where
  zero : Nat

data D (A : Set) : Set
data E : Set

data D A where
  c : (A → ⊥) → D A

data E where
  e : D (D Nat) → E
