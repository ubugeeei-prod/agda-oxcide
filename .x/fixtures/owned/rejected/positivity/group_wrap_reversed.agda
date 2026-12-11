-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_wrap_reversed where

-- The record with the negative field is defined first.
data ⊥ : Set where

data Bad : Set
record Wrap : Set

record Wrap where
  field
    unwrap : Bad → ⊥

data Bad where
  bad : Wrap → Bad
