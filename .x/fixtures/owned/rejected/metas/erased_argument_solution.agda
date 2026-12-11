-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].
{-# OPTIONS --erasure #-}
module erased_argument_solution where

postulate
  @0 A : Set
  wrap : Set → Set
  P : Set → Set
  prove : (X : Set) → P X

bad : P (wrap A)
bad = prove _
