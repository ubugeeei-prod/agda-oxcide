-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

{-# OPTIONS --safe --without-K #-}
module group_wrap where

-- A record field closes the negative cycle after the datatype is defined.
data ⊥ : Set where

data Bad : Set
record Wrap : Set

data Bad where
  bad : Wrap → Bad

record Wrap where
  field
    unwrap : Bad → ⊥
