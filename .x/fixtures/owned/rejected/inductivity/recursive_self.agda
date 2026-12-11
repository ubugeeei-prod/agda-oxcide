-- Pinned Agda 2.8.0 rejects this module with [RecursiveRecordNeedsInductivity].

{-# OPTIONS --safe --without-K #-}
module recursive_self where

-- A record that occurs in its own field needs an inductivity directive.
data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A

record Chain : Set where
  field
    next : Maybe Chain
