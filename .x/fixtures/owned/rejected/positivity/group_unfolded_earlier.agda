-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_unfolded_earlier where

-- The clauses of H are complete before the constructor of D is checked, so
-- elaboration can unfold H true to D. The occurrences are read from the
-- constructor type as written, so the negative clause of H still counts.
data ⊥ : Set where

data Bool : Set where
  true false : Bool

data D : Set

H : Bool → Set
H true = D
H false = D → ⊥

data D where
  c : H true → D
