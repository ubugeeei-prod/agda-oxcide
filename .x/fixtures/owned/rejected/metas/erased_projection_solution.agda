-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].
{-# OPTIONS --erasure #-}
module erased_projection_solution where

open import Agda.Builtin.Nat

record Box : Set where
  field @0 value : Nat

postulate
  P : Nat → Set
  prove : (n : Nat) → P n

bad : (r : Box) → P (r .Box.value)
bad r = prove _
